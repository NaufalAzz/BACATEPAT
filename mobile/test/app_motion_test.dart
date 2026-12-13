import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:mobile/core/motion/app_motion.dart';
import 'package:mobile/core/components/reference_design.dart';
import 'package:mobile/app/app_router.dart';

void main() {
  test('Kurangi gerakan persists across reloads', () async {
    FlutterSecureStorage.setMockInitialValues({});
    final prefs = ReadingPreferences.instance;
    await prefs.load();
    expect(prefs.reducedMotion, false);
    prefs.setReducedMotion(true);
    await prefs.saved;
    prefs.reducedMotion = false;
    await prefs.load();
    expect(prefs.reducedMotion, true);
    prefs.setReducedMotion(false);
    await prefs.saved;
  });
  test('page transitions stop immediately with Kurangi gerakan', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final prefs = ReadingPreferences.instance;
    final route = MotionPageRoute<void>(builder: (_) => const SizedBox());
    prefs.setReducedMotion(false);
    expect(route.transitionDuration, AppMotion.standard);
    prefs.setReducedMotion(true);
    expect(route.transitionDuration, Duration.zero);
    expect(route.reverseTransitionDuration, Duration.zero);
    prefs.setReducedMotion(false);
    await prefs.saved;
  });
  for (final reduced in [false, true]) {
    testWidgets('press feedback respects reduced motion: $reduced', (
      tester,
    ) async {
      var taps = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(disableAnimations: reduced),
            child: Scaffold(
              body: MotionPress(
                child: FilledButton(
                  onPressed: () => taps++,
                  child: const Text('Lanjut'),
                ),
              ),
            ),
          ),
        ),
      );
      final center = tester.getCenter(find.text('Lanjut'));
      final gesture = await tester.startGesture(center);
      await tester.pump(AppMotion.quick);
      final scale = tester.widget<AnimatedScale>(find.byType(AnimatedScale));
      expect(scale.scale, reduced ? 1 : .975);
      await gesture.up();
      await tester.pumpAndSettle();
      expect(taps, 1);
      expect(tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale, 1);
    });
  }

  testWidgets('rapid taps do not leave a pressed transform', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MotionPress(
            child: FilledButton(
              onPressed: () => taps++,
              child: const Text('Coba'),
            ),
          ),
        ),
      ),
    );
    for (var i = 0; i < 3; i++) {
      await tester.tap(find.text('Coba'));
    }
    await tester.pumpAndSettle();
    expect(taps, 3);
    expect(tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale, 1);
  });

  testWidgets('loading indicator is static when motion is reduced', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: Builder(
            builder: (context) => Scaffold(body: AppMotion.loading(context)),
          ),
        ),
      ),
    );
    expect(find.byIcon(Icons.hourglass_empty_rounded), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });
}
