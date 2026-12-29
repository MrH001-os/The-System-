enum AlarmEvent {
  scheduled,
  cancelled,
  rearmed,
  fired,
  stopped,
  snoozed,
  missed,
}

/// The JSON form is also written by the Kotlin code in `app/android`.
class AlarmLogEntry {
  const AlarmLogEntry({
    required this.at,
    required this.event,
    required this.title,
    this.detail = '',
  });

  factory AlarmLogEntry.fromJson(Map<String, dynamic> json) => AlarmLogEntry(
    at: DateTime.fromMillisecondsSinceEpoch(json['at'] as int),
    event: AlarmEvent.values.byName(json['event'] as String),
    title: json['title'] as String,
    detail: json['detail'] as String,
  );

  final DateTime at;
  final AlarmEvent event;
  final String title;
  final String detail;

  Map<String, dynamic> toJson() => {
    'at': at.millisecondsSinceEpoch,
    'event': event.name,
    'title': title,
    'detail': detail,
  };
}
