import 'dart:async';

import 'package:dbus/dbus.dart';
import 'package:threshold_core/threshold_core.dart';
import 'package:threshold_daemon/alarm_sound.dart';
import 'package:threshold_daemon/notifications.dart';

/// Alarms that ring together, so one answer silences all of them.
class _Ringing {
  _Ringing(Notifications notifications)
    : notification = RingingNotification(notifications);

  final RingingNotification notification;
  final alarms = <String, Alarm>{};
  Timer? timeout;
}

class AlarmDaemon {
  AlarmDaemon({
    required this.files,
    required this.notifications,
    required this.sound,
    required this.systemBus,
  });

  /// Timers do not notice a changed clock, so the time is checked this often.
  static const _maxWait = Duration(seconds: 30);

  final AlarmFiles files;
  final Notifications notifications;
  final AlarmSound sound;
  final DBusClient systemBus;

  _Ringing? _ringing;
  Completer<void> _wake = Completer();

  Future<void> run() async {
    files.directory.watch().listen((_) => _wakeUp());
    DBusSignalStream(
      systemBus,
      interface: 'org.freedesktop.login1.Manager',
      name: 'PrepareForSleep',
    ).listen((_) => _wakeUp());

    while (true) {
      // Created before the check, so a change during it is not lost.
      _wake = Completer();
      await _check();
      await _wake.future.timeout(_untilNextCheck(), onTimeout: () {});
    }
  }

  void _wakeUp() {
    if (!_wake.isCompleted) _wake.complete();
  }

  /// Alarms to deliver, without those already ringing.
  Iterable<Alarm> _waiting() => pendingAlarms(
    files.readAlarms(),
    files.readOutcomes(),
  ).where((alarm) => !(_ringing?.alarms.containsKey(alarm.id) ?? false));

  Duration _untilNextCheck() {
    final now = DateTime.now();
    // An alarm can come due since the last check. Its negative wait makes the
    // next check immediate.
    return _waiting()
        .map((alarm) => alarm.fireAt.difference(now))
        .fold(_maxWait, (a, b) => b < a ? b : a);
  }

  Future<void> _check() async {
    final now = DateTime.now();
    final due = <Alarm>[];
    final missed = <Alarm>[];
    for (final alarm in _waiting()) {
      switch (actionFor(alarm, now)) {
        case AlarmAction.wait:
          break;
        case AlarmAction.ring:
          due.add(alarm);
        case AlarmAction.reportMissed:
          missed.add(alarm);
      }
    }
    if (due.isNotEmpty) await _ring(due);
    if (missed.isNotEmpty) await _reportMissed(missed, 'The computer was off');
  }

  Future<void> _ring(List<Alarm> due) async {
    final isNew = _ringing == null;
    final ringing = _ringing ??= _Ringing(notifications);
    for (final alarm in due) {
      ringing.alarms[alarm.id] = alarm;
    }
    final alarms = ringing.alarms.values;

    // Without a notification there is no stop button, so it comes first. If it
    // fails, the daemon exits and systemd restarts it to try again.
    await ringing.notification.update(
      title: alarms.map((a) => a.title).join(', '),
      body: alarms.map((a) => a.body).join('\n'),
      snoozeFor: alarms.first.snoozeFor,
    );
    for (final alarm in due) {
      final late = DateTime.now().difference(alarm.fireAt);
      _log(AlarmEvent.fired, alarm, '${late.inSeconds} s after the set time');
    }

    if (!isNew) return;
    unawaited(sound.start());
    ringing.timeout = Timer(alarms.first.ringFor, () => _end(null));
    unawaited(ringing.notification.answer.then(_end));
  }

  /// Ends the ringing. A null [answer] means nobody reacted.
  Future<void> _end(AlarmAnswer? answer) async {
    final ringing = _ringing;
    if (ringing == null) return;
    _ringing = null;
    sound.stop();
    ringing.timeout?.cancel();

    final alarms = ringing.alarms.values.toList();
    switch (answer) {
      case AlarmAnswer.stop:
        _record({for (final alarm in alarms) alarm.id: null});
        for (final alarm in alarms) {
          _log(AlarmEvent.stopped, alarm);
        }
      case AlarmAnswer.snooze:
        final until = DateTime.now().add(alarms.first.snoozeFor);
        _record({for (final alarm in alarms) alarm.id: until});
        for (final alarm in alarms) {
          _log(AlarmEvent.snoozed, alarm);
        }
      case null:
        await _reportMissed(alarms, 'Nobody answered');
    }
    await ringing.notification.close();
  }

  Future<void> _reportMissed(List<Alarm> alarms, String reason) async {
    _record({for (final alarm in alarms) alarm.id: null});
    for (final alarm in alarms) {
      _log(AlarmEvent.missed, alarm, reason);
    }
    await notifications.show(
      title: 'Missed: ${alarms.map((a) => a.title).join(', ')}',
      body: '$reason.',
    );
  }

  void _record(AlarmOutcomes changes) {
    final ids = {for (final alarm in files.readAlarms()) alarm.id};
    final outcomes = {...files.readOutcomes(), ...changes}
      ..removeWhere((id, _) => !ids.contains(id));
    files.writeOutcomes(outcomes);
  }

  void _log(AlarmEvent event, Alarm alarm, [String detail = '']) =>
      files.appendLog(
        AlarmLogEntry(
          at: DateTime.now(),
          event: event,
          title: alarm.title,
          detail: detail,
        ),
      );
}
