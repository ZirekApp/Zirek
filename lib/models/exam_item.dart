/// Represents an upcoming exam with room, date/time, and study notes.
class ExamItem {
  final String id;
  final String subject;
  final String title;
  final String room;
  final DateTime dateTime;
  final String notes;
  final int colorValue;

  const ExamItem({
    required this.id,
    required this.subject,
    required this.title,
    this.room = '',
    required this.dateTime,
    this.notes = '',
    this.colorValue = 0xFFDC2626,
  });

  bool get isPast => dateTime.isBefore(DateTime.now());

  ExamItem copyWith({
    String? id,
    String? subject,
    String? title,
    String? room,
    DateTime? dateTime,
    String? notes,
    int? colorValue,
  }) {
    return ExamItem(
      id: id ?? this.id,
      subject: subject ?? this.subject,
      title: title ?? this.title,
      room: room ?? this.room,
      dateTime: dateTime ?? this.dateTime,
      notes: notes ?? this.notes,
      colorValue: colorValue ?? this.colorValue,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'subject': subject,
        'title': title,
        'room': room,
        'dateTime': dateTime.toIso8601String(),
        'notes': notes,
        'colorValue': colorValue,
      };

  factory ExamItem.fromJson(Map<String, dynamic> json) => ExamItem(
        id: json['id'] as String,
        subject: json['subject'] as String,
        title: (json['title'] as String?) ?? '',
        room: (json['room'] as String?) ?? '',
        dateTime: DateTime.parse(json['dateTime'] as String),
        notes: (json['notes'] as String?) ?? '',
        colorValue: (json['colorValue'] as int?) ?? 0xFFDC2626,
      );
}
