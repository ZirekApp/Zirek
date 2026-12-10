import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';
import '../models/class_group.dart';
import '../models/class_session.dart';
import '../models/exam_item.dart';
import '../models/note_item.dart';
import '../models/task_item.dart';
import '../services/firebase_group_service.dart';
import '../services/notification_service.dart';
import '../services/storage_service.dart';

class AppProvider extends ChangeNotifier {
  final StorageService _storage;
  final NotificationService _notifications;
  final Uuid _uuid = const Uuid();

  AppProvider({
    StorageService? storage,
    NotificationService? notifications,
  })  : _storage = storage ?? StorageService(),
        _notifications = notifications ?? NotificationService.instance;

  Locale _locale = const Locale('ckb');
  bool _isDarkMode = false;
  bool _isLoaded = false;

  List<ClassSession> _classes = [];
  List<TaskItem> _tasks = [];
  List<ExamItem> _exams = [];
  List<NoteItem> _notes = [];
  int _pomodoroCount = 0;

  bool _notifDeadlines = true;
  bool _notifExams = true;
  bool _notifClasses = true;
  bool _notifEvening = true;

  String _cloudinaryCloudName = '';
  String _cloudinaryUploadPreset = '';

  StreamSubscription<List<ClassGroup>>? _groupsSub;
  final Map<String, StreamSubscription<List<TaskItem>>> _groupTasksSubs = {};

  Locale get locale => _locale;
  bool get isDarkMode => _isDarkMode;
  bool get isLoaded => _isLoaded;

  List<ClassSession> get classes => List.unmodifiable(_classes);
  List<TaskItem> get tasks => List.unmodifiable(_tasks);
  List<ExamItem> get exams => List.unmodifiable(_exams);
  List<NoteItem> get notes => List.unmodifiable(_notes);
  int get pomodoroCount => _pomodoroCount;

  bool get notifDeadlines => _notifDeadlines;
  bool get notifExams => _notifExams;
  bool get notifClasses => _notifClasses;
  bool get notifEvening => _notifEvening;

  String get cloudinaryCloudName => _cloudinaryCloudName;
  String get cloudinaryUploadPreset => _cloudinaryUploadPreset;

  /// Tasks due within the current 7-day window (start of week to end of week).
  List<TaskItem> get weeklyTasks {
    final now = DateTime.now();
    // Saturday-based week start (common in Kurdistan/Iraq) or 7-day rolling window
    final start = DateTime(now.year, now.month, now.day)
        .subtract(const Duration(days: 3));
    final end = start.add(const Duration(days: 10));
    return _tasks
        .where((t) => !t.dueDate.isBefore(start) && t.dueDate.isBefore(end))
        .toList();
  }

  int get weeklyCompletedCount =>
      weeklyTasks.where((t) => t.isCompleted).length;

  int get weeklyTotalCount => weeklyTasks.length;

  /// Weekly completion progress between 0.0 and 1.0.
  double get weeklyProgress {
    if (weeklyTotalCount == 0) return 0.0;
    return weeklyCompletedCount / weeklyTotalCount;
  }

  List<ClassSession> classesForDay(int isoDay) {
    final list = _classes.where((c) => c.dayOfWeek == isoDay).toList()
      ..sort((a, b) => a.startMinutes.compareTo(b.startMinutes));
    return list;
  }

  List<ClassSession> get todayClasses => classesForDay(DateTime.now().weekday);

  List<TaskItem> get upcomingTasks {
    final list = _tasks.where((t) => !t.isCompleted).toList()
      ..sort((a, b) => a.dueDate.compareTo(b.dueDate));
    return list;
  }

  List<ExamItem> get upcomingExams {
    final now = DateTime.now();
    final list = _exams.where((e) => e.dateTime.isAfter(now)).toList()
      ..sort((a, b) => a.dateTime.compareTo(b.dateTime));
    return list;
  }

  Future<void> init() async {
    final localeCode = await _storage.loadLocaleCode();
    _locale = Locale(localeCode);
    _isDarkMode = await _storage.loadDarkMode();
    _classes = await _storage.loadClasses();
    _tasks = await _storage.loadTasks();
    _exams = await _storage.loadExams();
    _notes = await _storage.loadNotes();
    _pomodoroCount = await _storage.loadPomodoroCount();

    final nPrefs = await _storage.loadNotificationPrefs();
    _notifDeadlines = nPrefs['deadlines'] ?? true;
    _notifExams = nPrefs['exams'] ?? true;
    _notifClasses = nPrefs['classes'] ?? true;
    _notifEvening = nPrefs['evening'] ?? true;

    final cPrefs = await _storage.loadCloudinaryConfig();
    _cloudinaryCloudName = cPrefs['cloudName'] ?? '';
    _cloudinaryUploadPreset = cPrefs['uploadPreset'] ?? '';

    _isLoaded = true;
    notifyListeners();

    await _notifications.initialize();
    await _notifications.scheduleEveningReminder(enabled: _notifEvening);
    startGroupAssignmentSync();
  }

  /// Listens to all joined Firebase Class Groups and syncs Admin-published
  /// assignments directly into the student's personal Tasks list.
  void startGroupAssignmentSync() {
    _cancelGroupSync();
    final fb = FirebaseGroupService.instance;
    if (!fb.isReady || fb.currentUser == null) return;

    _groupsSub = fb.watchMyGroups().listen((groups) {
      final activeIds = groups.map((g) => g.id).toSet();
      for (final oldId in _groupTasksSubs.keys.toList()) {
        if (!activeIds.contains(oldId)) {
          _groupTasksSubs.remove(oldId)?.cancel();
        }
      }
      for (final group in groups) {
        if (_groupTasksSubs.containsKey(group.id)) continue;
        _groupTasksSubs[group.id] =
            fb.watchGroupAssignments(group).listen((assignments) {
          _mergeGroupAssignments(assignments);
        });
      }
    });
  }

  void _cancelGroupSync() {
    _groupsSub?.cancel();
    _groupsSub = null;
    for (final sub in _groupTasksSubs.values) {
      sub.cancel();
    }
    _groupTasksSubs.clear();
  }

  Future<void> _mergeGroupAssignments(List<TaskItem> incoming) async {
    var changed = false;
    final updated = List<TaskItem>.from(_tasks);
    for (final remote in incoming) {
      final idx = updated.indexWhere((t) => t.id == remote.id);
      if (idx == -1) {
        updated.add(remote);
        changed = true;
        await _notifications.scheduleTaskReminders(
          remote,
          enabled: _notifDeadlines,
        );
      } else {
        final existing = updated[idx];
        if (existing.title != remote.title ||
            existing.dueDate != remote.dueDate ||
            existing.description != remote.description ||
            existing.priority != remote.priority) {
          updated[idx] = remote.copyWith(isCompleted: existing.isCompleted);
          changed = true;
          await _notifications.scheduleTaskReminders(
            updated[idx],
            enabled: _notifDeadlines,
          );
        }
      }
    }
    if (changed) {
      _tasks = updated;
      await _storage.saveTasks(_tasks);
      notifyListeners();
    }
  }

  // --- Settings ---

  Future<void> setLocale(String languageCode) async {
    _locale = Locale(languageCode);
    await _storage.saveLocaleCode(languageCode);
    notifyListeners();
  }

  Future<void> setDarkMode(bool value) async {
    _isDarkMode = value;
    await _storage.saveDarkMode(value);
    notifyListeners();
  }

  Future<void> updateNotificationSettings({
    bool? deadlines,
    bool? exams,
    bool? classes,
    bool? evening,
  }) async {
    _notifDeadlines = deadlines ?? _notifDeadlines;
    _notifExams = exams ?? _notifExams;
    _notifClasses = classes ?? _notifClasses;
    _notifEvening = evening ?? _notifEvening;
    await _storage.saveNotificationPrefs(
      deadlines: _notifDeadlines,
      exams: _notifExams,
      classes: _notifClasses,
      evening: _notifEvening,
    );
    notifyListeners();

    await _notifications.scheduleEveningReminder(enabled: _notifEvening);
    for (final t in _tasks) {
      await _notifications.scheduleTaskReminders(t, enabled: _notifDeadlines);
    }
    for (final e in _exams) {
      await _notifications.scheduleExamReminder(e, enabled: _notifExams);
    }
    for (final c in _classes) {
      await _notifications.scheduleClassReminder(c, enabled: _notifClasses);
    }
  }

  Future<void> saveCloudinaryConfig({
    required String cloudName,
    required String uploadPreset,
  }) async {
    _cloudinaryCloudName = cloudName.trim();
    _cloudinaryUploadPreset = uploadPreset.trim();
    await _storage.saveCloudinaryConfig(
      cloudName: _cloudinaryCloudName,
      uploadPreset: _cloudinaryUploadPreset,
    );
    notifyListeners();
  }

  // --- Timetable CRUD ---

  Future<void> addOrUpdateClass(ClassSession session) async {
    final isNew = session.id.isEmpty;
    final item = isNew ? session.copyWith(id: _uuid.v4()) : session;
    final idx = _classes.indexWhere((c) => c.id == item.id);
    if (idx == -1) {
      _classes = [..._classes, item];
    } else {
      final copy = List<ClassSession>.from(_classes);
      copy[idx] = item;
      _classes = copy;
    }
    await _storage.saveClasses(_classes);
    await _notifications.scheduleClassReminder(item, enabled: _notifClasses);
    notifyListeners();
  }

  Future<void> deleteClass(String id) async {
    _classes = _classes.where((c) => c.id != id).toList();
    await _storage.saveClasses(_classes);
    await _notifications.cancelClassReminder(id);
    notifyListeners();
  }

  // --- Tasks CRUD ---

  Future<void> addOrUpdateTask(TaskItem task) async {
    final isNew = task.id.isEmpty;
    final item = isNew ? task.copyWith(id: _uuid.v4()) : task;
    final idx = _tasks.indexWhere((t) => t.id == item.id);
    if (idx == -1) {
      _tasks = [..._tasks, item];
    } else {
      final copy = List<TaskItem>.from(_tasks);
      copy[idx] = item;
      _tasks = copy;
    }
    await _storage.saveTasks(_tasks);
    await _notifications.scheduleTaskReminders(item, enabled: _notifDeadlines);
    notifyListeners();
  }

  Future<void> toggleTaskCompleted(String id) async {
    final idx = _tasks.indexWhere((t) => t.id == id);
    if (idx == -1) return;
    final updated = _tasks[idx].copyWith(isCompleted: !_tasks[idx].isCompleted);
    final copy = List<TaskItem>.from(_tasks);
    copy[idx] = updated;
    _tasks = copy;
    await _storage.saveTasks(_tasks);
    await _notifications.scheduleTaskReminders(
      updated,
      enabled: _notifDeadlines,
    );
    notifyListeners();
  }

  Future<void> deleteTask(String id) async {
    _tasks = _tasks.where((t) => t.id != id).toList();
    await _storage.saveTasks(_tasks);
    await _notifications.cancelTaskReminders(id);
    notifyListeners();
  }

  // --- Exams CRUD ---

  Future<void> addOrUpdateExam(ExamItem exam) async {
    final isNew = exam.id.isEmpty;
    final item = isNew ? exam.copyWith(id: _uuid.v4()) : exam;
    final idx = _exams.indexWhere((e) => e.id == item.id);
    if (idx == -1) {
      _exams = [..._exams, item];
    } else {
      final copy = List<ExamItem>.from(_exams);
      copy[idx] = item;
      _exams = copy;
    }
    await _storage.saveExams(_exams);
    await _notifications.scheduleExamReminder(item, enabled: _notifExams);
    notifyListeners();
  }

  Future<void> deleteExam(String id) async {
    _exams = _exams.where((e) => e.id != id).toList();
    await _storage.saveExams(_exams);
    await _notifications.cancelExamReminder(id);
    notifyListeners();
  }

  // --- Notes CRUD ---

  Future<void> addOrUpdateNote(NoteItem note) async {
    final isNew = note.id.isEmpty;
    final item = isNew
        ? note.copyWith(id: _uuid.v4(), updatedAt: DateTime.now())
        : note.copyWith(updatedAt: DateTime.now());
    final idx = _notes.indexWhere((n) => n.id == item.id);
    if (idx == -1) {
      _notes = [item, ..._notes];
    } else {
      final copy = List<NoteItem>.from(_notes);
      copy[idx] = item;
      _notes = copy;
    }
    await _storage.saveNotes(_notes);
    notifyListeners();
  }

  Future<void> deleteNote(String id) async {
    _notes = _notes.where((n) => n.id != id).toList();
    await _storage.saveNotes(_notes);
    notifyListeners();
  }

  // --- Pomodoro ---

  Future<void> incrementPomodoro() async {
    _pomodoroCount += 1;
    await _storage.savePomodoroCount(_pomodoroCount);
    notifyListeners();
  }

  @override
  void dispose() {
    _cancelGroupSync();
    super.dispose();
  }
}
