import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/app/app_session.dart';
import 'package:mobile/features/student/mastery_history_chart.dart';
import 'package:mobile/features/student/progress/student_progress_chart.dart';
import 'package:mobile/features/student/progress/student_progress_page.dart';
import 'package:mobile/features/student/student_demo_store.dart';

void main() {
  test(
    'chart orders timestamps without changing source; zero remains measured',
    () {
      final points = [
        MasteryPoint(recordedAt: DateTime(2026, 12, 8), score: 75),
        MasteryPoint(recordedAt: DateTime(2026, 12, 1), score: 0),
        MasteryPoint(recordedAt: DateTime(2026, 12, 5), score: 101),
      ];
      expect(studentChartPoints(points).map((row) => row.score), [0, 75]);
      expect(points.map((row) => row.score), [75, 0, 101]);
    },
  );

  testWidgets(
    'single zero observation has a truthful limited-history state and readable values',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: StudentProgressChart(
                points: [
                  MasteryPoint(recordedAt: DateTime(2026, 12, 8, 9), score: 0),
                ],
                aspectLabel: 'Huruf',
                color: Colors.teal,
              ),
            ),
          ),
        ),
      );
      expect(find.textContaining('Baru satu hasil'), findsOneWidget);
      await tester.tap(find.text('Lihat 1 hasil belajar'));
      await tester.pumpAndSettle();
      expect(find.text('8 Des 2026 · 09:00'), findsOneWidget);
      expect(find.text('0%'), findsNWidgets(2));
      expect(tester.takeException(), isNull);
    },
  );

  for (final width in [360.0, 390.0, 430.0, 1024.0]) {
    testWidgets('student progress score mapping at ${width.toInt()}px', (
      tester,
    ) async {
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final store = StudentDemoStore.instance;
      store.resetForTests();
      store.loadAccount({
        'practice': [],
        'mastery': [
          for (final row in [
            (3, 'huruf', 75, '2026-12-08'),
            (1, 'huruf', 0, '2026-11-01'),
            (2, 'huruf', 50, '2026-11-02'),
            (4, 'suku_kata', 72, '2026-12-06'),
          ])
            {
              'id': row.$1,
              'student_id': 1,
              'class_id': 1,
              'aspect_code': row.$2,
              'score': row.$3,
              'recorded_at': row.$4,
              'observed_level': 1,
              'mastery_status': 'practicing',
              'source_type': 'practice',
              'practice_attempt_id': 1,
              'reason': 'QA',
            },
        ],
        'diagnostics': [],
        'recommendations': [],
        'gaps': [],
      });
      AppSession.startStudent(user: 101, student: 1);
      addTearDown(store.resetForTests);
      await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: StudentProgressPage())),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('student-mastery-history-chart')),
        findsOneWidget,
      );
      expect(find.text('75%'), findsNWidgets(2));
      await tester.ensureVisible(find.text('Lihat 3 hasil belajar'));
      await tester.tap(find.text('Lihat 3 hasil belajar'));
      await tester.pumpAndSettle();
      expect(find.text('1 Nov 2026 · 00:00'), findsOneWidget);
      expect(find.text('0%'), findsNWidgets(2));
      await tester.ensureVisible(
        find.byKey(const ValueKey('progress-aspect-suku_kata')),
      );
      await tester.tap(find.byKey(const ValueKey('progress-aspect-suku_kata')));
      await tester.pumpAndSettle();
      expect(find.textContaining('Baru satu hasil'), findsOneWidget);
      final selectedChart = tester.widget<StudentProgressChart>(
        find.byType(StudentProgressChart),
      );
      expect(selectedChart.aspectLabel, 'Suku kata');
      expect(selectedChart.points.map((point) => point.score), [72]);
      expect(tester.takeException(), isNull);
    });
    testWidgets(
      'student progress empty state and four aspect selectors at ${width.toInt()}px',
      (tester) async {
        tester.view.physicalSize = Size(width, 900);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final store = StudentDemoStore.instance;
        store.resetForTests();
        store.loadAccount({
          'practice': [],
          'mastery': [],
          'diagnostics': [],
          'recommendations': [],
          'gaps': [],
        });
        AppSession.startStudent(user: 101, student: 1);
        addTearDown(store.resetForTests);
        await tester.pumpWidget(
          const MaterialApp(home: Scaffold(body: StudentProgressPage())),
        );
        await tester.pumpAndSettle();
        expect(find.text('Kemajuan membacaku'), findsOneWidget);
        for (final aspect in ['huruf', 'suku_kata', 'kata', 'kalimat']) {
          final control = find.byKey(ValueKey('progress-aspect-$aspect'));
          await tester.ensureVisible(control);
          await tester.tap(control);
          await tester.pumpAndSettle();
          final label = {
            'huruf': 'Huruf',
            'suku_kata': 'Suku kata',
            'kata': 'Kata',
            'kalimat': 'Kalimat',
          }[aspect];
          expect(find.text('Belum ada hasil $label'), findsOneWidget);
          expect(tester.takeException(), isNull);
        }
      },
    );
  }

  testWidgets(
    'chart remains readable at enlarged text scale on a narrow viewport',
    (tester) async {
      tester.view.physicalSize = const Size(360, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(
              size: Size(360, 900),
              textScaler: TextScaler.linear(2),
            ),
            child: Scaffold(
              body: Padding(
                padding: const EdgeInsets.all(20),
                child: SingleChildScrollView(
                  child: StudentProgressChart(
                    points: [
                      MasteryPoint(recordedAt: DateTime(2025, 12, 8), score: 0),
                      MasteryPoint(
                        recordedAt: DateTime(2026, 12, 8),
                        score: 100,
                      ),
                    ],
                    aspectLabel: 'Huruf',
                    color: Colors.teal,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      expect(find.text('8 Des 2025'), findsOneWidget);
      expect(find.text('8 Des 2026'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
