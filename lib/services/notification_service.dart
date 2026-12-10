import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;
import '../models/class_session.dart';
import '../models/exam_item.dart';
import '../models/task_item.dart';

/// Free local notification service for Zirek (زیرەک):
/// - 24h & 2h before task deadlines
/// - 24h before exams
/// - 10 minutes before recurring weekly classes
/// - Daily 8:00 PM (20:00) evening study reminder
class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;

  static const int eveningReminderId = 800001;

  static const NotificationDetails _defaultDetails = NotificationDetails(
    android: AndroidNotificationDetails(
      'zirek_reminders',
      'Zirek Reminders',
      channelDescription: 'Deadlines, exams, classes, and evening reminders',
      importance: Importance.high,
      priority: Priority.high,
    ),
    iOS: DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    ),
    windows: WindowsNotificationDetails(),
  );

  Future<void> initialize() async {
    if (_initialized) return;
    try {
      tz_data.initializeTimeZones();
      const androidSettings =
          AndroidInitializationSettings('@mipmap/ic_launcher');
      const darwinSettings = DarwinInitializationSettings(
        requestAlertPermission: true,
        requestBadgePermission: true,
        requestSoundPermission: true,
      );
      const windowsSettings = WindowsInitializationSettings(
        appName: 'Zirek',
        appUserModelId: 'com.zirek.zirek',
        guid: 'a8e5d8c4-9b1f-4e3a-9d6c-123456789abc',
      );
      const initSettings = InitializationSettings(
        android: androidSettings,
        iOS: darwinSettings,
        windows: windowsSettings,
      );
      await _plugin.initialize(settings: initSettings);

      if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
        await _plugin
            .resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin>()
            ?.requestNotificationsPermission();
      }
      _initialized = true;
    } catch (e) {
      debugPrint('NotificationService init skipped: $e');
    }
  }

  int _stableId(String key, int offset) =>
      ((key.hashCode & 0x0FFFFFFF) + offset) & 0x7FFFFFFF;

  Future<void> showInstant({
    required String title,
    required String body,
  }) async {
    if (!_initialized) await initialize();
    if (!_initialized) return;
    try {
      await _plugin.show(
        id: DateTime.now().millisecondsSinceEpoch & 0x7FFFFFFF,
        title: title,
        body: body,
        notificationDetails: _defaultDetails,
      );
    } catch (e) {
      debugPrint('showInstant error: $e');
    }
  }

  /// Schedules 24h and 2h reminders before a task deadline.
  Future<void> scheduleTaskReminders(TaskItem task, {required bool enabled}) async {
    if (!_initialized) return;
    final id24h = _stableId(task.id, 100);
    final id2h = _stableId(task.id, 200);
    await _safeCancel(id24h);
    await _safeCancel(id2h);

    if (!enabled || task.isCompleted) return;

    final now = DateTime.now();
    final before24h = task.dueDate.subtract(const Duration(hours: 24));
    final before2h = task.dueDate.subtract(const Duration(hours: 2));

    if (before24h.isAfter(now)) {
      await _safeZonedSchedule(
        id: id24h,
        title: '⏰ 24h: ${task.title}',
        body: task.subject.isNotEmpty
            ? '${task.subject} — 24 hours left before deadline'
            : '24 hours left before deadline',
        when: before24h,
      );
    }

    if (before2h.isAfter(now)) {
      await _safeZonedSchedule(
        id: id2h,
        title: '🔥 2h: ${task.title}',
        body: task.subject.isNotEmpty
            ? '${task.subject} — 2 hours left before deadline!'
            : '2 hours left before deadline!',
        when: before2h,
      );
    }
  }

  /// Schedules a reminder 24 hours before an exam.
  Future<void> scheduleExamReminder(ExamItem exam, {required bool enabled}) async {
    if (!_initialized) return;
    final id24h = _stableId(exam.id, 300);
    await _safeCancel(id24h);

    if (!enabled) return;
    final before24h = exam.dateTime.subtract(const Duration(hours: 24));
    if (before24h.isAfter(DateTime.now())) {
      await _safeZonedSchedule(
        id: id24h,
        title: '📝 Exam Tomorrow: ${exam.subject}',
        body: exam.room.isNotEmpty
            ? '${exam.title} • ${exam.room}'
            : exam.title,
        when: before24h,
      );
    }
  }

  /// Schedules a recurring weekly reminder 10 minutes before a class.
  Future<void> scheduleClassReminder(
    ClassSession session, {
    required bool enabled,
  }) async {
    if (!_initialized) return;
    final idClass = _stableId(session.id, 400);
    await _safeCancel(idClass);

    if (!enabled) return;

    final targetMinutes = session.startMinutes - 10;
    final adjustedDay = targetMinutes >= 0
        ? session.dayOfWeek
        : (session.dayOfWeek == 1 ? 7 : session.dayOfWeek - 1);
    final normalizedMinutes =
        targetMinutes >= 0 ? targetMinutes : targetMinutes + 1440;

    final nextOccurrence = _nextWeeklyDateTime(
      isoWeekday: adjustedDay,
      hour: normalizedMinutes ~/ 60,
      minute: normalizedMinutes % 60,
    );

    await _safeZonedSchedule(
      id: idClass,
      title: '📚 10m: ${session.subject}',
      body: [
        if (session.room.isNotEmpty) session.room,
        if (session.teacher.isNotEmpty) session.teacher,
        session.timeRangeLabel,
      ].join(' • '),
      when: nextOccurrence,
      matchComponents: DateTimeComponents.dayOfWeekAndTime,
    );
  }

  /// Schedules the daily 8:00 PM (20:00) evening study & tasks reminder.
  Future<void> scheduleEveningReminder({required bool enabled}) async {
    if (!_initialized) return;
    await _safeCancel(eveningReminderId);
    if (!enabled) return;

    final now = DateTime.now();
    var target = DateTime(now.year, now.month, now.day, 20, 0);
    if (!target.isAfter(now)) {
      target = target.add(const Duration(days: 1));
    }

    await _safeZonedSchedule(
      id: eveningReminderId,
      title: '🌙 زیرەک | Zirek — 8:00 PM',
      body: 'ئەرکەکانی سبەینێ و خشتەی وانەکانت بپشکنە!',
      when: target,
      matchComponents: DateTimeComponents.time,
    );
  }

  DateTime _nextWeeklyDateTime({
    required int isoWeekday,
    required int hour,
    required int minute,
  }) {
    final now = DateTime.now();
    var daysUntil = (isoWeekday - now.weekday) % 7;
    var candidate =
        DateTime(now.year, now.month, now.day + daysUntil, hour, minute);
    if (!candidate.isAfter(now)) {
      candidate = candidate.add(const Duration(days: 7));
    }
    return candidate;
  }

  Future<void> _safeZonedSchedule({
    required int id,
    required String title,
    required String body,
    required DateTime when,
    DateTimeComponents? matchComponents,
  }) async {
    try {
      final tzDate = tz.TZDateTime.from(when, tz.local);
      await _plugin.zonedSchedule(
        id: id,
        title: title,
        body: body,
        scheduledDate: tzDate,
        notificationDetails: _defaultDetails,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: matchComponents,
      );
    } catch (e) {
      debugPrint('zonedSchedule skipped ($id): $e');
    }
  }

  Future<void> _safeCancel(int id) async {
    try {
      await _plugin.cancel(id: id);
    } catch (_) {}
  }

  Future<void> cancelTaskReminders(String taskId) async {
    if (!_initialized) return;
    await _safeCancel(_stableId(taskId, 100));
    await _safeCancel(_stableId(taskId, 200));
  }

  Future<void> cancelExamReminder(String examId) async {
    if (!_initialized) return;
    await _safeCancel(_stableId(examId, 300));
  }

  Future<void> cancelClassReminder(String classId) async {
    if (!_initialized) return;
    await _safeCancel(_stableId(classId, 400));
  }
}
