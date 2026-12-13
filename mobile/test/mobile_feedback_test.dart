import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/audio/audio_focus.dart';
import 'package:mobile/core/feedback/feedback_manager.dart';
import 'package:mobile/core/feedback/feedback_preferences.dart';
import 'package:mobile/core/feedback/feedback_settings.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'feedback preferences persist independently and reset to safe defaults',
    () async {
      String? stored;
      final prefs = FeedbackPreferences(
        read: () async => stored,
        write: (value) async {
          stored = value;
        },
      );
      await prefs.load();
      expect(prefs.volume, .4);
      prefs.update(enabled: false, volume: .15, exercise: false, haptic: false);
      await prefs.saved;
      final restored = FeedbackPreferences(
        read: () async => stored,
        write: (value) async {
          stored = value;
        },
      );
      await restored.load();
      expect(restored.enabled, false);
      expect(restored.volume, .15);
      expect(restored.exercise, false);
      expect(restored.haptic, false);
      restored.reset();
      expect(restored.enabled, true);
      expect(restored.volume, .4);
      expect(restored.haptic, true);
    },
  );

  test('recording, educational playback, global mute, and category toggles gate cues', () {
    final prefs = FeedbackPreferences(
      read: () async => null,
      write: (_) async {},
    );
    bool allowed(
      FeedbackCue cue, {
      bool recording = false,
      bool educationalAudio = false,
      bool globalMute = false,
    }) => feedbackAllowed(
      cue,
      prefs,
      foreground: true,
      recording: recording,
      educationalAudio: educationalAudio,
      globalMute: globalMute,
    );
    for (final cue in FeedbackCue.values) {
      expect(allowed(cue), true, reason: cue.name);
      expect(allowed(cue, recording: true), false, reason: cue.name);
      expect(allowed(cue, educationalAudio: true), false, reason: cue.name);
      expect(allowed(cue, globalMute: true), false, reason: cue.name);
    }
    prefs.update(exercise: false);
    expect(allowed(FeedbackCue.correct), false);
    expect(allowed(FeedbackCue.select), true);
    prefs.update(volume: 0);
    expect(allowed(FeedbackCue.select), false);
    final owner = Object();
    LearningAudioFocus.setActive(owner, true);
    expect(LearningAudioFocus.decorativeBlocked, true);
    LearningAudioFocus.unregister(owner);
    expect(LearningAudioFocus.decorativeBlocked, false);
  });

  test('all twelve bundled effects are real RIFF/WAVE assets', () async {
    for (final cue in FeedbackCue.values) {
      final bytes = await rootBundle.load('assets/audio/sfx/${cue.name}.wav');
      expect(bytes.lengthInBytes, greaterThan(44), reason: cue.name);
      final header = bytes.buffer.asUint8List(0, 12);
      expect(String.fromCharCodes(header.sublist(0, 4)), 'RIFF');
      expect(String.fromCharCodes(header.sublist(8, 12)), 'WAVE');
    }
  });

  for (final mode in [ThemeMode.light, ThemeMode.dark]) {
    testWidgets(
      'profile feedback controls remain usable at phone width in $mode',
      (tester) async {
        String? stored;
        final prefs = FeedbackPreferences(
          read: () async => stored,
          write: (value) async {
            stored = value;
          },
        );
        await tester.binding.setSurfaceSize(const Size(390, 844));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.light(),
            darkTheme: ThemeData.dark(),
            themeMode: mode,
            home: Scaffold(
              body: SingleChildScrollView(
                child: FeedbackSettings(preferences: prefs),
              ),
            ),
          ),
        );
        expect(find.text('Suara & Getaran'), findsOneWidget);
        expect(find.text('Getaran sentuhan'), findsOneWidget);
        expect(find.text('Contoh interaksi'), findsOneWidget);
        expect(find.text('Contoh latihan'), findsOneWidget);
        final before = prefs.haptic;
        await tester.ensureVisible(find.text('Getaran sentuhan'));
        await tester.tap(find.text('Getaran sentuhan'));
        await tester.pump();
        expect(prefs.haptic, !before);
        prefs.reset();
        await prefs.saved;
        expect(tester.takeException(), isNull);
      },
    );
  }
}
