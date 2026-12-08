import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/app/app.dart';
import 'package:mobile/app/signature_welcome.dart';
import 'package:mobile/app/app_router.dart';
import 'package:mobile/app/app_session.dart';
import 'package:mobile/app/navigation_plan.dart';
import 'package:mobile/core/theme/app_tokens.dart';
import 'package:mobile/core/components/reference_question_picture.dart';
import 'package:mobile/features/student/student_demo_store.dart';
import 'package:mobile/features/teacher/teacher_demo_store.dart';

void main() {
  setUp(() {
    AppSession.end();
    // The one-entry overlay has its own lifecycle tests.
    SignatureWelcome.hasPlayed = true;
  });

  testWidgets('cold app launch shows Welcome before automatic login', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 844);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const BacaTepatApp());
    await tester.pump();
    expect(find.byKey(const ValueKey('welcome-skip')), findsOneWidget);
    expect(find.text('Siap membaca hari ini?'), findsNothing);
    expect(AppRouter.navigatorKey.currentState!.canPop(), isFalse);
    expect(find.text('Saya Siswa'), findsOneWidget);
    expect(find.text('Saya Guru'), findsOneWidget);
    expect(find.textContaining('Bunyi menjadi kata.'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pump(const Duration(milliseconds: 4999));
    expect(find.byKey(const ValueKey('welcome-skip')), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 1));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('welcome-skip')), findsNothing);
    expect(find.text('Siap membaca hari ini?'), findsOneWidget);
    expect(AppRouter.navigatorKey.currentState!.canPop(), isFalse);
  });

  testWidgets('Welcome advances to login and role can be selected there', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const BacaTepatApp());
    await tester.pump();
    expect(find.byKey(const ValueKey('welcome-skip')), findsOneWidget);
    await tester.ensureVisible(find.byKey(const ValueKey('welcome-skip')));
    await tester.tap(find.byKey(const ValueKey('welcome-skip')));
    await tester.pumpAndSettle();
    expect(find.text('Siap membaca hari ini?'), findsOneWidget);
    expect(find.byKey(const ValueKey('choose-teacher')), findsNothing);

    await tester.ensureVisible(find.byKey(const ValueKey('login-toggle-role')));
    await tester.tap(find.byKey(const ValueKey('login-toggle-role')));
    await tester.pumpAndSettle();
    expect(find.text('Mari dampingi langkah mereka.'), findsOneWidget);
    await tester.enterText(
      find.byKey(const ValueKey('login-username')),
      'guru-demo',
    );
    await tester.enterText(
      find.byKey(const ValueKey('login-password')),
      'demo',
    );
    await tester.ensureVisible(find.byKey(const ValueKey('login-submit')));
    await tester.tap(find.byKey(const ValueKey('login-submit')));
    await tester.pumpAndSettle();
    expect(AppSession.role, AppRole.teacher);
    expect(AppSession.userId, 1);
    expect(AppSession.teacherId, 1);
    expect(find.text('Yang perlu perhatian hari ini.'), findsOneWidget);
  });

  testWidgets('student login opens the student home and bottom navigation', (
    tester,
  ) async {
    await _openRoute(tester, '/siswa/login', width: 390);
    expect(find.text('Siap membaca hari ini?'), findsOneWidget);
    await tester.enterText(
      find.byKey(const ValueKey('login-username')),
      'andi.1a',
    );
    await tester.enterText(
      find.byKey(const ValueKey('login-password')),
      'demo',
    );
    await tester.ensureVisible(find.byKey(const ValueKey('login-submit')));
    await tester.tap(find.byKey(const ValueKey('login-submit')));
    await tester.pumpAndSettle();
    expect(AppSession.role, AppRole.student);
    expect(AppSession.userId, 101);
    expect(AppSession.studentId, 1);
    expect(find.text('Selamat pagi,'), findsOneWidget);
    expect(find.byKey(const ValueKey('student-tab-S4')), findsOneWidget);
    expect(find.byKey(const ValueKey('student-tab-S9')), findsOneWidget);
  });

  testWidgets('all planned routes render at phone and wide widths', (
    tester,
  ) async {
    for (final width in const [320.0, 390.0, 1280.0]) {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = Size(width, width == 1280 ? 900 : 844);
      for (final screen in NavigationPlan.teacher) {
        await _openRoute(
          tester,
          screen.path,
          width: width,
          role: AppRole.teacher,
        );
        expect(
          tester.takeException(),
          isNull,
          reason: '${screen.id} at $width',
        );
      }
      for (final screen in NavigationPlan.student) {
        await _openRoute(
          tester,
          screen.path,
          width: width,
          role: AppRole.student,
        );
        expect(
          tester.takeException(),
          isNull,
          reason: '${screen.id} at $width',
        );
      }
    }
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  });

  testWidgets('focus pages opened directly can return to primary navigation', (
    tester,
  ) async {
    for (final (path, role, expected) in [
      ('/siswa/latihan/kenali-huruf', AppRole.student, 'Pilih latihannya'),
      ('/siswa/latihan/kerjakan', AppRole.student, 'Pilih latihannya'),
      ('/guru/rekaman', AppRole.teacher, 'Yang perlu perhatian hari ini.'),
    ]) {
      await _openRoute(tester, path, width: 390, role: role);
      await tester.tap(find.byTooltip('Kembali').first);
      await tester.pumpAndSettle();
      expect(find.text(expected), findsOneWidget, reason: path);
      expect(tester.takeException(), isNull, reason: path);
    }
  });

  test('navigation inventory and main theme contrast are preserved', () {
    expect(NavigationPlan.teacher, hasLength(19));
    expect(NavigationPlan.student, hasLength(12));
    expect(
      NavigationPlan.student.any((screen) => screen.path == '/siswa/baca-suara'),
      isTrue,
    );
    expect(
      _contrastRatio(AppTokens.text, AppTokens.background),
      greaterThan(7),
    );
    expect(_contrastRatio(Colors.white, AppTokens.primary), greaterThan(4.5));
  });

  testWidgets('practice follows its material and scores the matching aspect', (
    tester,
  ) async {
    final question = TeacherDemoStore.instance
        .practiceQuestionsForMaterial(5)
        .single;
    await _openRoute(
      tester,
      '/siswa/latihan',
      width: 390,
      role: AppRole.student,
    );
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('practice-material-5')),
      220,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.byKey(const ValueKey('practice-material-5')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('material-start-exercise')),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.byKey(const ValueKey('material-start-exercise')));
    await tester.pumpAndSettle();

    expect(find.text('1 dari 1'), findsOneWidget);
    expect(find.text(question.prompt), findsOneWidget);
    expect(find.byType(ReferenceQuestionPicture), findsOneWidget);
    final correctAnswer =
        find.byKey(ValueKey('exercise-answer-${question.correctAnswerIndex}'));
    await tester.ensureVisible(correctAnswer);
    await tester.tap(correctAnswer);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('exercise-next')));
    await tester.pumpAndSettle();

    expect(find.text('100%'), findsOneWidget);
    expect(StudentDemoStore.instance.practiceScores['huruf'], 100);
  });

  testWidgets('wrong practice answer shows a hint without marking the key', (
    tester,
  ) async {
    final question = TeacherDemoStore.instance
        .practiceQuestionsForMaterial(5)
        .single;
    await _openRoute(
      tester,
      '/siswa/latihan',
      width: 390,
      role: AppRole.student,
    );
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('practice-material-5')),
      220,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.byKey(const ValueKey('practice-material-5')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('material-start-exercise')),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.byKey(const ValueKey('material-start-exercise')));
    await tester.pumpAndSettle();

    final wrongAnswer = find.byKey(
      ValueKey(
        'exercise-answer-${(question.correctAnswerIndex! + 1) % question.choices.length}',
      ),
    );
    await tester.ensureVisible(wrongAnswer);
    await tester.tap(wrongAnswer);
    await tester.pumpAndSettle();

    expect(find.text('Tidak apa-apa. ${question.hint}'), findsOneWidget);
    expect(find.text(question.correctFeedback), findsNothing);
    await tester.ensureVisible(find.byKey(const ValueKey('exercise-next')));
    await tester.tap(find.byKey(const ValueKey('exercise-next')));
    await tester.pumpAndSettle();
    expect(find.text('0%'), findsOneWidget);
    expect(find.text('TERUS BERLATIH'), findsOneWidget);
    expect(find.text('DIKUASAI'), findsNothing);
  });
  testWidgets('diagnostic retains the first answer after feedback', (
    tester,
  ) async {
    await _openRoute(
      tester,
      '/siswa/diagnostik',
      width: 390,
      role: AppRole.student,
    );
    await tester.tap(find.byKey(const ValueKey('diagnostic-answer-1')));
    await tester.pumpAndSettle();
    expect(
      find.text('Sebutkan nama bendanya, lalu dengarkan bunyi paling awal.'),
      findsOneWidget,
    );
    expect(
      find.text('Tepat! Kamu menemukan bunyi huruf awalnya.'),
      findsNothing,
    );

    await tester.tap(find.byKey(const ValueKey('diagnostic-answer-0')));
    await tester.pumpAndSettle();
    expect(
      find.text('Tepat! Kamu menemukan bunyi huruf awalnya.'),
      findsNothing,
    );
  });
}

Future<void> _openRoute(
  WidgetTester tester,
  String path, {
  required double width,
  AppRole? role,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = Size(width, width == 1280 ? 900 : 844);
  await tester.pumpWidget(const BacaTepatApp());
  await tester.pump();
  AppSession.end();
  StudentDemoStore.instance.resetForTests();
  if (role == AppRole.student) {
    AppSession.startStudent(user: 101, student: 1);
  } else if (role == AppRole.teacher) {
    AppSession.startTeacher(user: 1, teacher: 1);
  }
  AppRouter.navigatorKey.currentState!.pushNamedAndRemoveUntil(
    path,
    (_) => false,
  );
  await tester.pumpAndSettle();
}

double _contrastRatio(Color foreground, Color background) {
  double luminance(Color color) {
    double channel(double normalized) => normalized <= 0.04045
        ? normalized / 12.92
        : math.pow((normalized + 0.055) / 1.055, 2.4).toDouble();
    return 0.2126 * channel(color.r) +
        0.7152 * channel(color.g) +
        0.0722 * channel(color.b);
  }

  final values = [luminance(foreground), luminance(background)]..sort();
  return (values[1] + 0.05) / (values[0] + 0.05);
}
