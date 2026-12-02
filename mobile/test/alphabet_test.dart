import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/app/app_router.dart';
import 'package:mobile/app/app_session.dart';
import 'package:mobile/app/learning_route_observer.dart';
import 'package:mobile/app/navigation_plan.dart';
import 'package:mobile/core/theme/app_theme.dart';
import 'package:mobile/core/theme/app_tokens.dart';
import 'package:mobile/features/student/alphabet/alphabet_audio_controller.dart';
import 'package:mobile/features/student/alphabet/alphabet_data.dart';
import 'package:mobile/features/student/alphabet/alphabet_page.dart';
import 'package:mobile/features/student/alphabet/alphabet_widgets.dart';
import 'package:mobile/features/student/alphabet/audio/alphabet_audio_catalog.dart';
import 'package:mobile/features/student/alphabet/audio/local_alphabet_player.dart';
import 'package:mobile/features/student/practice/student_practice_pages.dart';
import 'package:mobile/features/student/question_audio_button.dart';
import 'package:mobile/features/student/student_demo_store.dart';

class FakeSpeech implements QuestionSpeechEngine {
  bool available = true;
  bool fail = false;
  int stops = 0;
  final spoken = <String>[];
  Completer<void>? configuration;
  @override
  VoidCallback? onStart;
  @override
  VoidCallback? onComplete;
  @override
  VoidCallback? onError;
  @override
  QuestionSpeechVoiceInfo? get selectedVoiceInfo => null;
  @override
  Future<bool> supportsIndonesian() async => available;
  @override
  Future<void> configure() async {
    await configuration?.future;
  }

  @override
  Future<void> speak(
    String text, {
    QuestionSpeechKind kind = QuestionSpeechKind.instruction,
  }) async {
    if (fail) throw StateError('speech failed');
    expect(kind, QuestionSpeechKind.letter);
    spoken.add(text);
    onStart?.call();
  }

  @override
  Future<void> stop() async {
    stops++;
    onComplete?.call();
  }
}

class NoRecordings implements AlphabetAudioCatalog {
  @override
  Future<String?> reviewedPathFor(AlphabetLetter letter) async => null;
}

class SilentLocalPlayer implements LocalAlphabetPlayer {
  @override
  VoidCallback? onStart;
  @override
  VoidCallback? onComplete;
  @override
  VoidCallback? onError;
  @override
  Future<void> play(String path) async =>
      throw StateError('No local recordings');
  @override
  Future<void> stop() async {}
  @override
  void dispose() {}
}

AlphabetAudioController testAudio(QuestionSpeechEngine engine) =>
    AlphabetAudioController(
      engine: engine,
      allowTtsFallback: true,
      catalog: NoRecordings(),
      localPlayer: SilentLocalPlayer(),
    );

const pronunciations = [
  'A',
  'Be',
  'Ce',
  'De',
  'E',
  'Ef',
  'Ge',
  'Ha',
  'I',
  'Je',
  'Ka',
  'El',
  'Em',
  'En',
  'O',
  'Pe',
  'Ki',
  'Er',
  'Es',
  'Te',
  'U',
  'Ve',
  'We',
  'Eks',
  'Ye',
  'Zet',
];
const examples = [
  'Apel',
  'Buku',
  'Cicak',
  'Dadu',
  'Ember',
  'Foto',
  'Gajah',
  'Hujan',
  'Ikan',
  'Jeruk',
  'Kucing',
  'Lampu',
  'Mangga',
  'Nanas',
  'Obat',
  'Pisang',
  'Qari',
  'Roti',
  'Sapi',
  'Topi',
  'Ular',
  'Vas',
  'Wortel',
  'Xilofon',
  'Yoyo',
  'Zebra',
];

Future<void> mount(
  WidgetTester tester,
  AlphabetAudioController audio, {
  Size size = const Size(1100, 900),
  double scale = 1,
  bool reduced = true,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      navigatorObservers: [learningRouteObserver],
      home: Scaffold(
        body: MediaQuery(
          data: MediaQueryData(
            size: size,
            textScaler: TextScaler.linear(scale),
            disableAnimations: reduced,
          ),
          child: AlphabetPage(audioController: audio),
        ),
      ),
    ),
  );
  await tester.pump();
}

Future<void> tapKey(WidgetTester tester, String key) async {
  final target = find.byKey(ValueKey(key));
  await tester.ensureVisible(target);
  await tester.tap(target);
  await tester.pumpAndSettle();
}

void main() {
  test('learning text and control boundaries meet contrast requirements', () {
    double contrast(Color a, Color b) {
      final x = a.computeLuminance();
      final y = b.computeLuminance();
      return x > y ? (x + .05) / (y + .05) : (y + .05) / (x + .05);
    }

    for (final background in [
      AppTokens.background,
      AppTokens.mint,
      AppTokens.surface,
      ...AlphabetColors.pastels,
    ]) {
      expect(contrast(AppTokens.text, background), greaterThanOrEqualTo(4.5));
      expect(contrast(AppTokens.primary, background), greaterThanOrEqualTo(3));
    }
    expect(
      contrast(AppTokens.surface, AppTokens.primary),
      greaterThanOrEqualTo(4.5),
    );
    expect(
      contrast(AppTokens.error, AppTokens.mint),
      greaterThanOrEqualTo(4.5),
    );
  });

  for (final width in [390.0, 1280.0]) {
    testWidgets(
      'educational glyphs are separately labelled and adapt at $width',
      (tester) async {
        final audio = testAudio(FakeSpeech());
        await mount(tester, audio, size: Size(width, 1000));
        expect(find.text('Huruf kapital'), findsOneWidget);
        expect(find.text('Huruf kecil'), findsOneWidget);
        final capital = tester.widget<Text>(
          find.byKey(const ValueKey('alphabet-capital-glyph')),
        );
        final lower = tester.widget<Text>(
          find.byKey(const ValueKey('alphabet-lowercase-glyph')),
        );
        expect(capital.style!.fontFamily, 'Andika');
        expect(lower.style!.fontFamily, 'Andika');
        expect(
          capital.style!.fontSize,
          inInclusiveRange(width < 760 ? 80 : 120, width < 760 ? 120 : 180),
        );
        await tester.pumpWidget(const SizedBox());
        audio.dispose();
      },
    );
  }

  testWidgets(
    'sound wave animates during playback and respects reduced motion',
    (tester) async {
      final engine = FakeSpeech();
      final audio = testAudio(engine);
      await mount(tester, audio, reduced: false);
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const ValueKey('alphabet-replay')));
      await tester.tap(find.byKey(const ValueKey('alphabet-replay')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      final bar = find
          .descendant(
            of: find.byType(AlphabetAudioWave),
            matching: find.byType(Container),
          )
          .first;
      final first = tester.getSize(bar).height;
      await tester.pump(const Duration(milliseconds: 200));
      expect(tester.getSize(bar).height, isNot(first));
      await mount(tester, audio, reduced: true);
      await tester.pumpAndSettle();
      final reducedHeight = tester.getSize(bar).height;
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.getSize(bar).height, reducedHeight);
      await tester.pumpWidget(const SizedBox());
      audio.dispose();
    },
  );

  testWidgets(
    'Tab reaches letter cards; Space and Enter play; touch targets fit',
    (tester) async {
      final engine = FakeSpeech();
      final audio = testAudio(engine);
      await mount(tester, audio);
      final card = find.descendant(
        of: find.byKey(const ValueKey('letter-b')),
        matching: find.byType(OutlinedButton),
      );
      for (var i = 0; i < 40; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        final focused = FocusManager.instance.primaryFocus?.context;
        if (focused != null &&
            focused.findAncestorWidgetOfExactType<OutlinedButton>() ==
                tester.widget(card)) {
          break;
        }
      }
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pumpAndSettle();
      expect(engine.spoken.last, 'Be');
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(engine.spoken, ['Be', 'Be']);
      for (final button in find.byType(OutlinedButton).evaluate()) {
        final size = tester.getSize(find.byWidget(button.widget));
        expect(size.width, greaterThanOrEqualTo(44));
        expect(size.height, greaterThanOrEqualTo(44));
      }
      await tester.pumpWidget(const SizedBox());
      audio.dispose();
    },
  );

  test('all alphabet data and exact Indonesian names match the brief', () {
    expect(alphabetLetters.length, 26);
    expect(alphabetLetters.map((l) => l.id).toSet().length, 26);
    expect(
      alphabetLetters.map((l) => l.uppercase).join(),
      'ABCDEFGHIJKLMNOPQRSTUVWXYZ',
    );
    expect(
      alphabetLetters.map((l) => l.lowercase).join(),
      'abcdefghijklmnopqrstuvwxyz',
    );
    expect(alphabetLetters.map((l) => l.pronunciation), pronunciations);
    expect(alphabetLetters.map((l) => l.exampleWord), examples);
    expect(
      AlphabetFilter.vowels.letters.map((l) => l.uppercase).join(),
      'AEIOU',
    );
    expect(AlphabetFilter.consonants.letters.length, 21);
    expect(
      alphabetLetters.every(
        (l) => l.audioPath == 'assets/audio/alphabet/letters/${l.id}.mp3',
      ),
      isTrue,
    );
  });

  test(
    'rapid selection, replay, stale callbacks, errors, and disposal',
    () async {
      final engine = FakeSpeech()..configuration = Completer<void>();
      final audio = testAudio(engine);
      final first = audio.play(alphabetLetters[0]);
      await Future<void>.delayed(Duration.zero);
      final second = audio.play(alphabetLetters[1]);
      final latest = audio.play(alphabetLetters[25]);
      engine.configuration!.complete();
      await Future.wait([first, second, latest]);
      expect(engine.spoken, ['Zet']);
      final staleComplete = engine.onComplete;
      await audio.play(alphabetLetters[25]);
      staleComplete?.call();
      expect(audio.state, AlphabetAudioState.playing);
      expect(engine.spoken, ['Zet', 'Zet']);
      engine.onComplete?.call();
      expect(audio.state, AlphabetAudioState.idle);
      engine.fail = true;
      await audio.play(alphabetLetters[1]);
      expect(audio.state, AlphabetAudioState.error);
      engine.fail = false;
      await audio.play(alphabetLetters[1]);
      expect(audio.state, AlphabetAudioState.playing);
      final stops = engine.stops;
      audio.dispose();
      await Future<void>.delayed(Duration.zero);
      expect(engine.stops, greaterThan(stops));
      expect(engine.onStart, isNull);
    },
  );

  test('stop during setup prevents delayed speech', () async {
    final engine = FakeSpeech()..configuration = Completer<void>();
    final audio = testAudio(engine);
    final pending = audio.play(alphabetLetters[0]);
    await Future<void>.delayed(Duration.zero);
    final stopped = audio.stop();
    engine.configuration!.complete();
    await Future.wait([pending, stopped]);
    expect(engine.spoken, isEmpty);
    audio.dispose();
  });

  testWidgets(
    'all 26 cards select, show examples, pronounce names, and replay',
    (tester) async {
      final engine = FakeSpeech();
      final audio = testAudio(engine);
      await mount(tester, audio);
      expect(engine.spoken, isEmpty);
      for (final letter in alphabetLetters) {
        await tapKey(tester, 'letter-${letter.id}');
        expect(find.text('Dibaca: ${letter.pronunciation}'), findsOneWidget);
        expect(find.text('Contoh kata: ${letter.exampleWord}'), findsOneWidget);
        expect(engine.spoken.last, letter.pronunciation);
        final selected = tester.widget<Semantics>(
          find
              .descendant(
                of: find.byKey(ValueKey('letter-${letter.id}')),
                matching: find.byType(Semantics),
              )
              .first,
        );
        expect(selected.properties.selected, isTrue);
      }
      await tapKey(tester, 'alphabet-replay');
      expect(engine.spoken.last, 'Zet');
      expect(engine.spoken.length, 27);
      await tester.pumpWidget(const SizedBox());
      audio.dispose();
    },
  );

  testWidgets(
    'filters retain valid selection and navigation obeys boundaries',
    (tester) async {
      final engine = FakeSpeech();
      final audio = testAudio(engine);
      await mount(tester, audio);
      await tapKey(tester, 'filter-vowels');
      expect(find.byKey(const ValueKey('letter-b')), findsNothing);
      expect(find.text('Huruf 1 dari 5 · Vokal'), findsOneWidget);
      await tapKey(tester, 'alphabet-next');
      expect(engine.spoken, ['E']);
      await tapKey(tester, 'alphabet-previous');
      expect(engine.spoken.last, 'A');
      await tapKey(tester, 'letter-u');
      expect(find.text('Huruf 5 dari 5 · Vokal'), findsOneWidget);
      final next = tester.widget<OutlinedButton>(
        find.descendant(
          of: find.byKey(const ValueKey('alphabet-next')),
          matching: find.byType(OutlinedButton),
        ),
      );
      expect(next.onPressed, isNull);
      final count = engine.spoken.length;
      await tapKey(tester, 'filter-consonants');
      expect(engine.spoken.length, count);
      expect(find.text('Dibaca: Be'), findsOneWidget);
      expect(find.text('Huruf 1 dari 21 · Konsonan'), findsOneWidget);
      await tapKey(tester, 'letter-q');
      await tapKey(tester, 'filter-all');
      expect(find.text('Dibaca: Ki'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      audio.dispose();
    },
  );

  testWidgets('unavailable voice, retry, stop button and background cleanup', (
    tester,
  ) async {
    final engine = FakeSpeech()..available = false;
    final audio = testAudio(engine);
    await mount(tester, audio);
    await tapKey(tester, 'alphabet-replay');
    expect(find.textContaining('Aktifkan suara Indonesia'), findsOneWidget);
    expect(engine.spoken, isEmpty);
    engine.available = true;
    await tapKey(tester, 'alphabet-replay');
    expect(find.text('Sedang diputar'), findsOneWidget);
    await tester.tap(find.text('Hentikan audio'));
    await tester.pumpAndSettle();
    expect(audio.state, AlphabetAudioState.idle);
    await tapKey(tester, 'alphabet-replay');
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pumpAndSettle();
    expect(audio.state, AlphabetAudioState.idle);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpWidget(const SizedBox());
    audio.dispose();
  });

  testWidgets(
    'route cover, back and removal stop audio without autoplay on return',
    (tester) async {
      final engine = FakeSpeech();
      final audio = testAudio(engine);
      await mount(tester, audio);
      await tapKey(tester, 'alphabet-replay');
      final navigator = tester.state<NavigatorState>(find.byType(Navigator));
      unawaited(
        navigator.push(
          MaterialPageRoute<void>(
            builder: (_) => const Scaffold(body: Text('Other')),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(audio.state, AlphabetAudioState.idle);
      navigator.pop();
      await tester.pumpAndSettle();
      expect(engine.spoken, ['A']);
      await tester.pumpWidget(const SizedBox());
      audio.dispose();
    },
  );

  for (final width in [320.0, 390.0, 768.0, 1280.0]) {
    testWidgets(
      'responsive width $width and 200 percent text; keyboard works',
      (tester) async {
        final engine = FakeSpeech();
        final audio = testAudio(engine);
        await mount(tester, audio, size: Size(width, 900), scale: 2);
        expect(tester.takeException(), isNull);
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        expect(FocusManager.instance.primaryFocus, isNotNull);
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pumpAndSettle();
        await tapKey(tester, 'letter-z');
        expect(tester.takeException(), isNull);
        expect(engine.spoken.last, 'Zet');
        await tester.pumpWidget(const SizedBox());
        audio.dispose();
      },
    );
  }

  testWidgets(
    'practice entry opens the existing guarded student route and returns',
    (tester) async {
      StudentDemoStore.instance.resetForTests();
      AppSession.startStudent(user: 101, student: 1);
      addTearDown(AppSession.end);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          onGenerateRoute: AppRouter.onGenerateRoute,
          home: const Scaffold(body: StudentPracticeListPage()),
        ),
      );
      await tester.tap(find.byKey(const ValueKey('open-alphabet')));
      await tester.pumpAndSettle();
      expect(find.byType(AlphabetPage), findsOneWidget);
      expect(
        NavigationPlan.student.firstWhere((s) => s.id == 'S11').parentId,
        'S4',
      );
      await tester.tap(find.byTooltip('Kembali'));
      await tester.pumpAndSettle();
      expect(find.byType(StudentPracticeListPage), findsOneWidget);
    },
  );
}
