import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/app/app.dart';
import 'package:mobile/app/app_router.dart';
import 'package:mobile/app/app_session.dart';
import 'package:mobile/app/navigation_plan.dart';
import 'package:mobile/app/signature_welcome.dart';
import 'package:mobile/core/components/theme_toggle.dart';
import 'package:mobile/core/components/baca_button.dart';
import 'package:mobile/core/components/reference_design.dart';
import 'package:mobile/core/theme/app_theme.dart';
import 'package:mobile/core/theme/app_tokens.dart';
import 'package:mobile/core/theme/theme_palette.dart';
import 'package:mobile/core/theme/theme_preferences.dart';
import 'package:mobile/features/teacher/teacher_demo_store.dart';

void main() {
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    ThemePreferences.instance.dark = false;
    ThemePreferences.instance.teacher = false;
    SignatureWelcome.hasPlayed = true;
    AppSession.end();
  });

  test(
    'default, saved preference, and ordered rapid changes survive reload',
    () async {
      String? stored;
      final firstWrite = Completer<void>();
      var writes = 0;
      final prefs = ThemePreferences(
        read: () async => stored,
        write: (value) async {
          if (writes++ == 0) await firstWrite.future;
          stored = value;
        },
      );
      await prefs.load();
      expect(prefs.dark, isFalse);
      prefs.toggle();
      prefs.toggle();
      prefs.toggle();
      expect(prefs.dark, isTrue);
      firstWrite.complete();
      await prefs.saved;
      final restored = ThemePreferences(
        read: () async => stored,
        write: (_) async {},
      );
      await restored.load();
      expect(restored.dark, isTrue);
      restored.setTeacher(true);
      expect(restored.dark, isTrue);
      final unavailable = ThemePreferences(
        read: () async => throw StateError('storage unavailable'),
        write: (_) async => throw StateError('storage unavailable'),
      );
      await unavailable.load();
      unavailable.toggle();
      await unavailable.saved;
      expect(unavailable.dark, isTrue);
    },
  );

  test(
    'light colors are unchanged; dark ink and fill have readable contrast',
    () {
      const light = ThemePalette();
      expect(light.background, AppTokens.background);
      expect(light.surface, AppTokens.surface);
      expect(light.primary, AppTokens.primary);
      expect(const ThemePalette(teacher: true).success, AppTokens.success);
      for (final teacher in [false, true]) {
        final p = ThemePalette(dark: true, teacher: teacher);
        expect(p.background, Color(teacher ? 0xFF141C28 : 0xFF141C26));
        expect(p.surface, Color(teacher ? 0xFF202C3B : 0xFF202C37));
        expect(p.surfaceRaised, Color(teacher ? 0xFF2A3A4D : 0xFF283642));
        expect(p.primary, Color(teacher ? 0xFF8FAFCF : 0xFF75A895));
        double contrast(Color a, Color b) {
          final x = a.computeLuminance(), y = b.computeLuminance();
          return (x > y ? x + .05 : y + .05) / (x > y ? y + .05 : x + .05);
        }

        for (final background in [
          p.background,
          p.surface,
          p.surfaceRaised,
          p.surfaceField,
          p.fill(p.primary),
          p.mint,
          p.sky,
          p.sunshine,
        ]) {
          expect(contrast(p.text, background), greaterThanOrEqualTo(4.5));
        }
        expect(contrast(p.mutedText, p.surface), greaterThanOrEqualTo(4.5));
        expect(
          contrast(p.onPrimaryAction, p.primaryFill),
          greaterThanOrEqualTo(4.5),
        );
        expect(
          contrast(p.onPrimaryAction, p.primaryHover),
          greaterThanOrEqualTo(4.5),
        );
        expect(
          contrast(p.onPrimaryAction, p.primaryPressed),
          greaterThanOrEqualTo(4.5),
        );
        expect(
          contrast(p.interactiveAccent, p.interactiveHover),
          greaterThanOrEqualTo(4.5),
        );
        expect(contrast(p.controlOutline, p.surface), greaterThanOrEqualTo(3));
        expect(p.featuredSurface, Color(teacher ? 0xFF243F59 : 0xFF21463F));
        expect(
          contrast(p.featuredHeading, p.featuredSurface),
          greaterThanOrEqualTo(4.5),
        );
        expect(
          contrast(p.featuredCopy, p.featuredSurface),
          greaterThanOrEqualTo(4.5),
        );
        expect(
          contrast(p.featuredGold, p.featuredSurface),
          greaterThanOrEqualTo(4.5),
        );
        expect(
          contrast(p.featuredActionInk, p.featuredAction),
          greaterThanOrEqualTo(4.5),
        );
        expect(
          contrast(p.controlOutline, p.surfaceRaised),
          greaterThanOrEqualTo(3),
        );
        expect(
          contrast(p.mutedText, p.surfaceRaised),
          greaterThanOrEqualTo(4.5),
        );
        expect(light.surfaceField, light.surface);
        expect(light.surfaceRaised, light.surface);
        expect(light.controlOutline, light.outline);
        expect(p.strokeTone(0xFFCAE2D8), p.outline);
        expect(p.fill(p.primary), isNot(p.primaryFill));

        final scheme = AppTheme.forMode(true, teacher: teacher).colorScheme;
        expect(
          contrast(scheme.onPrimary, scheme.primary),
          greaterThanOrEqualTo(4.5),
        );
        expect(
          light.lerp(p, .5).surface,
          Color.lerp(light.surface, p.surface, .5),
        );
        expect(p.resolve(p.primary), p.primary);
        expect(p.fill(p.surface), p.surface);
        expect(p.fill(p.primary), isNot(p.primary));
      }
    },
  );

  testWidgets('compact brand captions keep their readable layout font size', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 844);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    for (final dark in [false, true]) {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.forMode(dark),
          home: const Scaffold(
            body: Align(
              alignment: Alignment.topLeft,
              child: SizedBox(
                width: 190,
                child: ReferenceBrand(section: 'Kemajuanku'),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final caption = find.text('Kemajuanku');
      expect(tester.widget<Text>(caption).style!.fontSize, 14);
      expect(
        tester.renderObject(caption).getTransformTo(null).getMaxScaleOnAxis(),
        1,
      );
      expect(tester.getRect(caption).right, lessThanOrEqualTo(190));
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('global toggle retains form state and inherited colors update', (
    tester,
  ) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    final prefs = ThemePreferences.instance;
    await tester.pumpWidget(
      ListenableBuilder(
        listenable: prefs,
        builder: (context, _) => MaterialApp(
          theme: AppTheme.forMode(false),
          darkTheme: AppTheme.forMode(true),
          themeMode: prefs.dark ? ThemeMode.dark : ThemeMode.light,
          home: Scaffold(
            appBar: AppBar(actions: const [ThemeToggle()]),
            body: TextField(controller: controller),
          ),
        ),
      ),
    );
    await tester.enterText(find.byType(TextField), 'Jawaban tetap tersimpan');
    await tester.tap(find.byType(ThemeToggle));
    await tester.pumpAndSettle();
    expect(controller.text, 'Jawaban tetap tersimpan');
    expect(
      Theme.of(tester.element(find.byType(TextField))).brightness,
      Brightness.dark,
    );
    expect(find.byTooltip('Gunakan mode terang'), findsOneWidget);
    await tester.tap(find.byType(ThemeToggle));
    await tester.pumpAndSettle();
    expect(controller.text, 'Jawaban tetap tersimpan');
    expect(
      Theme.of(tester.element(find.byType(TextField))).brightness,
      Brightness.light,
    );
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('shared primary actions keep readable dark ink and fill', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.forMode(true, teacher: true),
        home: Scaffold(
          body: Column(
            children: [
              BacaButton(label: 'Buat draf', onPressed: () {}),
              ReferenceAction(
                label: 'Lanjutkan',
                teacher: true,
                onPressed: () {},
              ),
            ],
          ),
        ),
      ),
    );
    for (final button in [
      tester
          .widget<ElevatedButton>(
            find.byWidgetPredicate((widget) => widget is ElevatedButton),
          )
          .style!,
      tester.widget<FilledButton>(find.byType(FilledButton)).style!,
    ]) {
      for (final states in [
        <WidgetState>{},
        {WidgetState.hovered},
        {WidgetState.pressed},
      ]) {
        final ink = button.foregroundColor!.resolve(states)!.computeLuminance();
        final fill = button.backgroundColor!
            .resolve(states)!
            .computeLuminance();
        expect(
          ((ink > fill ? ink : fill) + .05) / ((ink < fill ? ink : fill) + .05),
          greaterThanOrEqualTo(4.5),
        );
      }
    }
  });

  testWidgets('theme controls fit narrow headers and full-screen learning', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 844);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    ThemePreferences.instance.dark = true;
    final details = <String>[];
    final handler = FlutterError.onError;
    FlutterError.onError = (error) {
      details.add(error.toString());
      handler?.call(error);
    };
    addTearDown(() => FlutterError.onError = handler);
    for (final route in [
      '/guru/siswa/detail',
      '/siswa/latihan',
      '/siswa/diagnostik',
      '/siswa/rekaman',
      '/siswa/latihan/kerjakan',
      '/siswa/latihan/kenali-huruf',
    ]) {
      await tester.pumpWidget(const SizedBox.shrink());
      AppSession.end();
      if (route.startsWith('/guru')) {
        AppSession.startTeacher(user: 1, teacher: 1);
      } else {
        AppSession.startStudent(user: 101, student: 1);
      }
      await tester.pumpWidget(const BacaTepatApp());
      AppRouter.navigatorKey.currentState!.pushNamedAndRemoveUntil(
        route,
        (_) => false,
        arguments: 1,
      );
      await tester.pumpAndSettle();
      expect(
        tester.takeException(),
        isNull,
        reason: '$route ${details.join('\n')}',
      );
      expect(find.byType(ThemeToggle), findsOneWidget, reason: route);
      expect(
        tester.getRect(find.byType(ThemeToggle)).right,
        lessThanOrEqualTo(320),
        reason: route,
      );
    }
    await tester.pumpWidget(const SizedBox.shrink());
  });

  for (final dark in [false, true]) {
    testWidgets('evaluated reading fits its scroll container: dark=$dark', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final recording = DemoRecording(
        id: 990001,
        studentId: 1,
        targetText: 'Buku bacaan',
        aspect: 'kata',
        durationSeconds: 5,
        parentConsent: true,
        aiConsent: false,
        status: 'dievaluasi',
        accuracyScore: 80,
        fluencyScore: 90,
        comment: 'Bacaan jelas',
        advice: 'Terus berlatih',
      );
      TeacherDemoStore.instance.recordings.add(recording);
      addTearDown(() => TeacherDemoStore.instance.recordings.remove(recording));
      AppSession.startStudent(user: 101, student: 1);
      ThemePreferences.instance.dark = dark;
      await tester.pumpWidget(const BacaTepatApp());
      AppRouter.navigatorKey.currentState!.pushNamed('/siswa/evaluasi');
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Catatan dari Guruku'), findsOneWidget);
      expect(find.text('Buku bacaan'), findsWidgets);
      await tester.ensureVisible(find.text('Nilai resmi'));
      await tester.pumpAndSettle();
      expect(find.text('85'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets(
      'all role routes expose one theme control at 390px: dark=$dark',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(390, 844);
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        ThemePreferences.instance.dark = dark;
        for (final screen in [
          ...NavigationPlan.teacher,
          ...NavigationPlan.student,
        ]) {
          await tester.pumpWidget(const SizedBox.shrink());
          AppSession.end();
          if (screen.role == AppRole.teacher) {
            AppSession.startTeacher(user: 1, teacher: 1);
          } else {
            AppSession.startStudent(user: 101, student: 1);
          }
          await tester.pumpWidget(const BacaTepatApp());
          AppRouter.navigatorKey.currentState!.pushNamedAndRemoveUntil(
            screen.path,
            (_) => false,
            arguments: ['G12', 'G14', 'S5', 'S6'].contains(screen.id)
                ? 1
                : null,
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull, reason: screen.path);
          expect(find.byType(ThemeToggle), findsOneWidget, reason: screen.path);
          final context = tester.element(find.byType(ThemeToggle));
          expect(
            Theme.of(context).brightness,
            dark ? Brightness.dark : Brightness.light,
            reason: screen.path,
          );
          final rect = tester.getRect(find.byType(ThemeToggle));
          expect(rect.left, greaterThanOrEqualTo(0), reason: screen.path);
          expect(rect.right, lessThanOrEqualTo(390), reason: screen.path);
        }
        await tester.pumpWidget(const SizedBox.shrink());
      },
    );
  }
}
