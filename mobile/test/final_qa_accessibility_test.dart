import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/app/app.dart';
import 'package:mobile/app/app_router.dart';
import 'package:mobile/app/app_session.dart';

void main() {
  testWidgets('record semantics label and target-size audit', (tester) async {
    final handle = tester.ensureSemantics();
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final results = <Map<String, Object?>>[];
    for (final (path, teacher) in [
      ('/siswa/login', false),
      ('/guru', true),
      ('/siswa/latihan/kenali-huruf', false),
      ('/siswa/profil', false),
    ]) {
      AppSession.end();
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(const BacaTepatApp());
      await tester.pump();
      if (teacher) {
        AppSession.startTeacher(user: 1, teacher: 1);
      } else {
        AppSession.startStudent(user: 101, student: 1);
      }
      AppRouter.navigatorKey.currentState!.pushNamedAndRemoveUntil(
        path,
        (_) => false,
      );
      await tester.pumpAndSettle();
      for (final (name, guideline) in [
        ('android-48dp', androidTapTargetGuideline),
        ('ios-44pt', iOSTapTargetGuideline),
        ('labels', labeledTapTargetGuideline),
      ]) {
        final evaluation = await guideline.evaluate(tester);
        results.add({
          'route': path,
          'guideline': name,
          'pass': evaluation.passed,
          'reason': evaluation.reason,
        });
      }
      expect(tester.takeException(), isNull);
    }
    File('review/final-qa/accessibility-results.json')
        .writeAsStringSync(const JsonEncoder.withIndent('  ').convert(results));
    // Guideline failures are reported as failures in the audit, not hidden by
    // the successful collection of evidence in this test.
    expect(results, hasLength(12));
    handle.dispose();
  });
}
