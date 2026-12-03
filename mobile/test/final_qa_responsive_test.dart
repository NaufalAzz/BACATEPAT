import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/app/app.dart';
import 'package:mobile/app/app_router.dart';
import 'package:mobile/app/app_session.dart';
import 'package:mobile/app/navigation_plan.dart';
import 'package:mobile/features/student/student_demo_store.dart';

void main() {
  final results = <Map<String, Object?>>[];
  tearDownAll(() {
    File('review/final-qa/responsive-results.json')
      ..parent.createSync(recursive: true)
      ..writeAsStringSync(const JsonEncoder.withIndent('  ').convert(results));
  });

  for (final (width, height, scale) in [
    (320.0, 844.0, 1.0),
    (360.0, 844.0, 1.0),
    (390.0, 844.0, 1.0),
    (414.0, 844.0, 1.0),
    (430.0, 844.0, 1.0),
    (768.0, 1024.0, 1.0),
    (844.0, 390.0, 1.0),
    (390.0, 844.0, 2.0),
  ]) {
    testWidgets('31 routes ${width}x$height text scale $scale', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = Size(width, height);
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final failures = <String>[];
      final errorDetails = <String>[];
      final previousHandler = FlutterError.onError;
      FlutterError.onError = (details) {
        errorDetails.add(details.toString());
        previousHandler?.call(details);
      };
      addTearDown(() => FlutterError.onError = previousHandler);
      final screens = [...NavigationPlan.teacher, ...NavigationPlan.student];
      for (final screen in screens) {
        errorDetails.clear();
        AppSession.end();
        StudentDemoStore.instance.resetForTests();
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpWidget(const BacaTepatApp());
        await tester.pump();
        if (screen.role == AppRole.teacher) {
          AppSession.startTeacher(user: 1, teacher: 1);
        } else {
          AppSession.startStudent(user: 101, student: 1);
        }
        AppRouter.navigatorKey.currentState!.pushNamedAndRemoveUntil(
          screen.path,
          (_) => false,
          arguments: ['G12', 'G14', 'S5', 'S6'].contains(screen.id) ? 1 : null,
        );
        await tester.pumpAndSettle();
        final exception = tester.takeException();
        results.add({
          'route': screen.path,
          'id': screen.id,
          'width': width,
          'height': height,
          'textScale': scale,
          'pass': exception == null,
          'error': exception?.toString(),
          'details': errorDetails.toList(),
        });
        if (exception != null) failures.add('${screen.id}: $exception');
      }
      AppSession.end();
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(const BacaTepatApp());
      await tester.pump(const Duration(seconds: 6));
      await tester.pumpAndSettle();
      final exception = tester.takeException();
      results.add({
        'route': '/welcome',
        'width': width,
        'height': height,
        'textScale': scale,
        'pass': exception == null,
        'error': exception?.toString(),
      });
      if (exception != null) failures.add('welcome: $exception');
      expect(failures, isEmpty);
    });
  }

  testWidgets('anonymous and opposite-role deep links are blocked', (
    tester,
  ) async {
    AppSession.end();
    await tester.pumpWidget(const BacaTepatApp());
    await tester.pump();
    AppRouter.navigatorKey.currentState!.pushNamedAndRemoveUntil(
      '/guru/siswa',
      (_) => false,
    );
    await tester.pumpAndSettle();
    expect(find.text('Yang perlu perhatian hari ini.'), findsNothing);
    AppSession.startStudent(user: 101, student: 1);
    AppRouter.navigatorKey.currentState!.pushNamed('/guru');
    await tester.pumpAndSettle();
    expect(find.text('Akses tidak tersedia'), findsOneWidget);
    AppSession.startTeacher(user: 1, teacher: 1);
    AppRouter.navigatorKey.currentState!.pushNamed('/siswa');
    await tester.pumpAndSettle();
    expect(find.text('Akses tidak tersedia'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
