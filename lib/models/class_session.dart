import 'package:material_ui/material_ui.dart';

/// Represents a recurring weekly class/lecture in the student's timetable.
class ClassSession {
  final String id;
  final String subject;
  final String room;
  final String teacher;

  /// Day of week using ISO-8601 convention: 1 = Monday ... 7 = Sunday.
  final int dayOfWeek;

  /// Start time in minutes from midnight (e.g., 8:30 AM = 510).
  final int startMinutes;

  /// End time in minutes from midnight (e.g., 10:00 AM = 600).
  final int endMinutes;

  /// ARGB color value for the class card.
  final int colorValue;

  const ClassSession({
    required this.id,
    required this.subject,
    required this.room,
    required this.teacher,
    required this.dayOfWeek,
    required this.startMinutes,
    required this.endMinutes,
    required this.colorValue,
  });

  TimeOfDay get startTime =>
      TimeOfDay(hour: startMinutes ~/ 60, minute: startMinutes % 60);

  TimeOfDay get endTime =>
      TimeOfDay(hour: endMinutes ~/ 60, minute: endMinutes % 60);

  Color get color => Color(colorValue);

  String formatMinutes(int minutes) {
    final h = (minutes ~/ 60).toString().padLeft(2, '0');
    final m = (minutes % 60).toString().padLeft(2, '0');
    return '$h:$m';
  }

  String get timeRangeLabel =>
      '${formatMinutes(startMinutes)} - ${formatMinutes(endMinutes)}';

  ClassSession copyWith({
    String? id,
    String? subject,
    String? room,
    String? teacher,
    int? dayOfWeek,
    int? startMinutes,
    int? endMinutes,
    int? colorValue,
  }) {
    return ClassSession(
      id: id ?? this.id,
      subject: subject ?? this.subject,
      room: room ?? this.room,
      teacher: teacher ?? this.teacher,
      dayOfWeek: dayOfWeek ?? this.dayOfWeek,
      startMinutes: startMinutes ?? this.startMinutes,
      endMinutes: endMinutes ?? this.endMinutes,
      colorValue: colorValue ?? this.colorValue,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'subject': subject,
        'room': room,
        'teacher': teacher,
        'dayOfWeek': dayOfWeek,
        'startMinutes': startMinutes,
        'endMinutes': endMinutes,
        'colorValue': colorValue,
      };

  factory ClassSession.fromJson(Map<String, dynamic> json) => ClassSession(
        id: json['id'] as String,
        subject: json['subject'] as String,
        room: (json['room'] as String?) ?? '',
        teacher: (json['teacher'] as String?) ?? '',
        dayOfWeek: json['dayOfWeek'] as int,
        startMinutes: json['startMinutes'] as int,
        endMinutes: json['endMinutes'] as int,
        colorValue: (json['colorValue'] as int?) ?? 0xFF4F46E5,
      );
}
