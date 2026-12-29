import 'dart:convert';
import 'dart:io';

import 'alarm.dart';
import 'alarm_log.dart';
import 'alarm_schedule.dart';

/// Files shared by the Linux app and its daemon.
///
/// Each JSON file has one writer, so they cannot overwrite each other: the app
/// writes the alarms, the daemon writes the outcomes. Both append to the log.
class AlarmFiles {
  AlarmFiles(this.directory) {
    directory.createSync(recursive: true);
  }

  factory AlarmFiles.forUser() {
    final env = Platform.environment;
    final dataHome = env['XDG_DATA_HOME'] ?? '${env['HOME']}/.local/share';
    return AlarmFiles(Directory('$dataHome/threshold'));
  }

  final Directory directory;

  late final _alarms = File('${directory.path}/alarms.json');
  late final _outcomes = File('${directory.path}/alarm_outcomes.json');
  late final _log = File('${directory.path}/alarm_log.jsonl');

  List<Alarm> readAlarms() {
    if (!_alarms.existsSync()) return [];
    final list = jsonDecode(_alarms.readAsStringSync()) as List;
    return [for (final item in list) Alarm.fromJson(item)];
  }

  void writeAlarms(List<Alarm> alarms) => _replace(_alarms, alarms);

  AlarmOutcomes readOutcomes() {
    if (!_outcomes.existsSync()) return {};
    final map = jsonDecode(_outcomes.readAsStringSync()) as Map;
    return {
      for (final MapEntry(:key, :value) in map.entries)
        key as String: value == null
            ? null
            : DateTime.fromMillisecondsSinceEpoch(value as int),
    };
  }

  void writeOutcomes(AlarmOutcomes outcomes) => _replace(_outcomes, {
    for (final MapEntry(:key, :value) in outcomes.entries)
      key: value?.millisecondsSinceEpoch,
  });

  List<AlarmLogEntry> readLog() {
    if (!_log.existsSync()) return [];
    return [
      for (final line in _log.readAsLinesSync())
        AlarmLogEntry.fromJson(jsonDecode(line)),
    ];
  }

  void appendLog(AlarmLogEntry entry) => _log.writeAsStringSync(
    '${jsonEncode(entry)}\n',
    mode: FileMode.append,
    flush: true,
  );

  /// Renaming is atomic, so a reader or a power cut never sees half a file.
  void _replace(File file, Object content) {
    File('${file.path}.tmp')
      ..writeAsStringSync(jsonEncode(content), flush: true)
      ..renameSync(file.path);
  }
}
