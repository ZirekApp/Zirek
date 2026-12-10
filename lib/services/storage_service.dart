import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/class_session.dart';
import '../models/exam_item.dart';
import '../models/note_item.dart';
import '../models/task_item.dart';

class StorageService {
  static const _kClasses = 'zirek_classes';
  static const _kTasks = 'zirek_tasks';
  static const _kExams = 'zirek_exams';
  static const _kNotes = 'zirek_notes';
  static const _kLocale = 'zirek_locale';
  static const _kDarkMode = 'zirek_dark_mode';
  static const _kPomodoroCount = 'zirek_pomodoro_count';
  static const _kNotifDeadlines = 'zirek_notif_deadlines';
  static const _kNotifExams = 'zirek_notif_exams';
  static const _kNotifClasses = 'zirek_notif_classes';
  static const _kNotifEvening = 'zirek_notif_evening';
  static const _kCloudinaryCloud = 'zirek_cloudinary_cloud';
  static const _kCloudinaryPreset = 'zirek_cloudinary_preset';

  Future<SharedPreferences> get _prefs => SharedPreferences.getInstance();

  Future<List<ClassSession>> loadClasses() async {
    final prefs = await _prefs;
    final raw = prefs.getString(_kClasses);
    if (raw == null || raw.isEmpty) return [];
    final list = jsonDecode(raw) as List<dynamic>;
    return list
        .map((e) => ClassSession.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> saveClasses(List<ClassSession> items) async {
    final prefs = await _prefs;
    await prefs.setString(
      _kClasses,
      jsonEncode(items.map((e) => e.toJson()).toList()),
    );
  }

  Future<List<TaskItem>> loadTasks() async {
    final prefs = await _prefs;
    final raw = prefs.getString(_kTasks);
    if (raw == null || raw.isEmpty) return [];
    final list = jsonDecode(raw) as List<dynamic>;
    return list
        .map((e) => TaskItem.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> saveTasks(List<TaskItem> items) async {
    final prefs = await _prefs;
    await prefs.setString(
      _kTasks,
      jsonEncode(items.map((e) => e.toJson()).toList()),
    );
  }

  Future<List<ExamItem>> loadExams() async {
    final prefs = await _prefs;
    final raw = prefs.getString(_kExams);
    if (raw == null || raw.isEmpty) return [];
    final list = jsonDecode(raw) as List<dynamic>;
    return list
        .map((e) => ExamItem.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> saveExams(List<ExamItem> items) async {
    final prefs = await _prefs;
    await prefs.setString(
      _kExams,
      jsonEncode(items.map((e) => e.toJson()).toList()),
    );
  }

  Future<List<NoteItem>> loadNotes() async {
    final prefs = await _prefs;
    final raw = prefs.getString(_kNotes);
    if (raw == null || raw.isEmpty) return [];
    final list = jsonDecode(raw) as List<dynamic>;
    return list
        .map((e) => NoteItem.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> saveNotes(List<NoteItem> items) async {
    final prefs = await _prefs;
    await prefs.setString(
      _kNotes,
      jsonEncode(items.map((e) => e.toJson()).toList()),
    );
  }

  Future<String> loadLocaleCode() async {
    final prefs = await _prefs;
    return prefs.getString(_kLocale) ?? 'ckb';
  }

  Future<void> saveLocaleCode(String code) async {
    final prefs = await _prefs;
    await prefs.setString(_kLocale, code);
  }

  Future<bool> loadDarkMode() async {
    final prefs = await _prefs;
    return prefs.getBool(_kDarkMode) ?? false;
  }

  Future<void> saveDarkMode(bool value) async {
    final prefs = await _prefs;
    await prefs.setBool(_kDarkMode, value);
  }

  Future<int> loadPomodoroCount() async {
    final prefs = await _prefs;
    return prefs.getInt(_kPomodoroCount) ?? 0;
  }

  Future<void> savePomodoroCount(int count) async {
    final prefs = await _prefs;
    await prefs.setInt(_kPomodoroCount, count);
  }

  Future<Map<String, bool>> loadNotificationPrefs() async {
    final prefs = await _prefs;
    return {
      'deadlines': prefs.getBool(_kNotifDeadlines) ?? true,
      'exams': prefs.getBool(_kNotifExams) ?? true,
      'classes': prefs.getBool(_kNotifClasses) ?? true,
      'evening': prefs.getBool(_kNotifEvening) ?? true,
    };
  }

  Future<void> saveNotificationPrefs({
    required bool deadlines,
    required bool exams,
    required bool classes,
    required bool evening,
  }) async {
    final prefs = await _prefs;
    await prefs.setBool(_kNotifDeadlines, deadlines);
    await prefs.setBool(_kNotifExams, exams);
    await prefs.setBool(_kNotifClasses, classes);
    await prefs.setBool(_kNotifEvening, evening);
  }

  Future<Map<String, String>> loadCloudinaryConfig() async {
    final prefs = await _prefs;
    return {
      'cloudName': prefs.getString(_kCloudinaryCloud) ?? '',
      'uploadPreset': prefs.getString(_kCloudinaryPreset) ?? '',
    };
  }

  Future<void> saveCloudinaryConfig({
    required String cloudName,
    required String uploadPreset,
  }) async {
    final prefs = await _prefs;
    await prefs.setString(_kCloudinaryCloud, cloudName.trim());
    await prefs.setString(_kCloudinaryPreset, uploadPreset.trim());
  }
}
