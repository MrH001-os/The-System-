import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:threshold_core/threshold_core.dart';

import 'alarms/alarm_test_screen.dart';
import 'alarms/android_alarms.dart';
import 'alarms/linux_alarms.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    MaterialApp(
      title: 'Threshold',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.cyan,
          brightness: Brightness.dark,
        ),
      ),
      home: AlarmTestScreen(
        platform: Platform.isAndroid
            ? AndroidAlarms()
            : LinuxAlarms(AlarmFiles.forUser()),
      ),
    ),
  );
}
