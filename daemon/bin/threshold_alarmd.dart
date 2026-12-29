import 'dart:io';

import 'package:dbus/dbus.dart';
import 'package:threshold_core/threshold_core.dart';
import 'package:threshold_daemon/alarm_daemon.dart';
import 'package:threshold_daemon/alarm_sound.dart';
import 'package:threshold_daemon/notifications.dart';

Future<void> main(List<String> arguments) async {
  final soundFile = File(arguments.single);
  if (!soundFile.existsSync()) {
    throw ArgumentError('Sound file not found: ${soundFile.path}');
  }
  await AlarmDaemon(
    files: AlarmFiles.forUser(),
    notifications: Notifications(DBusClient.session()),
    sound: AlarmSound(['paplay', soundFile.path]),
    systemBus: DBusClient.system(),
  ).run();
}
