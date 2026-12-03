import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/app/app_session.dart';
import 'package:mobile/core/theme/app_theme.dart';
import 'package:mobile/features/teacher/reports/reports_page.dart';
import 'package:mobile/features/teacher/teacher_demo_store.dart';

void main() {
  testWidgets('reports select an accessible student when id 1 is absent', (
    tester,
  ) async {
    final store = TeacherDemoStore.instance;
    final original = store.students.toList();
    AppSession.startTeacher(user: 1, teacher: 1);
    store.students.removeWhere((student) => student.id == 1);
    addTearDown(() {
      store.students
        ..clear()
        ..addAll(original);
      AppSession.end();
    });
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: const Scaffold(body: ReportsPage()),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Siti Aisyah'), findsWidgets);
  });

  testWidgets('reports tolerate a teacher with no accessible students', (
    tester,
  ) async {
    AppSession.startTeacher(user: 999999, teacher: 999999);
    addTearDown(AppSession.end);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: const Scaffold(body: ReportsPage()),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
