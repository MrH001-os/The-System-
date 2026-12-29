import 'alarm.dart';

enum AlarmAction { wait, ring, reportMissed }

AlarmAction actionFor(Alarm alarm, DateTime now) {
  if (now.isBefore(alarm.fireAt)) return AlarmAction.wait;
  return now.isAfter(alarm.fireAt.add(alarm.grace))
      ? AlarmAction.reportMissed
      : AlarmAction.ring;
}

/// What the Linux daemon did with alarms: snoozed until a time, or finished
/// (null).
typedef AlarmOutcomes = Map<String, DateTime?>;

/// The alarms still to be delivered, earliest first.
List<Alarm> pendingAlarms(List<Alarm> alarms, AlarmOutcomes outcomes) {
  final pending = [
    for (final alarm in alarms)
      if (!outcomes.containsKey(alarm.id))
        alarm
      else if (outcomes[alarm.id] case final snoozedUntil?)
        alarm.movedTo(snoozedUntil),
  ];
  return pending..sort((a, b) => a.fireAt.compareTo(b.fireAt));
}
