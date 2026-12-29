/// One alarm, with every rule a platform needs to deliver it.
///
/// The JSON form is also read by the Kotlin code in `app/android`.
class Alarm {
  const Alarm({
    required this.id,
    required this.title,
    required this.body,
    required this.fireAt,
    this.grace = const Duration(minutes: 10),
    this.ringFor = const Duration(minutes: 5),
    this.snoozeFor = const Duration(minutes: 5),
  });

  factory Alarm.test({required DateTime now, required Duration delay}) {
    final fireAt = now.add(delay);
    return Alarm(
      id: 'test-${fireAt.millisecondsSinceEpoch}',
      title: 'Test alarm',
      body: 'If you can hear this, the alarm works.',
      fireAt: fireAt,
    );
  }

  factory Alarm.fromJson(Map<String, dynamic> json) => Alarm(
    id: json['id'] as String,
    title: json['title'] as String,
    body: json['body'] as String,
    fireAt: DateTime.fromMillisecondsSinceEpoch(json['fireAt'] as int),
    grace: Duration(milliseconds: json['graceMs'] as int),
    ringFor: Duration(milliseconds: json['ringMs'] as int),
    snoozeFor: Duration(milliseconds: json['snoozeMs'] as int),
  );

  final String id;
  final String title;
  final String body;
  final DateTime fireAt;

  /// How late the alarm may still ring, for example after a reboot.
  /// Later than this it is reported as missed instead.
  final Duration grace;

  /// How long it rings without an answer before it counts as missed.
  final Duration ringFor;
  final Duration snoozeFor;

  Alarm movedTo(DateTime time) => Alarm(
    id: id,
    title: title,
    body: body,
    fireAt: time,
    grace: grace,
    ringFor: ringFor,
    snoozeFor: snoozeFor,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'body': body,
    'fireAt': fireAt.millisecondsSinceEpoch,
    'graceMs': grace.inMilliseconds,
    'ringMs': ringFor.inMilliseconds,
    'snoozeMs': snoozeFor.inMilliseconds,
  };
}
