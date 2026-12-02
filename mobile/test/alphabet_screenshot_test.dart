import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/app/navigation_plan.dart';
import 'package:mobile/core/theme/app_theme.dart';
import 'package:mobile/features/student/student_shell.dart';

void main() {
  if (!const bool.fromEnvironment('CAPTURE_ALPHABET')) return;

  for (final width in [390.0, 1280.0]) {
    testWidgets('capture Kenali Huruf at $width', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = Size(width, 1000);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.runAsync(() async {
        await (FontLoader('Andika')
              ..addFont(rootBundle.load('assets/fonts/Andika-Regular.ttf'))
              ..addFont(rootBundle.load('assets/fonts/Andika-Bold.ttf')))
            .load();
        await (FontLoader(
              'NunitoSans',
            )..addFont(rootBundle.load('assets/fonts/NunitoSans-Variable.ttf')))
            .load();
        await (FontLoader(
          'MaterialIcons',
        )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
      });
      final boundaryKey = GlobalKey();
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light.copyWith(
            appBarTheme: AppTheme.light.appBarTheme.copyWith(
              titleTextStyle: const TextStyle(
                fontFamily: 'NunitoSans',
                color: Colors.black,
                fontSize: 18,
              ),
            ),
          ),
          home: RepaintBoundary(
            key: boundaryKey,
            child: StudentShell(
              screen: NavigationPlan.student.firstWhere((s) => s.id == 'S11'),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final boundary =
          boundaryKey.currentContext!.findRenderObject()!
              as RenderRepaintBoundary;
      await tester.runAsync(() async {
        final image = await boundary.toImage();
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        final file = File(
          'review/screenshots/kenali-huruf-${width.toInt()}.png',
        );
        await file.parent.create(recursive: true);
        await file.writeAsBytes(bytes!.buffer.asUint8List());
        image.dispose();
      });
      await tester.ensureVisible(find.text('Temukan hurufmu'));
      await tester.pumpAndSettle();
      await tester.runAsync(() async {
        final image = await boundary.toImage();
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        await File(
          'review/screenshots/kenali-huruf-alphabet-${width.toInt()}.png',
        ).writeAsBytes(bytes!.buffer.asUint8List());
        image.dispose();
      });
    });
  }
}
