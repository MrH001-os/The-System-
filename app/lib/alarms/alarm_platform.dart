import 'package:threshold_core/threshold_core.dart';

/// Something the device needs for alarms to ring, and how to put it right.
typedef AlarmCheck = ({
  String title,
  String help,
  bool passed,
  Future<void> Function() fix,
});

/// Delivers alarms on one operating system.
abstract interface class AlarmPlatform {
  Future<List<Alarm>> pending();
  Future<void> add(List<Alarm> alarms);
  Future<void> cancel(Alarm alarm);
  Future<List<AlarmLogEntry>> log();
  Future<List<AlarmCheck>> checks();
}

AlarmLogEntry logEntryNow(AlarmEvent event, Alarm alarm) =>
    AlarmLogEntry(at: DateTime.now(), event: event, title: alarm.title);
