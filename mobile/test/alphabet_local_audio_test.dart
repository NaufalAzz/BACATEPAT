import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/features/student/alphabet/alphabet_audio_controller.dart';
import 'package:mobile/features/student/alphabet/alphabet_data.dart';
import 'package:mobile/features/student/alphabet/audio/alphabet_audio_catalog.dart';
import 'package:mobile/features/student/alphabet/audio/local_alphabet_player.dart';
import 'package:mobile/features/student/question_speech_engine.dart';

import 'alphabet_test.dart' show FakeSpeech;

class FakeLocal implements LocalAlphabetPlayer {
  final paths = <String>[];
  int stops = 0;
  bool fail = false;
  bool disposed = false;
  @override
  VoidCallback? onStart;
  @override
  VoidCallback? onComplete;
  @override
  VoidCallback? onError;
  @override
  Future<void> play(String assetPath) async {
    if (fail) throw StateError('decode failed');
    paths.add(assetPath);
    onStart?.call();
  }

  @override
  Future<void> stop() async {
    stops++;
  }

  @override
  void dispose() {
    disposed = true;
  }
}

class PreloadSpy extends FakeLocal implements PreloadingAlphabetPlayer {
  List<String> preloaded = [];
  @override
  Future<void> preload(Iterable<String> paths) async {
    preloaded = paths.toList();
  }
}

class RevisionSpy extends FakeLocal implements VersionedAlphabetPlayer {
  final revisions = <String, String>{};
  @override
  void setAssetRevision(String path, String revision) {
    revisions[path] = revision;
  }
}

class MemoryCatalogBundle extends CachingAssetBundle {
  bool reviewed = true;
  bool missing = false;
  String pronunciation = 'A';
  @override
  Future<ByteData> load(String key) async {
    if (key.endsWith('catalog.json')) {
      return ByteData.sublistView(
        Uint8List.fromList(
          utf8.encode(
            jsonEncode({
              'locale': 'id-ID',
              'voice': 'Test voice',
              'license': 'Test permission',
              'reviewedLetters': reviewed ? ['a'] : [],
              'pronunciations': {'a': pronunciation},
            }),
          ),
        ),
      );
    }
    if (missing) throw StateError('Missing asset');
    return ByteData(4);
  }
}

class ReviewedCatalog implements AlphabetAudioCatalog {
  @override
  Future<String?> reviewedPathFor(AlphabetLetter letter) async =>
      letter.audioPath;
}

class OfficialCatalogBundle extends CachingAssetBundle {
  String sha256 = List.filled(64, 'a').join();
  String voice = 'sofia';
  String provider = 'Libra-TTS';
  String modelLanguage = 'id';
  String locale = 'id-ID';
  String gender = 'Female';
  String rate = '+0%';
  @override
  Future<ByteData> load(String key) async {
    if (key.endsWith('catalog.json')) {
      return ByteData.sublistView(
        Uint8List.fromList(
          utf8.encode(
            jsonEncode({
              'locale': 'id-ID',
              'clips': {
                for (final example in [false, true])
                  'a${example ? '-word' : ''}': {
                    'path':
                        'assets/audio/alphabet/${example ? 'words' : 'letters'}/a.mp3',
                    'text': example ? 'Apel' : 'A',
                    'voice': voice,
                    'provider': provider,
                    'model': 'Ekam/Libra-TTS',
                    'modelLanguage': modelLanguage,
                    'locale': locale,
                    'gender': gender,
                    'rate': rate,
                    'pitch': 'default',
                    'sha256': sha256,
                  },
              },
            }),
          ),
        ),
      );
    }
    return ByteData.sublistView(Uint8List(256)..setAll(0, [0x49, 0x44, 0x33]));
  }
}

class TieredCatalog implements TieredAlphabetAudioCatalog {
  @override
  Future<String?> reviewedPathFor(AlphabetLetter letter) async => 'teacher.mp3';
  @override
  Future<List<AlphabetRecording>> recordingsFor(
    AlphabetLetter letter, {
    bool example = false,
  }) async => [
    const AlphabetRecording('teacher.mp3', teacher: true),
    AlphabetRecording(example ? 'word.mp3' : 'bundled.mp3', teacher: false),
  ];
}

class SelectiveLocal extends FakeLocal {
  @override
  Future<void> play(String path) async {
    paths.add(path);
    if (path == 'teacher.mp3') {
      throw StateError('Teacher recording unavailable');
    }
    onStart?.call();
  }
}

class ContentSpeech extends FakeSpeech {
  final kinds = <QuestionSpeechKind>[];
  @override
  Future<void> speak(
    String text, {
    QuestionSpeechKind kind = QuestionSpeechKind.instruction,
  }) async {
    spoken.add(text);
    kinds.add(kind);
    onStart?.call();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('shipped Sofia catalog exposes all 52 local clips and fingerprints', () async {
    final catalog = BundledAlphabetAudioCatalog();
    final fingerprints = <String>{};
    for (final letter in alphabetLetters) {
      for (final example in [false, true]) {
        final recordings = await catalog.recordingsFor(
          letter,
          example: example,
        );
        expect(recordings, hasLength(1));
        final recording = recordings.single;
        expect(recording.teacher, isFalse);
        expect(recording.revision, matches(RegExp(r'^[a-f0-9]{64}$')));
        expect(
          recording.path,
          'assets/audio/alphabet/${example ? 'words' : 'letters'}/${letter.id}.mp3',
        );
        fingerprints.add(recording.revision!);
      }
    }
    expect(fingerprints, hasLength(52));
  });

  test(
    'production catalog passes asset fingerprints to versioned playback',
    () async {
      final local = RevisionSpy();
      final audio = AlphabetAudioController(
        engine: FakeSpeech(),
        localPlayer: local,
      );
      await audio.play(alphabetLetters[1]);
      final path = alphabetLetters[1].audioPath!;
      expect(local.revisions[path], matches(RegExp(r'^[a-f0-9]{64}$')));
      expect(local.paths.single, path);
      audio.dispose();
    },
  );

  test('rapid local selection keeps only the latest letter; replay and cleanup cancel stale events', () async {
    final speech = FakeSpeech()..available = false;
    final local = FakeLocal();
    final audio = AlphabetAudioController(engine: speech, localPlayer: local);
    await Future.wait([
      audio.play(alphabetLetters[0]),
      audio.play(alphabetLetters[4], example: true),
      audio.play(alphabetLetters[25]),
    ]);
    expect(local.paths, ['assets/audio/alphabet/letters/z.mp3']);
    expect(audio.source, AlphabetAudioSource.bundled);
    await audio.play(alphabetLetters[25]);
    await audio.play(alphabetLetters[25], example: true);
    expect(local.paths.last, 'assets/audio/alphabet/words/z.mp3');
    expect(local.paths.length, 3);
    final staleCompletion = local.onComplete;
    await audio.stop();
    staleCompletion?.call();
    expect(audio.state, AlphabetAudioState.idle);
    expect(speech.spoken, isEmpty);
    audio.dispose();
    await Future<void>.delayed(Duration.zero);
    expect(local.disposed, isTrue);
  });

  test('official letter and word paths require the exact female Indonesian profile', () async {
    for (final variant in [
      'ready',
      'voice',
      'legacy',
      'provider',
      'language',
      'locale',
      'gender',
      'rate',
    ]) {
      final bundle = OfficialCatalogBundle();
      if (variant == 'voice') bundle.voice = 'en-US-JennyNeural';
      if (variant == 'legacy') bundle.voice = 'id-ID-GadisNeural';
      if (variant == 'provider') bundle.provider = 'Other TTS';
      if (variant == 'language') bundle.modelLanguage = 'en';
      if (variant == 'locale') bundle.locale = 'en-US';
      if (variant == 'gender') bundle.gender = 'Male';
      if (variant == 'rate') bundle.rate = '-15%';
      final catalog = BundledAlphabetAudioCatalog(bundle: bundle);
      for (final example in [false, true]) {
        final recordings = await catalog.recordingsFor(
          alphabetLetters.first,
          example: example,
        );
        if (variant == 'ready') {
          expect(
            recordings.single.path,
            'assets/audio/alphabet/${example ? 'words' : 'letters'}/a.mp3',
          );
        } else {
          expect(recordings, isEmpty);
        }
      }
    }
  });

  test(
    'preload prepares at most three nearby clips without playback',
    () async {
      final speech = ContentSpeech();
      final local = PreloadSpy();
      final audio = AlphabetAudioController(engine: speech, localPlayer: local);
      await audio.preload(alphabetLetters);
      expect(
        local.preloaded,
        alphabetLetters.take(3).map((letter) => letter.audioPath),
      );
      expect(local.paths, isEmpty);
      expect(speech.spoken, isEmpty);
      expect(audio.state, AlphabetAudioState.idle);
      audio.dispose();
    },
  );

  test(
    'production default never substitutes browser TTS after local failure',
    () async {
      final speech = ContentSpeech();
      final audio = AlphabetAudioController(
        engine: speech,
        localPlayer: FakeLocal()..fail = true,
        catalog: TieredCatalog(),
      );
      await audio.play(alphabetLetters.first);
      expect(audio.state, AlphabetAudioState.error);
      expect(audio.error, contains('local-audio-unavailable'));
      expect(speech.spoken, isEmpty);
      audio.dispose();
    },
  );

  test('both missing local sources fall back to Indonesian word speech; total failure is explicit', () async {
    final speech = ContentSpeech();
    final local = FakeLocal()..fail = true;
    final audio = AlphabetAudioController(
      allowTtsFallback: true,
      engine: speech,
      localPlayer: local,
      catalog: TieredCatalog(),
    );
    await audio.play(alphabetLetters[16], example: true);
    expect(audio.source, AlphabetAudioSource.temporaryTts);
    expect(speech.spoken, ['Qari']);
    expect(speech.kinds, [QuestionSpeechKind.word]);
    audio.dispose();
    final unavailable = AlphabetAudioController(
      allowTtsFallback: true,
      engine: ContentSpeech()..available = false,
      localPlayer: FakeLocal()..fail = true,
      catalog: TieredCatalog(),
    );
    await unavailable.play(alphabetLetters[16]);
    expect(unavailable.state, AlphabetAudioState.error);
    expect(unavailable.error, contains('voice-unavailable'));
    unavailable.dispose();
  });

  test('all 52 real bundled assets are selected even without Indonesian TTS', () async {
    final speech = FakeSpeech()..available = false;
    final local = FakeLocal();
    final audio = AlphabetAudioController(engine: speech, localPlayer: local);
    for (final letter in alphabetLetters) {
      for (final example in [false, true]) {
        await audio.play(letter, example: example);
        expect(audio.source, AlphabetAudioSource.bundled);
        expect(audio.state, AlphabetAudioState.playing);
        expect(
          local.paths.last,
          'assets/audio/alphabet/${example ? 'words' : 'letters'}/${letter.id}.mp3',
        );
      }
    }
    expect(speech.spoken, isEmpty);
    audio.dispose();
  });

  test('failed teacher recording falls back to bundled letter and example before TTS', () async {
    final speech = FakeSpeech()..available = false;
    final local = SelectiveLocal();
    final audio = AlphabetAudioController(
      allowTtsFallback: true,
      engine: speech,
      localPlayer: local,
      catalog: TieredCatalog(),
    );
    await audio.play(alphabetLetters.first);
    expect(local.paths, ['teacher.mp3', 'bundled.mp3']);
    expect(audio.source, AlphabetAudioSource.bundled);
    await audio.play(alphabetLetters.first, example: true);
    expect(local.paths.last, 'word.mp3');
    expect(speech.spoken, isEmpty);
    audio.dispose();
  });

  test(
    'catalog requires review, exact Indonesian name and a bundled asset',
    () async {
      for (final setup in ['ready', 'unreviewed', 'missing', 'wrong-name']) {
        final bundle = MemoryCatalogBundle()
          ..reviewed = setup != 'unreviewed'
          ..missing = setup == 'missing'
          ..pronunciation = setup == 'wrong-name' ? 'Ei' : 'A';
        final catalog = BundledAlphabetAudioCatalog(bundle: bundle);
        expect(
          await catalog.reviewedPathFor(alphabetLetters.first),
          setup == 'ready' ? 'assets/audio/alphabet/letters/a.mp3' : null,
        );
      }
    },
  );

  test(
    'all 26 reviewed MP3 paths take priority; replay stops previous audio',
    () async {
      final speech = FakeSpeech();
      final local = FakeLocal();
      final audio = AlphabetAudioController(
        allowTtsFallback: true,
        engine: speech,
        localPlayer: local,
        catalog: ReviewedCatalog(),
      );
      for (final letter in alphabetLetters) {
        await audio.play(letter);
        expect(audio.source, AlphabetAudioSource.local);
        expect(audio.state, AlphabetAudioState.playing);
        local.onComplete?.call();
      }
      expect(local.paths, alphabetLetters.map((l) => l.audioPath));
      expect(speech.spoken, isEmpty);
      await audio.play(alphabetLetters.first);
      await audio.play(alphabetLetters.first);
      expect(local.stops, greaterThanOrEqualTo(28));
      audio.dispose();
      await Future<void>.delayed(Duration.zero);
      expect(local.disposed, isTrue);
    },
  );

  test('decode failure uses temporary Indonesian TTS and ignores stale local events', () async {
    final speech = FakeSpeech();
    final local = FakeLocal()..fail = true;
    final audio = AlphabetAudioController(
      allowTtsFallback: true,
      engine: speech,
      localPlayer: local,
      catalog: ReviewedCatalog(),
    );
    await audio.play(alphabetLetters[16]);
    expect(audio.source, AlphabetAudioSource.temporaryTts);
    expect(speech.spoken, ['Ki']);
    final stale = local.onComplete;
    await audio.play(alphabetLetters[25]);
    stale?.call();
    expect(audio.state, AlphabetAudioState.playing);
    expect(speech.spoken.last, 'Zet');
    audio.dispose();
  });

  test(
    'asynchronous local errors fall back once and never overlap speech',
    () async {
      final speech = FakeSpeech();
      final local = FakeLocal();
      final audio = AlphabetAudioController(
        allowTtsFallback: true,
        engine: speech,
        localPlayer: local,
        catalog: ReviewedCatalog(),
      );
      await audio.play(alphabetLetters.first);
      final fail = local.onError;
      fail?.call();
      fail?.call();
      await Future<void>.delayed(Duration.zero);
      expect(speech.spoken, ['A']);
      expect(audio.source, AlphabetAudioSource.temporaryTts);
      audio.dispose();
    },
  );
}
