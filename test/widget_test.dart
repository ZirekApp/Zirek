import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zirek/l10n/app_localizations.dart';
import 'package:zirek/main.dart';
import 'package:zirek/models/class_session.dart';
import 'package:zirek/models/exam_item.dart';
import 'package:zirek/models/note_item.dart';
import 'package:zirek/models/task_item.dart';
import 'package:zirek/providers/app_provider.dart';
import 'package:zirek/services/cloudinary_service.dart';
import 'package:zirek/services/firebase_group_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Localization & RTL', () {
    test('Kurdish Sorani and Arabic are RTL, English is LTR', () {
      const ckb = AppLocalizations(Locale('ckb'));
      const ar = AppLocalizations(Locale('ar'));
      const en = AppLocalizations(Locale('en'));

      expect(ckb.isRtl, isTrue);
      expect(ckb.textDirection, TextDirection.rtl);
      expect(ckb.tr('app_name'), 'زیرەک');

      expect(ar.isRtl, isTrue);
      expect(ar.textDirection, TextDirection.rtl);
      expect(ar.tr('app_name'), 'زيرك');

      expect(en.isRtl, isFalse);
      expect(en.textDirection, TextDirection.ltr);
      expect(en.tr('app_name'), 'Zirek');
    });
  });

  group('Cloudinary size validation & Invite Code', () {
    test('enforces 10MB image limit and 50MB video limit', () {
      expect(
        CloudinaryService.isSizeValid(
          bytes: 10 * 1024 * 1024,
          isVideo: false,
        ),
        isTrue,
      );
      expect(
        CloudinaryService.isSizeValid(
          bytes: 10 * 1024 * 1024 + 1,
          isVideo: false,
        ),
        isFalse,
      );
      expect(
        CloudinaryService.isSizeValid(
          bytes: 50 * 1024 * 1024,
          isVideo: true,
        ),
        isTrue,
      );
      expect(
        CloudinaryService.isSizeValid(
          bytes: 50 * 1024 * 1024 + 1,
          isVideo: true,
        ),
        isFalse,
      );
    });

    test('generates 6-character uppercase invite codes', () {
      final code = FirebaseGroupService.generateInviteCode();
      expect(code.length, 6);
      expect(code, equals(code.toUpperCase()));
    });
  });

  group('AppProvider state & weekly progress', () {
    test('adds timetable class, tasks, exams, notes and tracks weekly progress',
        () async {
      final provider = AppProvider();
      await provider.init();

      await provider.addOrUpdateClass(
        const ClassSession(
          id: '',
          subject: 'Mathematics',
          room: 'Hall B2',
          teacher: 'Dr. Azad',
          dayOfWeek: 1,
          startMinutes: 510,
          endMinutes: 600,
          colorValue: 0xFF4F46E5,
        ),
      );
      expect(provider.classes.length, 1);
      expect(provider.classesForDay(1).first.timeRangeLabel, '08:30 - 10:00');

      final now = DateTime.now();
      await provider.addOrUpdateTask(
        TaskItem(
          id: '',
          title: 'Physics Lab Report',
          subject: 'Physics',
          dueDate: now.add(const Duration(days: 1)),
          priority: TaskPriority.high,
          createdAt: now,
        ),
      );
      await provider.addOrUpdateTask(
        TaskItem(
          id: '',
          title: 'Chemistry Exercises',
          subject: 'Chemistry',
          dueDate: now.add(const Duration(days: 2)),
          priority: TaskPriority.medium,
          createdAt: now,
        ),
      );
      expect(provider.weeklyTotalCount, 2);
      expect(provider.weeklyCompletedCount, 0);
      expect(provider.weeklyProgress, 0.0);

      await provider.toggleTaskCompleted(provider.tasks.first.id);
      expect(provider.weeklyCompletedCount, 1);
      expect(provider.weeklyProgress, 0.5);

      await provider.addOrUpdateExam(
        ExamItem(
          id: '',
          subject: 'Biology',
          title: 'Midterm',
          room: 'Lab 3',
          dateTime: now.add(const Duration(days: 5)),
        ),
      );
      expect(provider.upcomingExams.length, 1);

      await provider.addOrUpdateNote(
        NoteItem(
          id: '',
          title: 'Chapter 4 Formulas',
          content: 'F = m * a',
          subject: 'Physics',
          updatedAt: now,
        ),
      );
      expect(provider.notes.length, 1);

      await provider.incrementPomodoro();
      expect(provider.pomodoroCount, 1);
    });
  });

  testWidgets('ZirekApp renders Kurdish UI by default and switches tabs',
      (WidgetTester tester) async {
    final provider = AppProvider();
    await provider.init();

    await tester.pumpWidget(
      ChangeNotifierProvider<AppProvider>.value(
        value: provider,
        child: const ZirekApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('زیرەک'), findsWidgets);
    expect(find.text('خشتە'), findsOneWidget);
    expect(find.text('ئەرکەکان'), findsOneWidget);
    expect(find.text('گروپی کڵاس'), findsOneWidget);
  });
}
