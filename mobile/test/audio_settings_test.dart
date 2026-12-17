import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:mobile/features/student/alphabet/audio/local_player_native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/audio/audio_preferences.dart';
import 'package:mobile/core/components/audio_settings_button.dart';
import 'package:mobile/core/theme/app_theme.dart';
import 'package:mobile/app/learning_route_observer.dart';

void main() {
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));
  test(
    'preferences persist, validate and preserve volume when muted',
    () async {
      String? stored;
      final prefs = AudioPreferences(
        read: () async => stored,
        write: (v) async {
          stored = v;
        },
      );
      await prefs.load();
      prefs.update(volume: .4, speed: .75);
      prefs.update(autoReadQuestions: false);
      prefs.toggleMute();
      expect(prefs.effectiveVolume, 0);
      await prefs.saved;
      final restored = AudioPreferences(
        read: () async => stored,
        write: (_) async {},
      );
      await restored.load();
      expect(restored.speed, .75);
      expect(restored.autoReadQuestions, false);
      restored.toggleMute();
      expect(restored.effectiveVolume, .4);
      restored.update(speed: 9, volume: double.nan);
      expect(restored.speed, .75);
      expect(restored.volume, .4);
      restored.reset();
      expect(restored.autoReadQuestions, true);
      expect(restored.speed, 1);
      expect(restored.effectiveVolume, 1);
    },
  );
  test('delayed storage never overwrites a user choice', () async {
    final read = Completer<String?>();
    final prefs = AudioPreferences(
      read: () => read.future,
      write: (_) async {},
    );
    final loading = prefs.load();
    prefs.update(speed: 1.5);
    read.complete('{"speed":0.5}');
    await loading;
    expect(prefs.speed, 1.5);
    await prefs.saved;
  });
  testWidgets(
    'native alphabet keeps single playback and receives live preferences',
    (tester) async {
      final calls = <MethodCall>[];
      const channel = MethodChannel('bacatepat/alphabet_audio');
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (
        call,
      ) async {
        calls.add(call);
        return null;
      });
      final prefs = AudioPreferences.instance;
      prefs.update(volume: .4, speed: 1.25);
      final player = createLocalAlphabetPlayer();
      await player.play('assets/audio/alphabet/letters/a.mp3');
      expect(calls.where((c) => c.method == 'play').length, 1);
      final args = calls.last.arguments as Map;
      expect(args['volume'], .4);
      expect(args['speed'], 1.25);
      prefs.toggleMute();
      await tester.pump();
      expect(calls.last.method, 'settings');
      expect((calls.last.arguments as Map)['volume'], 0);
      await player.stop();
      player.dispose();
      calls.clear();
      prefs.reset();
      await tester.pump();
      expect(calls, isEmpty);
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        channel,
        null,
      );
    },
  );
  testWidgets(
    'opening settings keeps learning route active; navigation still stops it',
    (tester) async {
      final watcher = _RouteWatcher();
      final prefs = AudioPreferences(
        read: () async => null,
        write: (_) async {},
      );
      await tester.pumpWidget(
        MaterialApp(
          navigatorObservers: [learningRouteObserver],
          home: Scaffold(
            body: Builder(
              builder: (context) {
                learningRouteObserver.subscribe(
                  watcher,
                  ModalRoute.of(context)!,
                );
                return AudioSettingsButton(preferences: prefs);
              },
            ),
          ),
        ),
      );
      await tester.tap(find.byType(AudioSettingsButton));
      await tester.pumpAndSettle();
      expect(watcher.covered, 0);
      await tester.tap(find.byTooltip('Tutup pengaturan suara'));
      await tester.pumpAndSettle();
      final context = tester.element(find.byType(AudioSettingsButton));
      Navigator.of(context)
          .push(MaterialPageRoute<void>(builder: (_) => const Scaffold()));
      await tester.pumpAndSettle();
      expect(watcher.covered, 1);
      learningRouteObserver.unsubscribe(watcher);
    },
  );
  for (final width in [320.0, 390.0, 1024.0]) {
    testWidgets('settings are usable at width $width', (tester) async {
      tester.view.physicalSize = Size(width, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final prefs = AudioPreferences(
        read: () async => null,
        write: (_) async {},
      );
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          navigatorObservers: [learningRouteObserver],
          home: Scaffold(
            appBar: AppBar(actions: [AudioSettingsButton(preferences: prefs)]),
          ),
        ),
      );
      expect(
        find.descendant(
          of: find.byType(AudioSettingsButton),
          matching: find.text('Audio'),
        ),
        findsOneWidget,
      );
      final buttonRect = tester.getRect(find.byType(AudioSettingsButton));
      expect(buttonRect.left, greaterThanOrEqualTo(0));
      expect(buttonRect.right, lessThanOrEqualTo(width));
      await tester.tap(find.byType(AudioSettingsButton));
      await tester.pumpAndSettle();
      expect(find.text('Atur suara'), findsOneWidget);
      expect(find.byType(Slider), findsOneWidget);
      await tester.tap(find.text('1.25\u00d7'));
      await tester.pumpAndSettle();
      expect(prefs.speed, 1.25);
      await tester.tap(find.byTooltip('Matikan suara'));
      await tester.pumpAndSettle();
      expect(prefs.effectiveVolume, 0);
      await tester.tap(find.text('Kembalikan ke default'));
      await tester.pumpAndSettle();
      expect(prefs.speed, 1);
      expect(prefs.effectiveVolume, 1);
      expect(
        find.byType(BottomSheet),
        width < 640 ? findsOneWidget : findsNothing,
      );
      expect(tester.takeException(), isNull);
      await tester.tap(find.byTooltip('Tutup pengaturan suara'));
      await tester.pumpAndSettle();
      expect(find.text('Atur suara'), findsNothing);
    });
  }
}

class _RouteWatcher with RouteAware {
  int covered = 0;
  @override
  void didPushNext() {
    covered++;
  }
}
