import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/features/student/question_audio_button.dart';

void main() {
  testWidgets('stop during a delayed native rate change prevents late speech', (
    tester,
  ) async {
    const channel = MethodChannel('flutter_tts');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final rate = Completer<int>();
    final calls = <String>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call.method);
      if (call.method == 'setSpeechRate') return rate.future;
      return 1;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    final engine = FlutterTtsQuestionSpeechEngine();
    final pending = engine.speak('Buku', kind: QuestionSpeechKind.word);
    await tester.pump();
    expect(calls, contains('setSpeechRate'));
    await engine.stop();
    rate.complete(1);
    await pending;
    expect(calls, contains('stop'));
    expect(calls, isNot(contains('speak')));
  });

  test('selects the best installed Indonesian offline voice', () {
    final selected = chooseIndonesianOfflineVoice([
      {
        'name': 'remote-neural',
        'locale': 'id-ID',
        'quality': 'very high',
        'network_required': '1',
        'features': '',
      },
      {
        'name': 'not-downloaded',
        'locale': 'id-ID',
        'quality': 'very high',
        'network_required': '0',
        'features': 'notInstalled',
      },
      {
        'name': 'local-basic',
        'locale': 'id-ID',
        'quality': 'normal',
        'network_required': '0',
        'features': '',
      },
      {
        'name': 'local-high-quality',
        'locale': 'id-ID',
        'quality': 'high',
        'latency': 'normal',
        'network_required': '0',
        'features': '',
      },
      {
        'name': 'local-low-latency',
        'locale': 'id-ID',
        'quality': 'normal',
        'latency': 'very low',
        'network_required': '0',
        'features': '',
      },
    ]);

    expect(selected?['name'], 'local-low-latency');
    expect(
      chooseIndonesianOfflineVoice([
        {
          'name': 'remote-only',
          'locale': 'id-ID',
          'quality': 'very high',
          'network_required': '1',
          'features': '',
        },
      ]),
      isNull,
    );
    expect(
      chooseIndonesianOfflineVoice([
        {
          'name': 'network-status-unknown',
          'locale': 'id-ID',
          'quality': 'very high',
          'features': '',
        },
      ]),
      isNull,
    );
  });

  test('maps reading content to centrally defined speech profiles', () {
    expect(questionSpeechKindForAspect('huruf'), QuestionSpeechKind.letter);
    expect(
      questionSpeechKindForAspect('suku_kata'),
      QuestionSpeechKind.syllable,
    );
    expect(questionSpeechKindForAspect('kata'), QuestionSpeechKind.word);
    expect(questionSpeechKindForAspect('kalimat'), QuestionSpeechKind.sentence);
    expect(
      questionSpeechKindForAspect('lainnya'),
      QuestionSpeechKind.instruction,
    );
    expect(
      questionSpeechKindForQuestion(
        aspect: 'kata',
        questionType: 'Pilihan ganda',
      ),
      QuestionSpeechKind.instruction,
    );
    expect(
      questionSpeechKindForQuestion(aspect: 'kata', questionType: 'Baca lisan'),
      QuestionSpeechKind.word,
    );

    expect(questionSpeechProfileFor(QuestionSpeechKind.letter).rate, 0.50);
    expect(questionSpeechProfileFor(QuestionSpeechKind.syllable).rate, 0.50);
    expect(questionSpeechProfileFor(QuestionSpeechKind.word).rate, 0.51);
    expect(questionSpeechProfileFor(QuestionSpeechKind.sentence).rate, 0.52);
    expect(questionSpeechProfileFor(QuestionSpeechKind.instruction).rate, 0.53);
    expect(questionSpeechProfileFor(QuestionSpeechKind.sentence).pitch, 1.02);
  });

  test('voice diagnostics expose selected voice metadata', () {
    final info = QuestionSpeechVoiceInfo.fromAndroidMap({
      'name': 'id-id-x-local',
      'locale': 'id-ID',
      'network_required': '0',
      'quality': 'high',
      'latency': 'low',
    });
    expect(info.name, 'id-id-x-local');
    expect(info.locale, 'id-ID');
    expect(info.networkRequired, isFalse);
    expect(
      info.toDiagnosticString(engine: 'android.tts'),
      contains('engine=android.tts'),
    );
    expect(info.toDiagnosticString(), contains('networkRequired=false'));
  });

  testWidgets('plays the prompt on demand, replays, and stops on second tap', (
    tester,
  ) async {
    final engine = _FakeQuestionSpeechEngine();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: QuestionAudioButton(
            text: 'Lengkapi kalimat: Ayah minum ___.',
            engine: engine,
          ),
        ),
      ),
    );

    expect(engine.spokenTexts, isEmpty);
    await tester.tap(find.byKey(const ValueKey('question-audio-button')));
    await tester.pumpAndSettle();
    expect(engine.spokenTexts, [
      'Lengkapi kalimat: Ayah minum bagian yang kosong.',
    ]);
    expect(engine.spokenKinds, [QuestionSpeechKind.instruction]);
    expect(find.text('Sedang dibacakan'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('question-audio-button')));
    await tester.pumpAndSettle();
    expect(engine.stopCount, 2);
    expect(find.text('Sedang dibacakan'), findsNothing);

    await tester.tap(find.byKey(const ValueKey('question-audio-button')));
    await tester.pumpAndSettle();
    expect(engine.spokenTexts, hasLength(2));
  });

  testWidgets('stops when the question widget is replaced or removed', (
    tester,
  ) async {
    final engine = _FakeQuestionSpeechEngine();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: QuestionAudioButton(
            key: const ValueKey('question-a'),
            text: 'Pilih huruf awal.',
            engine: engine,
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(const ValueKey('question-audio-button')));
    await tester.pumpAndSettle();
    final stopsBeforeReplacement = engine.stopCount;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: QuestionAudioButton(
            key: const ValueKey('question-b'),
            text: 'Pilih suku kata.',
            engine: engine,
          ),
        ),
      ),
    );
    await tester.pump();
    expect(engine.stopCount, greaterThan(stopsBeforeReplacement));

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    expect(engine.stopCount, greaterThan(stopsBeforeReplacement + 1));
  });

  testWidgets('shows a fallback when Indonesian speech is unavailable', (
    tester,
  ) async {
    final engine = _FakeQuestionSpeechEngine(indonesianAvailable: false);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: QuestionAudioButton(text: 'Dengarkan soal.', engine: engine),
        ),
      ),
    );

    await tester.tap(find.byKey(const ValueKey('question-audio-button')));
    await tester.pumpAndSettle();
    expect(find.text('Suara bahasa Indonesia tidak tersedia.'), findsOneWidget);
    expect(engine.spokenTexts, isEmpty);
  });

  testWidgets(
    'completion before speak returns never leaves the button playing',
    (tester) async {
      final engine = _FakeQuestionSpeechEngine()..completeImmediately = true;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: QuestionAudioButton(text: 'Buku', engine: engine),
          ),
        ),
      );
      await tester.tap(find.byKey(const ValueKey('question-audio-button')));
      await tester.pumpAndSettle();
      expect(find.text('Sedang dibacakan'), findsNothing);
      expect(find.text('Ulangi audio'), findsOneWidget);
    },
  );

  testWidgets(
    'speech error has a retry state rather than pretending playback finished',
    (tester) async {
      final engine = _FakeQuestionSpeechEngine()..failImmediately = true;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: QuestionAudioButton(text: 'Buku', engine: engine),
          ),
        ),
      );
      await tester.tap(find.byKey(const ValueKey('question-audio-button')));
      await tester.pumpAndSettle();
      expect(find.textContaining('synthesis-failed'), findsOneWidget);
      expect(find.text('Sedang dibacakan'), findsNothing);
      engine.failImmediately = false;
      await tester.tap(find.byKey(const ValueKey('question-audio-button')));
      await tester.pumpAndSettle();
      expect(find.text('Sedang dibacakan'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets(
    'old material callbacks cannot alter playback for the next material',
    (tester) async {
      final engine = _FakeQuestionSpeechEngine();
      Widget page(String text) => MaterialApp(
        home: Scaffold(
          body: QuestionAudioButton(text: text, engine: engine),
        ),
      );
      await tester.pumpWidget(page('Buku'));
      await tester.tap(find.byKey(const ValueKey('question-audio-button')));
      await tester.pumpAndSettle();
      final staleStart = engine._onStart;
      final staleComplete = engine._onComplete;
      final staleError = engine._onError;
      await tester.pumpWidget(page('Lampu'));
      await tester.pumpAndSettle();
      staleStart?.call();
      staleError?.call();
      await tester.pump();
      expect(find.text('Sedang dibacakan'), findsNothing);
      expect(find.textContaining('synthesis-failed'), findsNothing);
      await tester.tap(find.byKey(const ValueKey('question-audio-button')));
      await tester.pumpAndSettle();
      staleComplete?.call();
      await tester.pump();
      expect(find.text('Sedang dibacakan'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    },
  );
}

class _FakeQuestionSpeechEngine implements QuestionSpeechEngine {
  _FakeQuestionSpeechEngine({this.indonesianAvailable = true});

  final bool indonesianAvailable;
  final List<String> spokenTexts = [];
  final List<QuestionSpeechKind> spokenKinds = [];
  int stopCount = 0;
  bool completeImmediately = false;
  bool failImmediately = false;
  VoidCallback? _onStart;
  VoidCallback? _onComplete;
  VoidCallback? _onError;

  @override
  QuestionSpeechVoiceInfo? get selectedVoiceInfo => null;

  @override
  set onStart(VoidCallback? callback) => _onStart = callback;

  @override
  set onComplete(VoidCallback? callback) => _onComplete = callback;

  @override
  set onError(VoidCallback? callback) => _onError = callback;

  @override
  Future<bool> supportsIndonesian() async => indonesianAvailable;

  @override
  Future<void> configure() async {}

  @override
  Future<void> speak(
    String text, {
    QuestionSpeechKind kind = QuestionSpeechKind.instruction,
  }) async {
    spokenTexts.add(text);
    spokenKinds.add(kind);
    _onStart?.call();
    if (failImmediately) _onError?.call();
    if (completeImmediately) _onComplete?.call();
  }

  @override
  Future<void> stop() async {
    stopCount++;
    _onComplete?.call();
  }
}
