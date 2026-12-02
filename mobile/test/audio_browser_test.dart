@TestOn('browser')
library;

import 'dart:async';
import 'dart:js_interop';

import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/features/student/audio/speech_factory_web.dart';
import 'package:mobile/features/student/alphabet/alphabet_data.dart';
import 'package:mobile/features/student/alphabet/audio/local_player_web.dart';

@JS('eval')
external JSAny? evaluate(String code);

void fakeSpeech(String setup) {
  evaluate('''
    globalThis.originalSpeech ??= globalThis.speechSynthesis;
    globalThis.originalUtterance ??= globalThis.SpeechSynthesisUtterance;
    Object.defineProperty(globalThis, 'speechSynthesis', {configurable:true, value: {
      voices: [], listeners: new Set(), spoken: [], cancelled:0,
      getVoices(){ return this.voices; },
      addEventListener(type, fn){ this.listeners.add(fn); },
      removeEventListener(type, fn){ this.listeners.delete(fn); },
      speak(u){ this.spoken.push(u); u.onstart?.(); },
      cancel(){ this.cancelled++; },
      changed(){ for(const fn of this.listeners) fn(); }
    }});
    globalThis.SpeechSynthesisUtterance = class {constructor(text){this.text=text;}};
    $setup
  ''');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tearDown(() {
    evaluate('''Object.defineProperty(globalThis, 'speechSynthesis', {configurable:true, value:globalThis.originalSpeech});
    globalThis.SpeechSynthesisUtterance = globalThis.originalUtterance;''');
  });

  test(
    'waits for voiceschanged, selects id locale, removes listener',
    () async {
      fakeSpeech('''setTimeout(() => {
      speechSynthesis.voices = [{lang:'en-US',name:'English',localService:true}, {lang:'id',name:'Indonesia',localService:true}];
      speechSynthesis.changed();
    }, 50);''');
      final engine = BrowserQuestionSpeechEngine();
      expect(await engine.supportsIndonesian(), isTrue);
      expect(evaluate('speechSynthesis.listeners.size').dartify(), 0);
      await engine.configure();
      await engine.speak('Ki');
      expect(evaluate('speechSynthesis.spoken[0].voice.lang').dartify(), 'id');
      expect(evaluate('speechSynthesis.spoken[0].text').dartify(), 'Ki');
      await engine.stop();
    },
  );

  test(
    'never substitutes an English voice when Indonesian is absent',
    () async {
      fakeSpeech(
        "speechSynthesis.voices = [{lang:'en-US',name:'English',localService:true}];",
      );
      final engine = BrowserQuestionSpeechEngine();
      expect(await engine.supportsIndonesian(), isFalse);
      await expectLater(engine.speak('A'), throwsA(anything));
      expect(evaluate('speechSynthesis.spoken.length').dartify(), 0);
      expect(evaluate('speechSynthesis.listeners.size').dartify(), 0);
    },
  );

  test(
    'reports SpeechSynthesisErrorEvent.error and ignores cancelled events',
    () async {
      fakeSpeech(
        "speechSynthesis.voices = [{lang:'id-ID',name:'Indonesia',localService:true}];",
      );
      final engine = BrowserQuestionSpeechEngine();
      var errors = 0;
      engine.onError = () => errors++;
      await engine.configure();
      await engine.speak('A');
      evaluate("speechSynthesis.spoken[0].onerror({error:'not-allowed'});");
      expect(engine.lastFailure?.code, 'not-allowed');
      expect(errors, 1);
      await engine.speak('Be');
      evaluate('globalThis.oldError = speechSynthesis.spoken[1].onerror;');
      await engine.stop();
      evaluate("oldError({error:'interrupted'});");
      expect(errors, 1);
    },
  );

  test(
    'decodes and plays all 52 bundled MP3s through the real browser player',
    () async {
      final player = WebAlphabetPlayer(
        baseUri: Uri.parse('http://127.0.0.1:8767/'),
      );
      addTearDown(player.dispose);
      for (final letter in alphabetLetters) {
        await player.preload(
          alphabetLetters
              .skip(alphabetLetters.indexOf(letter))
              .take(3)
              .map((nearby) => nearby.audioPath!),
        );
        for (final folder in ['letters', 'words']) {
          var starts = 0;
          final ended = Completer<void>();
          player.onStart = () => starts++;
          player.onComplete = () => ended.complete();
          player.onError = () => ended.completeError(player.lastFailure!);
          await player.play('assets/audio/alphabet/$folder/${letter.id}.mp3');
          await ended.future.timeout(const Duration(seconds: 5));
          expect(starts, greaterThan(0), reason: '${letter.id}/$folder');
          expect(player.lastFailure, isNull);
        }
      }
      await player.stop();
    },
    timeout: const Timeout(Duration(minutes: 3)),
  );

  test('replay and stop prevent stale browser completion events', () async {
    final player = WebAlphabetPlayer(
      baseUri: Uri.parse('http://127.0.0.1:8767/'),
    );
    addTearDown(player.dispose);
    var completions = 0;
    player.onComplete = () => completions++;
    for (var i = 0; i < 6; i++) {
      await player.play('assets/audio/alphabet/words/a.mp3');
      await player.stop();
    }
    await Future<void>.delayed(const Duration(seconds: 1));
    expect(completions, 0);
  });
}
