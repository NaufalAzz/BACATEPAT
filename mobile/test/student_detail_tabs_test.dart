import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/app/app_session.dart';
import 'package:mobile/features/teacher/students/students_pages.dart';
import 'package:mobile/features/teacher/teacher_demo_store.dart';

void main() {
  setUp(() {
    AppSession.startTeacher(user: 1, teacher: 1);
  });

  for (final width in const [360.0, 390.0, 430.0]) {
    testWidgets('student detail tabs render at ${width.toInt()}px', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = Size(width, 932);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final student = TeacherDemoStore.instance.students.first;
      expect(AppSession.teacherId, 1);
      expect(
        TeacherDemoStore.instance.canTeacherAccessStudent(1, student.id),
        isTrue,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: StudentDetailPage(studentId: student.id)),
        ),
      );
      await tester.pumpAndSettle();
      final scrollable = find.byType(Scrollable).first;
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('student-detail-tab-0')),
        220,
        scrollable: scrollable,
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('student-detail-tab-0')), findsOneWidget);
      expect(find.text('Langkah belajar ${student.name.split(' ').first}'), findsOneWidget);
      expect(tester.takeException(), isNull);

      for (var index = 1; index < 4; index++) {
        await tester.ensureVisible(
          find.byKey(ValueKey('student-detail-tab-$index')),
        );
        await tester.tap(find.byKey(ValueKey('student-detail-tab-$index')));
        await tester.pumpAndSettle();
        if (index == 2) {
          expect(find.text('LINIMASA BELAJAR'), findsOneWidget);
        } else if (index == 1) {
          expect(find.text('Target belajar berikutnya'), findsOneWidget);
        } else if (index == 3) {
          expect(find.text('PRIORITAS DUKUNGAN'), findsOneWidget);
        }
        expect(tester.takeException(), isNull, reason: 'tab $index');
      }
    });
  }

}
