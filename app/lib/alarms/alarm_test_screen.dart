import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:threshold_core/threshold_core.dart';

import 'alarm_platform.dart';
import 'android_alarms.dart';

class AlarmTestScreen extends StatefulWidget {
  const AlarmTestScreen({super.key, required this.platform});

  final AlarmPlatform platform;

  @override
  State<AlarmTestScreen> createState() => _AlarmTestScreenState();
}

class _AlarmTestScreenState extends State<AlarmTestScreen> {
  late final Timer _refreshTimer;
  List<Alarm> _pending = [];
  List<AlarmLogEntry> _log = [];
  List<AlarmCheck> _checks = [];

  @override
  void initState() {
    super.initState();
    // The alarm code runs outside Flutter, so its changes have to be read.
    _refreshTimer = Timer.periodic(
      const Duration(seconds: 1),
      (_) => _refresh(),
    );
    unawaited(_refresh());
  }

  @override
  void dispose() {
    _refreshTimer.cancel();
    super.dispose();
  }

  Future<void> _refresh() async {
    final pending = await widget.platform.pending();
    final log = await widget.platform.log();
    final checks = await widget.platform.checks();
    if (!mounted) return;
    setState(() {
      _pending = pending;
      _log = log.reversed.toList();
      _checks = checks;
    });
  }

  Future<void> _schedule(List<Duration> delays) async {
    final now = DateTime.now();
    await widget.platform.add([
      for (final delay in delays) Alarm.test(now: now, delay: delay),
    ]);
    await _refresh();
  }

  Future<void> _cancel(Alarm alarm) async {
    await widget.platform.cancel(alarm);
    await _refresh();
  }

  @override
  Widget build(BuildContext context) {
    final platform = widget.platform;
    return Scaffold(
      appBar: AppBar(title: const Text('Alarm test')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _scheduleButton('In 10 seconds', const [Duration(seconds: 10)]),
              _scheduleButton('In 1 minute', const [Duration(minutes: 1)]),
              _scheduleButton('In 5 minutes', const [Duration(minutes: 5)]),
              _scheduleButton('Two together', const [
                Duration(seconds: 10),
                Duration(seconds: 15),
              ]),
            ],
          ),
          const _Heading('Device checks'),
          for (final check in _checks) _CheckTile(check),
          if (platform is AndroidAlarms)
            ListTile(
              leading: const Icon(Icons.info_outline),
              title: const Text('Honor: allow background work'),
              subtitle: const Text(
                'In the phone settings, search for "App launch". Turn off '
                'automatic management for Threshold and allow all three '
                'options. The app cannot check this setting.',
              ),
              trailing: TextButton(
                onPressed: platform.openAppSettings,
                child: const Text('Open'),
              ),
            ),
          const _Heading('Scheduled'),
          if (_pending.isEmpty) const ListTile(title: Text('No alarms')),
          for (final alarm in _pending)
            ListTile(
              leading: const Icon(Icons.alarm),
              title: Text(_time(alarm.fireAt)),
              subtitle: Text(alarm.title),
              trailing: IconButton(
                tooltip: 'Cancel alarm',
                icon: const Icon(Icons.close),
                onPressed: () => _cancel(alarm),
              ),
            ),
          const _Heading('Log'),
          for (final entry in _log)
            ListTile(
              dense: true,
              title: Text('${_time(entry.at)}  ${entry.event.name}'),
              subtitle: Text(
                [
                  entry.title,
                  if (entry.detail.isNotEmpty) entry.detail,
                ].join(' · '),
              ),
            ),
        ],
      ),
    );
  }

  Widget _scheduleButton(String label, List<Duration> delays) =>
      FilledButton(onPressed: () => _schedule(delays), child: Text(label));
}

String _time(DateTime time) =>
    time.toIso8601String().substring(0, 19).replaceFirst('T', ' ');

class _Heading extends StatelessWidget {
  const _Heading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 24, bottom: 4),
    child: Text(text, style: Theme.of(context).textTheme.titleMedium),
  );
}

class _CheckTile extends StatelessWidget {
  const _CheckTile(this.check);

  final AlarmCheck check;

  @override
  Widget build(BuildContext context) => ListTile(
    leading: check.passed
        ? const Icon(Icons.check_circle, color: Colors.greenAccent)
        : const Icon(Icons.error, color: Colors.orangeAccent),
    title: Text(check.title),
    subtitle: Text(check.help),
    trailing: check.passed
        ? null
        : FilledButton.tonal(onPressed: check.fix, child: const Text('Fix')),
  );
}
