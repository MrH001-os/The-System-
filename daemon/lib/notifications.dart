import 'dart:async';

import 'package:dbus/dbus.dart';

const _interface = 'org.freedesktop.Notifications';

/// Desktop notifications through org.freedesktop.Notifications.
class Notifications {
  Notifications(DBusClient bus)
    : _object = DBusRemoteObject(
        bus,
        name: _interface,
        path: DBusObjectPath('/org/freedesktop/Notifications'),
      );

  final DBusRemoteObject _object;

  /// Shows a notification, replacing [replacesId] unless it is 0.
  Future<int> show({
    required String title,
    required String body,
    Map<String, String> actions = const {},
    int replacesId = 0,
  }) async {
    final response = await _object.callMethod(_interface, 'Notify', [
      const DBusString('Threshold'),
      DBusUint32(replacesId),
      const DBusString('alarm-symbolic'),
      DBusString(title),
      DBusString(body),
      DBusArray.string([
        for (final MapEntry(:key, :value) in actions.entries) ...[key, value],
      ]),
      DBusDict.stringVariant({'urgency': const DBusByte(2)}),
      const DBusInt32(0),
    ], replySignature: DBusSignature('u'));
    return response.returnValues.single.asUint32();
  }

  Future<void> close(int id) => _object.callMethod(
    _interface,
    'CloseNotification',
    [DBusUint32(id)],
    replySignature: DBusSignature(''),
  );

  DBusRemoteObjectSignalStream signal(String name) =>
      DBusRemoteObjectSignalStream(
        object: _object,
        interface: _interface,
        name: name,
      );
}

enum AlarmAnswer { stop, snooze }

/// The notification of a ringing alarm. It stays until answered or closed.
class RingingNotification {
  RingingNotification(this._notifications) {
    _actions = _notifications.signal('ActionInvoked').listen((signal) {
      if (signal.values[0].asUint32() != _id) return;
      _complete(AlarmAnswer.values.byName(signal.values[1].asString()));
    });
    _closes = _notifications.signal('NotificationClosed').listen((signal) {
      if (signal.values[0].asUint32() != _id || _answer.isCompleted) return;
      if (signal.values[1].asUint32() == _dismissedByUser) {
        _complete(AlarmAnswer.stop);
      } else {
        // Some desktops expire even critical notifications, which would leave
        // no way to stop the sound.
        _id = 0;
        unawaited(_show());
      }
    });
  }

  static const _dismissedByUser = 2;

  final Notifications _notifications;
  final _answer = Completer<AlarmAnswer>();
  late final StreamSubscription<DBusSignal> _actions;
  late final StreamSubscription<DBusSignal> _closes;
  int _id = 0;
  String _title = '';
  String _body = '';
  Duration _snoozeFor = Duration.zero;

  Future<AlarmAnswer> get answer => _answer.future;

  Future<void> update({
    required String title,
    required String body,
    required Duration snoozeFor,
  }) {
    _title = title;
    _body = body;
    _snoozeFor = snoozeFor;
    return _show();
  }

  Future<void> close() async {
    await _actions.cancel();
    await _closes.cancel();
    await _notifications.close(_id);
  }

  Future<void> _show() async {
    _id = await _notifications.show(
      title: _title,
      body: _body,
      actions: {
        AlarmAnswer.stop.name: 'Stop',
        AlarmAnswer.snooze.name: 'Snooze ${_snoozeFor.inMinutes} min',
      },
      replacesId: _id,
    );
  }

  void _complete(AlarmAnswer answer) {
    if (!_answer.isCompleted) _answer.complete(answer);
  }
}
