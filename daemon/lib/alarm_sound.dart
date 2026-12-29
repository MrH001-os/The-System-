import 'dart:async';
import 'dart:io';

/// Repeats a player command until stopped.
class AlarmSound {
  AlarmSound(this._command);

  final List<String> _command;
  Process? _player;
  bool _playing = false;

  Future<void> start() async {
    _playing = true;
    while (_playing) {
      final player = await Process.start(_command.first, _command.sublist(1));
      _player = player;
      if (!_playing) player.kill();
      unawaited(player.stdout.drain<void>());
      unawaited(player.stderr.forEach(stderr.add));
      final code = await player.exitCode;
      if (_playing && code != 0) {
        // The audio server may still be starting right after login.
        await Future<void>.delayed(const Duration(seconds: 1));
      }
    }
  }

  void stop() {
    _playing = false;
    _player?.kill();
  }
}
