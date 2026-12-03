import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:mobile/main.dart' as app;
import 'package:mobile/app/app_router.dart';
import 'package:mobile/core/api/learning_session.dart';
import 'package:mobile/features/student/alphabet/alphabet_audio_controller.dart';
import 'package:mobile/features/student/alphabet/alphabet_data.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'Android actual API, permissions, silent microphone rejection and Sofia playback',
    (tester) async {
      final checks = <String>[];
      Future<void> until(bool Function() condition, {int seconds = 25}) async {
        final deadline = DateTime.now().add(Duration(seconds: seconds));
        while (DateTime.now().isBefore(deadline)) {
          await tester.pump(const Duration(milliseconds: 100));
          if (condition()) return;
          await Future<void>.delayed(const Duration(milliseconds: 100));
        }
        fail('Native state timeout. Completed checks: $checks');
      }

      Future<void> tap(String key) async {
        final control = find.byKey(ValueKey(key));
        await tester.ensureVisible(control);
        await tester.tap(control);
        await tester.pump();
      }

      try {
        await LearningSession.api.forget();
        LearningSession.clear();
        await app.main();
        await tester.pumpAndSettle();
        AppRouter.navigatorKey.currentState!.pushNamedAndRemoveUntil(
          '/siswa/login',
          (_) => false,
        );
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const ValueKey('login-username')),
          const String.fromEnvironment('QA_USERNAME'),
        );
        await tester.enterText(
          find.byKey(const ValueKey('login-password')),
          'QA-only-2026!',
        );
        await tap('login-submit');
        await until(
          () => find.byKey(const ValueKey('login-submit')).evaluate().isEmpty,
        );
        checks.add('Native Flutter login loads actual QA account');
        AppRouter.navigatorKey.currentState!.pushNamedAndRemoveUntil(
          '/siswa/rekaman',
          (_) => false,
        );
        await until(
          () =>
              find.text('Siap merekam?').evaluate().isNotEmpty &&
              find.text('Mohon tunggu...').evaluate().isEmpty,
        );
        await Future<void>.delayed(const Duration(seconds: 1));
        await tester.pump();
        await tap('record-start');
        await until(
          () => find
              .textContaining('Izin mikrofon ditolak')
              .evaluate()
              .isNotEmpty,
        );
        checks.add('Android system permission denial handled');
        await tap('record-start');
        await until(
          () => find.textContaining('Sedang merekam').evaluate().isNotEmpty,
        );
        checks.add('Android system permission grant starts actual recorder');
        await Future<void>.delayed(const Duration(seconds: 2));
        await tester.pump();
        await tap('record-start');
        await until(
          () =>
              find
                  .textContaining('Rekaman tidak menangkap suara')
                  .evaluate()
                  .isNotEmpty ||
              find.text('Rekaman siap').evaluate().isNotEmpty,
        );
        // Host microphone is disabled for this emulator; its virtual input must never create a reading score.
        expect(
          find.textContaining('Rekaman tidak menangkap suara'),
          findsOneWidget,
        );
        checks.add(
          'Silent emulator microphone rejected without fabricated score',
        );
        final player = AlphabetAudioController();
        try {
          await player.play(alphabetLetters.first);
          await until(
            () =>
                player.state == AlphabetAudioState.playing ||
                player.state == AlphabetAudioState.error,
          );
          expect(player.state, AlphabetAudioState.playing);
          await until(
            () =>
                player.state == AlphabetAudioState.idle ||
                player.state == AlphabetAudioState.error,
          );
          expect(player.state, AlphabetAudioState.idle);
          checks.add('Native MediaPlayer plays Sofia A until completion');
          await player.play(alphabetLetters.first, example: true);
          await until(
            () =>
                player.state == AlphabetAudioState.playing ||
                player.state == AlphabetAudioState.error,
          );
          expect(player.state, AlphabetAudioState.playing);
          await player.stop();
          expect(player.state, AlphabetAudioState.idle);
          checks.add('Native Sofia word replay and stop cleanup');
        } finally {
          player.dispose();
        }
        expect(tester.takeException(), isNull);
      } finally {
        // ignore: avoid_print
        print('NATIVE_QA_RESULT: ${jsonEncode(checks)}');
      }
    },
    timeout: const Timeout(Duration(minutes: 5)),
  );
}
