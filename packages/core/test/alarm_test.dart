import 'dart:io';

import 'package:test/test.dart';
import 'package:threshold_core/threshold_core.dart';

void main() {
  final noon = DateTime(2026, 12, 28, 12);
  final alarm = Alarm(id: 'a', title: 'A', body: '', fireAt: noon);

  group('actionFor', () {
    test('waits until the exact time', () {
      final before = noon.subtract(const Duration(milliseconds: 1));
      expect(actionFor(alarm, before), AlarmAction.wait);
      expect(actionFor(alarm, noon), AlarmAction.ring);
    });

    test('rings late within the grace period, then reports a miss', () {
      final limit = noon.add(alarm.grace);
      expect(actionFor(alarm, limit), AlarmAction.ring);
      expect(
        actionFor(alarm, limit.add(const Duration(seconds: 1))),
        AlarmAction.reportMissed,
      );
    });
  });

  group('pendingAlarms', () {
    final later = Alarm(
      id: 'b',
      title: 'B',
      body: '',
      fireAt: noon.add(const Duration(minutes: 1)),
    );

    test('sorts by time and drops finished alarms', () {
      expect(pendingAlarms([later, alarm], {}).map((a) => a.id), ['a', 'b']);
      expect(pendingAlarms([later, alarm], {'a': null}).map((a) => a.id), [
        'b',
      ]);
    });

    test('moves a snoozed alarm to its new time', () {
      final until = noon.add(const Duration(minutes: 5));
      final pending = pendingAlarms([alarm, later], {'a': until});
      expect(pending.map((a) => a.id), ['b', 'a']);
      expect(pending.last.fireAt, until);
    });
  });

  test('files keep alarms, outcomes and log', () {
    final dir = Directory.systemTemp.createTempSync('threshold');
    addTearDown(() => dir.deleteSync(recursive: true));
    final files = AlarmFiles(dir);
    expect(files.readAlarms(), isEmpty);

    files.writeAlarms([alarm]);
    files.writeOutcomes({'a': noon, 'b': null});
    for (final event in [AlarmEvent.fired, AlarmEvent.stopped]) {
      files.appendLog(AlarmLogEntry(at: noon, event: event, title: 'A'));
    }

    expect(files.readAlarms().single.toJson(), alarm.toJson());
    expect(files.readOutcomes(), {'a': noon, 'b': null});
    expect(files.readLog().map((e) => e.event), [
      AlarmEvent.fired,
      AlarmEvent.stopped,
    ]);
  });
}
