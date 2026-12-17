import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/app/signature_welcome.dart';
import 'package:mobile/app/app_router.dart';
import 'package:mobile/app/app_session.dart';
import 'package:mobile/app/learning_route_observer.dart';
import 'package:mobile/app/role_selection_page.dart';
import 'package:mobile/core/theme/theme_palette.dart';

void main() {
  setUp(() => SignatureWelcome.hasPlayed = false);
  tearDown(AppSession.end);
  Widget host({bool quiet = false}) => MaterialApp(
    home: MediaQuery(
      data: MediaQueryData(disableAnimations: quiet),
      child: SignatureWelcome(
        destination: (_, anchor, active) =>
            const Scaffold(body: Text('Tujuan existing')),
      ),
    ),
  );

  testWidgets(
    'dark role screen uses the dark wordmark and transparent artwork',
    (t) async {
      await t.pumpWidget(
        MaterialApp(
          theme: ThemeData(extensions: const [ThemePalette(dark: true)]),
          home: const RoleSelectionPage(),
        ),
      );
      final images = t.widgetList<Image>(find.byType(Image));
      expect(
        images.any(
          (image) =>
              image.image is ExactAssetImage &&
              (image.image as ExactAssetImage).assetName.endsWith(
                'brand-student-dark.png',
              ),
        ),
        isTrue,
      );
      expect(
        images.any(
          (image) =>
              image.image is ExactAssetImage &&
              (image.image as ExactAssetImage).assetName.endsWith(
                'welcome-books.png',
              ),
        ),
        isFalse,
      );
      expect(t.takeException(), isNull);
    },
  );

  testWidgets('first entry completes once and repeat entry bypasses', (
    t,
  ) async {
    await t.pumpWidget(host());
    expect(find.byKey(const ValueKey('signature-welcome')), findsOneWidget);
    expect(find.text('Lewati'), findsNothing);
    await t.pump(const Duration(milliseconds: 4801));
    await t.pump();
    expect(find.text('Tujuan existing'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    await t.pumpWidget(host());
    expect(find.byKey(const ValueKey('signature-welcome')), findsNothing);
    expect(t.takeException(), isNull);
  });

  testWidgets('native welcome cannot be skipped by tap or keyboard', (t) async {
    await t.pumpWidget(host());
    expect(find.byType(OutlinedButton), findsNothing);
    await t.tap(find.byKey(const ValueKey('signature-welcome')));
    for (final key in [
      LogicalKeyboardKey.space,
      LogicalKeyboardKey.enter,
      LogicalKeyboardKey.escape,
    ]) {
      await t.sendKeyEvent(key);
      await t.pump();
      expect(find.byKey(const ValueKey('signature-welcome')), findsOneWidget);
    }
    await t.pump(const Duration(milliseconds: 4801));
    await t.pump();
    expect(find.byKey(const ValueKey('signature-welcome')), findsNothing);
    expect(find.text('Tujuan existing'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('reduced motion completes within 650ms', (t) async {
    await t.pumpWidget(host(quiet: true));
    await t.pump();
    await t.pump(const Duration(milliseconds: 650));
    await t.pump(const Duration(milliseconds: 16));
    expect(find.byKey(const ValueKey('signature-welcome')), findsNothing);
    expect(find.text('Tujuan existing'), findsOneWidget);
  });

  testWidgets(
    'shared destination keeps state and waits for explicit role selection',
    (t) async {
      await t.pumpWidget(
        MaterialApp(
          routes: {
            '/siswa/login': (_) => const Scaffold(body: Text('Login existing')),
          },
          home: SignatureWelcome(
            destination: (_, anchor, active) => RoleSelectionPage(
              brandAnchor: anchor,
              introductionActive: active,
            ),
          ),
        ),
      );
      await t.pump(const Duration(milliseconds: 100));
      final state = t.state(find.byType(RoleSelectionPage));
      final dynamic painter = t
          .widget<CustomPaint>(find.byKey(const ValueKey('signature-welcome')))
          .painter;
      expect(painter.target, isNotNull);
      expect((painter.target as Rect).width, closeTo(173, 2));
      await t.pump(const Duration(milliseconds: 4701));
      await t.pump();
      expect(t.state(find.byType(RoleSelectionPage)), same(state));
      expect(find.text('Login existing'), findsNothing);
      await t.pump(const Duration(seconds: 4));
      expect(find.text('Login existing'), findsNothing);
      await t.pump(const Duration(seconds: 6));
      await t.pumpAndSettle();
      expect(find.text('Login existing'), findsNothing);
      expect(t.takeException(), isNull);
    },
  );

  testWidgets('background lifecycle dismisses without resuming choreography', (
    t,
  ) async {
    await t.pumpWidget(host());
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await t.pump();
    expect(find.text('Tujuan existing'), findsOneWidget);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await t.pump();
    expect(find.byKey(const ValueKey('signature-welcome')), findsNothing);
  });

  testWidgets('active identity bypasses overlay without claiming first entry', (
    t,
  ) async {
    AppSession.startTeacher(user: 1, teacher: 1);
    final route = AppRouter.onGenerateRoute(
      const RouteSettings(name: '/welcome'),
    ) as MaterialPageRoute<void>;
    await t.pumpWidget(MaterialApp(home: Builder(builder: route.builder)));
    expect(find.byType(SignatureWelcome), findsNothing);
    expect(SignatureWelcome.hasPlayed, isFalse);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('login deep link is not wrapped', (t) async {
    final route = AppRouter.onGenerateRoute(
      const RouteSettings(name: '/siswa/login'),
    ) as MaterialPageRoute<void>;
    await t.pumpWidget(MaterialApp(home: Builder(builder: route.builder)));
    expect(find.byType(SignatureWelcome), findsNothing);
    expect(SignatureWelcome.hasPlayed, isFalse);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets(
    'pushing another route dismisses and does not restart on return',
    (t) async {
      final navigator = GlobalKey<NavigatorState>();
      await t.pumpWidget(
        MaterialApp(
          navigatorKey: navigator,
          navigatorObservers: [learningRouteObserver],
          home: SignatureWelcome(
            destination: (_, anchor, active) =>
                const Scaffold(body: Text('Tujuan existing')),
          ),
        ),
      );
      navigator.currentState!.push(
        MaterialPageRoute<void>(
          builder: (_) => const Scaffold(body: Text('Lainnya')),
        ),
      );
      await t.pumpAndSettle();
      navigator.currentState!.pop();
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('signature-welcome')), findsNothing);
      expect(find.text('Tujuan existing'), findsOneWidget);
      expect(t.takeException(), isNull);
    },
  );

  for (final size in [
    const Size(320, 568),
    const Size(390, 844),
    const Size(844, 390),
  ]) {
    testWidgets('bounded portrait/landscape canvas $size', (t) async {
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = size;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      await t.pumpWidget(host());
      for (var i = 0; i < 8; i++) {
        await t.pump(const Duration(milliseconds: 500));
        expect(t.takeException(), isNull);
      }
      await t.pumpWidget(const SizedBox());
    });
  }
}
