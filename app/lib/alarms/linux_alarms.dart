import 'dart:io';

import 'package:threshold_core/threshold_core.dart';

import 'alarm_platform.dart';

/// Hands alarms to the daemon, which rings without this window.
class LinuxAlarms implements AlarmPlatform {
  LinuxAlarms(this._files);

  static const _service = 'threshold-alarmd.service';

  final AlarmFiles _files;

  @override
  Future<List<Alarm>> pending() async =>
      pendingAlarms(_files.readAlarms(), _files.readOutcomes());

  @override
  Future<void> add(List<Alarm> alarms) async {
    _files.writeAlarms([..._unfinished(), ...alarms]);
    for (final alarm in alarms) {
      _files.appendLog(logEntryNow(AlarmEvent.scheduled, alarm));
    }
  }

  @override
  Future<void> cancel(Alarm alarm) async {
    final others = _unfinished().where((a) => a.id != alarm.id);
    _files.writeAlarms(others.toList());
    _files.appendLog(logEntryNow(AlarmEvent.cancelled, alarm));
  }

  @override
  Future<List<AlarmLogEntry>> log() async => _files.readLog();

  @override
  Future<List<AlarmCheck>> checks() async {
    final result = await Process.run('systemctl', [
      '--user',
      'is-active',
      '--quiet',
      _service,
    ]);
    return [
      (
        title: 'Background service',
        help: 'Rings alarms while this window is closed.',
        passed: result.exitCode == 0,
        fix: () => Process.run('systemctl', ['--user', 'restart', _service]),
      ),
    ];
  }

  /// Original times: a snooze stays in the daemon's outcomes.
  Iterable<Alarm> _unfinished() {
    final outcomes = _files.readOutcomes();
    return _files.readAlarms().where(
      (alarm) => !outcomes.containsKey(alarm.id) || outcomes[alarm.id] != null,
    );
  }
}
