import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:threshold_core/threshold_core.dart';

import 'alarm_platform.dart';

/// Hands alarms to the Kotlin code, which rings without Flutter.
class AndroidAlarms implements AlarmPlatform {
  static const _channel = MethodChannel('threshold/alarms');

  @override
  Future<List<Alarm>> pending() async {
    final json = await _channel.invokeMethod<String>('readAlarms');
    final alarms = [
      for (final item in jsonDecode(json!) as List) Alarm.fromJson(item),
    ];
    return pendingAlarms(alarms, const {});
  }

  @override
  Future<void> add(List<Alarm> alarms) async {
    await _write([...await pending(), ...alarms]);
    for (final alarm in alarms) {
      await _log(AlarmEvent.scheduled, alarm);
    }
  }

  @override
  Future<void> cancel(Alarm alarm) async {
    final others = (await pending()).where((a) => a.id != alarm.id);
    await _write(others.toList());
    await _log(AlarmEvent.cancelled, alarm);
  }

  @override
  Future<List<AlarmLogEntry>> log() async {
    final lines = await _channel.invokeListMethod<String>('readLog');
    return [
      for (final line in lines!) AlarmLogEntry.fromJson(jsonDecode(line)),
    ];
  }

  @override
  Future<List<AlarmCheck>> checks() async {
    final passed = await _channel.invokeMapMethod<String, bool>('readChecks');
    AlarmCheck check(String key, String title, String help) =>
        (title: title, help: help, passed: passed![key]!, fix: () => _fix(key));
    return [
      check(
        'notifications',
        'Notifications',
        'Without this, no alarm can be shown.',
      ),
      check(
        'fullScreen',
        'Full-screen alarm',
        'Opens the alarm over the lock screen.',
      ),
      check(
        'battery',
        'No battery restrictions',
        'Stops Android from pausing the app.',
      ),
      check('volume', 'Alarm volume', 'The alarm volume must not be zero.'),
    ];
  }

  Future<void> openAppSettings() => _fix('appSettings');

  Future<void> _fix(String key) => _channel.invokeMethod('fixCheck', key);

  Future<void> _write(List<Alarm> alarms) =>
      _channel.invokeMethod('writeAlarms', jsonEncode(alarms));

  Future<void> _log(AlarmEvent event, Alarm alarm) =>
      _channel.invokeMethod('appendLog', jsonEncode(logEntryNow(event, alarm)));
}
