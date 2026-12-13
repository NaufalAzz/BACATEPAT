import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/components/living_world.dart';
import 'package:mobile/core/components/reference_design.dart';
import 'package:mobile/core/theme/app_theme.dart';
import 'package:mobile/core/theme/theme_preferences.dart';

void main() {
  testWidgets('day and night change smoothly at 300ms intervals and reverse', (
    tester,
  ) async {
    final preference = ThemePreferences.instance;
    if (preference.dark) preference.toggle();
    await tester.binding.setSurfaceSize(const Size(390, 844));
    livingWorldRoute.value = '/siswa/beranda';
    await tester.pumpWidget(
      ListenableBuilder(
        listenable: preference,
        builder: (context, _) => MaterialApp(
          theme: AppTheme.forMode(false),
          darkTheme: AppTheme.forMode(true),
          themeMode: preference.dark ? ThemeMode.dark : ThemeMode.light,
          themeAnimationDuration: const Duration(milliseconds: 1100),
          builder: (context, child) => LivingWorld(child: child!),
          home: Scaffold(backgroundColor: Colors.transparent),
        ),
      ),
    );
    await tester.pump();
    final boundary = tester.renderObject<RenderRepaintBoundary>(
      find
          .descendant(
            of: find.byType(LivingWorld),
            matching: find.byType(RepaintBoundary),
          )
          .first,
    );
    Future<int> skyRed() async => (await tester.runAsync(() async {
      final image = await boundary.toImage();
      final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
      final red = data!.getUint8((8 * image.width + 8) * 4);
      image.dispose();
      return red;
    }))!;
    final daylight = await skyRed();
    preference.toggle();
    await tester.pump();
    final towardNight = <int>[await skyRed()];
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 300));
      towardNight.add(await skyRed());
    }
    expect(towardNight.first, daylight);
    for (var i = 1; i < towardNight.length; i++) {
      expect(towardNight[i], lessThan(towardNight[i - 1]));
    }
    preference.toggle();
    await tester.pump();
    final towardDay = <int>[await skyRed()];
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 300));
      towardDay.add(await skyRed());
    }
    expect(towardDay.first, towardNight.last);
    for (var i = 1; i < towardDay.length; i++) {
      expect(towardDay[i], greaterThan(towardDay[i - 1]));
    }
    preference.toggle();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    final beforeReverse = await skyRed();
    preference.toggle();
    await tester.pump();
    expect(await skyRed(), beforeReverse);
    await tester.pump(const Duration(milliseconds: 300));
    expect(await skyRed(), greaterThan(beforeReverse));
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1200));
    await tester.binding.setSurfaceSize(null);
  });

  testWidgets('reduced motion changes day and night immediately', (
    tester,
  ) async {
    final preference = ThemePreferences.instance;
    if (preference.dark) preference.toggle();
    ReadingPreferences.instance.setReducedMotion(true);
    livingWorldRoute.value = '/siswa/beranda';
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: LivingWorld(
            child: Scaffold(backgroundColor: Colors.transparent),
          ),
        ),
      ),
    );
    await tester.pump();
    final boundary = tester.renderObject<RenderRepaintBoundary>(
      find
          .descendant(
            of: find.byType(LivingWorld),
            matching: find.byType(RepaintBoundary),
          )
          .first,
    );
    Future<int> red() async => (await tester.runAsync(() async {
      final image = await boundary.toImage();
      final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
      final value = data!.getUint8((8 * image.width + 8) * 4);
      image.dispose();
      return value;
    }))!;
    final light = await red();
    preference.toggle();
    await tester.pump();
    final dark = await red();
    expect(dark, lessThan(light));
    await tester.pump(const Duration(milliseconds: 600));
    expect(await red(), dark);
    preference.toggle();
    await tester.pump();
    expect(await red(), light);
    ReadingPreferences.instance.setReducedMotion(false);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1200));
  });

  testWidgets('visible hill motion changes pixels in the first three seconds', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    livingWorldRoute.value = '/siswa/beranda';
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.forMode(false),
        home: LivingWorld(child: Scaffold(backgroundColor: Colors.transparent)),
      ),
    );
    await tester.pump();
    final boundary = tester.renderObject<RenderRepaintBoundary>(
      find
          .descendant(
            of: find.byType(LivingWorld),
            matching: find.byType(RepaintBoundary),
          )
          .first,
    );
    Future<Uint8List> pixels() async {
      return (await tester.runAsync(() async {
        final image = await boundary.toImage();
        final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
        image.dispose();
        return data!.buffer.asUint8List();
      }))!;
    }

    final frames = <Uint8List>[await pixels()];
    for (var second = 1; second <= 3; second++) {
      await tester.pump(const Duration(seconds: 1));
      frames.add(await pixels());
    }
    for (var frame = 1; frame < frames.length; frame++) {
      var changed = 0;
      for (var i = 0; i < frames[frame].length; i += 4) {
        if (frames[frame][i] != frames[frame - 1][i] ||
            frames[frame][i + 1] != frames[frame - 1][i + 1] ||
            frames[frame][i + 2] != frames[frame - 1][i + 2]) {
          changed++;
        }
      }
      expect(changed, greaterThan(200), reason: 'detik $frame harus bergerak');
    }
    await tester.binding.setSurfaceSize(null);
  });

  testWidgets('reduced motion keeps the painted background still', (
    tester,
  ) async {
    livingWorldRoute.value = '/siswa/beranda';
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: LivingWorld(
            child: Scaffold(backgroundColor: Colors.transparent),
          ),
        ),
      ),
    );
    await tester.pump();
    final boundary = tester.renderObject<RenderRepaintBoundary>(
      find
          .descendant(
            of: find.byType(LivingWorld),
            matching: find.byType(RepaintBoundary),
          )
          .first,
    );
    Future<Uint8List> pixels() async => (await tester.runAsync(() async {
      final image = await boundary.toImage();
      final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
      image.dispose();
      return data!.buffer.asUint8List();
    }))!;
    final before = await pixels();
    await tester.pump(const Duration(seconds: 3));
    expect(await pixels(), orderedEquals(before));
  });

  testWidgets('living background does not intercept controls', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: LivingWorld(
          child: Scaffold(
            backgroundColor: Colors.transparent,
            body: Center(
              child: TextButton(
                onPressed: () => taps++,
                child: const Text('Buka'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Buka'));
    expect(taps, 1);
    livingWorldRoute.value = '/siswa/kerjakan';
    await tester.pump();
    expect(find.text('Buka'), findsOneWidget);
    livingWorldRoute.value = '/welcome';
    await tester.pump();
  });

  testWidgets('background keeps controls reachable in both themes and sizes', (
    tester,
  ) async {
    for (final size in [
      const Size(320, 720),
      const Size(390, 844),
      const Size(1440, 900),
    ]) {
      await tester.binding.setSurfaceSize(size);
      for (final dark in [false, true]) {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.forMode(false),
            darkTheme: AppTheme.forMode(true),
            themeMode: dark ? ThemeMode.dark : ThemeMode.light,
            home: LivingWorld(
              child: Scaffold(
                backgroundColor: Colors.transparent,
                body: Align(
                  alignment: Alignment.topCenter,
                  child: TextButton(
                    onPressed: () {},
                    child: const Text('Lanjut'),
                  ),
                ),
              ),
            ),
          ),
        );
        expect(find.text('Lanjut'), findsOneWidget);
        expect(tester.takeException(), isNull);
      }
    }
    await tester.binding.setSurfaceSize(null);
  });
}
