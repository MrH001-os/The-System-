import 'dart:async';
import 'dart:io';

import 'package:dbus/dbus.dart';
import 'package:test/test.dart';
import 'package:threshold_core/threshold_core.dart';
import 'package:threshold_daemon/alarm_daemon.dart';
import 'package:threshold_daemon/alarm_sound.dart';
import 'package:threshold_daemon/notifications.dart';

/// Stands in for the desktop's notification area on a real, private D-Bus.
class _Desktop extends DBusObject {
  _Desktop() : super(DBusObjectPath('/org/freedesktop/Notifications'));

  final shown = <({int id, String title})>[];
  int _lastId = 0;

  @override
  Future<DBusMethodResponse> handleMethodCall(DBusMethodCall call) async {
    if (call.name != 'Notify') return DBusMethodSuccessResponse();
    final replaces = call.values[1].asUint32();
    final id = replaces == 0 ? ++_lastId : replaces;
    shown.add((id: id, title: call.values[3].asString()));
    return DBusMethodSuccessResponse([DBusUint32(id)]);
  }

  Future<void> press(String action) => emitSignal(
    'org.freedesktop.Notifications',
    'ActionInvoked',
    [DBusUint32(shown.last.id), DBusString(action)],
  );

  Future<void> close(int reason) => emitSignal(
    'org.freedesktop.Notifications',
    'NotificationClosed',
    [DBusUint32(shown.last.id), DBusUint32(reason)],
  );
}

void main() {
  late AlarmFiles files;
  late _Desktop desktop;

  setUp(() async {
    final dir = Directory.systemTemp.createTempSync('threshold');
    files = AlarmFiles(dir);
    final server = DBusServer();
    final address = await server.listenAddress(DBusAddress.unix(dir: dir));
    final desktopBus = DBusClient(address);
    desktop = _Desktop();
    await desktopBus.registerObject(desktop);
    await desktopBus.requestName('org.freedesktop.Notifications');
    final daemonBus = DBusClient(address);
    unawaited(
      AlarmDaemon(
        files: files,
        notifications: Notifications(daemonBus),
        sound: AlarmSound(['sleep', '60']),
        systemBus: daemonBus,
      ).run(),
    );
  });

  Alarm alarm(String id, Duration fromNow) =>
      Alarm(id: id, title: id, body: '', fireAt: DateTime.now().add(fromNow));

  Future<void> until(bool Function() condition) async {
    final limit = DateTime.now().add(const Duration(seconds: 10));
    while (!condition()) {
      if (DateTime.now().isAfter(limit)) fail('Timed out');
      await Future<void>.delayed(const Duration(milliseconds: 20));
    }
  }

  List<String> log() => [
    for (final e in files.readLog()) '${e.event.name} ${e.title}',
  ];

  test('one stop silences alarms that ring together', () async {
    files.writeAlarms([
      alarm('a', const Duration(milliseconds: 300)),
      alarm('b', const Duration(milliseconds: 900)),
    ]);
    await until(() => log().length == 2);
    expect(desktop.shown.last, (id: 1, title: 'a, b'));

    await desktop.press('stop');
    await until(() => log().length == 4);
    expect(log(), ['fired a', 'fired b', 'stopped a', 'stopped b']);
    expect(pendingAlarms(files.readAlarms(), files.readOutcomes()), isEmpty);
  });

  test('snooze schedules the alarm again', () async {
    files.writeAlarms([alarm('a', Duration.zero)]);
    await until(() => log().isNotEmpty);
    await desktop.press('snooze');
    await until(() => log().length == 2);

    final pending = pendingAlarms(files.readAlarms(), files.readOutcomes());
    final wait = pending.single.fireAt.difference(DateTime.now());
    expect(wait.inSeconds, inInclusiveRange(290, 300));
  });

  test('an expired notification returns, a dismissed one stops', () async {
    files.writeAlarms([alarm('a', Duration.zero)]);
    await until(() => log().isNotEmpty);
    await desktop.close(1);
    await until(() => desktop.shown.length == 2);
    expect(log(), ['fired a']);

    await desktop.close(2);
    await until(() => log().length == 2);
    expect(log().last, 'stopped a');
  });

  test('an alarm past its grace period is reported, not rung', () async {
    files.writeAlarms([alarm('a', const Duration(minutes: -11))]);
    await until(() => desktop.shown.isNotEmpty);
    expect(log(), ['missed a']);
    expect(desktop.shown.single.title, 'Missed: a');
  });
}
