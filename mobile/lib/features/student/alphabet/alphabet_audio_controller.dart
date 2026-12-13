import '../../../core/audio/audio_focus.dart';

import 'dart:async';

import 'package:flutter/foundation.dart';

import '../question_speech_engine.dart';
import '../audio/playback_failure.dart';
import 'alphabet_data.dart';
import 'audio/alphabet_audio_catalog.dart';
import 'audio/local_alphabet_player.dart';
import 'audio/local_player_native.dart'
    if (dart.library.js_interop) 'audio/local_player_web.dart'
    as platform;

enum AlphabetAudioState { idle, loading, playing, error }

enum AlphabetAudioSource { none, local, bundled, temporaryTts }

class AlphabetAudioController extends ChangeNotifier {
  AlphabetAudioController({
    QuestionSpeechEngine? engine,
    LocalAlphabetPlayer? localPlayer,
    AlphabetAudioCatalog? catalog,
    this.allowTtsFallback = false,
  }) : _engine = engine ?? createQuestionSpeechEngine(),
       _local = localPlayer ?? platform.createLocalAlphabetPlayer(),
       _catalog = catalog ?? BundledAlphabetAudioCatalog() {
    LearningAudioFocus.register(this, () async {
      unawaited(stop());
      await _stopPlayers();
    });
  }

  final QuestionSpeechEngine _engine;
  final bool allowTtsFallback;
  int _preloadRequest = 0;
  final LocalAlphabetPlayer _local;
  final AlphabetAudioCatalog _catalog;
  Future<void> _queue = Future.value();
  int _generation = 0;
  bool _disposed = false;
  bool _configured = false;
  AlphabetAudioState state = AlphabetAudioState.idle;
  AlphabetAudioSource source = AlphabetAudioSource.none;
  String? error;
  Timer? _watchdog;
  final List<String> failures = [];

  bool _current(int generation) => !_disposed && generation == _generation;

  Future<void> preload(Iterable<AlphabetLetter> letters) async {
    final request = ++_preloadRequest;
    final player = _local;
    final catalog = _catalog;
    if (player is! PreloadingAlphabetPlayer ||
        catalog is! TieredAlphabetAudioCatalog) {
      return;
    }
    final paths = <String>[];
    for (final letter in letters.take(3)) {
      if (_disposed || request != _preloadRequest) return;
      final recordings = await catalog.recordingsFor(letter);
      if (recordings.isNotEmpty) {
        final recording = recordings.first;
        if (player is VersionedAlphabetPlayer && recording.revision != null) {
          (player as VersionedAlphabetPlayer).setAssetRevision(
            recording.path,
            recording.revision!,
          );
        }
        paths.add(recording.path);
      }
    }
    if (!_disposed && request == _preloadRequest) {
      await (player as PreloadingAlphabetPlayer).preload(paths);
    }
  }

  void _update(AlphabetAudioState value, [String? message]) {
    if (_disposed) return;
    LearningAudioFocus.setActive(this,
      value == AlphabetAudioState.loading || value == AlphabetAudioState.playing);
    state = value;
    error = message;
    if (value == AlphabetAudioState.idle || value == AlphabetAudioState.error) {
      _watchdog?.cancel();
    }
    notifyListeners();
  }

  void _detach() {
    _watchdog?.cancel();
    _engine.onStart = null;
    _engine.onComplete = null;
    _engine.onError = null;
    _local.onStart = null;
    _local.onComplete = null;
    _local.onError = null;
  }

  Future<void> _stopPlayers() async {
    await Future.wait([
      _engine.stop().catchError((Object _) {
        /* Local MP3 playback does not depend on TTS availability. */
      }),
      _local.stop().catchError((Object _) {
        /* The native player may already be unavailable. */
      }),
    ]);
  }

  void _failed(int generation, [Object? cause]) {
    if (cause != null) failures.add(playbackErrorCode(cause));
    if (_current(generation)) {
      _update(
        AlphabetAudioState.error,
        'Suara gagal diputar. Tekan Ulangi audio untuk mencoba lagi.${failures.isEmpty ? '' : ' (${failures.last})'}',
      );
    }
  }

  Future<void> _speak(
    int generation,
    AlphabetLetter letter,
    bool example,
  ) async {
    if (!_current(generation)) return;
    source = AlphabetAudioSource.temporaryTts;
    _update(AlphabetAudioState.loading);
    if (!_configured) {
      if (!await _engine.supportsIndonesian()) {
        if (_current(generation)) {
          _update(
            AlphabetAudioState.error,
            'Suara bahasa Indonesia tidak tersedia. Aktifkan suara Indonesia di pengaturan perangkat, lalu coba lagi. (voice-unavailable)',
          );
        }
        return;
      }
      if (!_current(generation)) return;
      await _engine.configure();
      _configured = true;
    }
    if (!_current(generation)) return;
    _engine.onStart = () {
      if (_current(generation)) _update(AlphabetAudioState.playing);
    };
    _engine.onComplete = () {
      if (_current(generation)) _update(AlphabetAudioState.idle);
    };
    _engine.onError = () => _failed(
      generation,
      _engine is PlaybackDiagnostics
          ? (_engine as PlaybackDiagnostics).lastFailure
          : null,
    );
    await _engine.speak(
      example ? letter.exampleWord : letter.pronunciation,
      kind: example ? QuestionSpeechKind.word : QuestionSpeechKind.letter,
    );
  }

  Future<void> play(AlphabetLetter letter, {bool example = false}) {
    if (_disposed) return Future.value();
    final generation = ++_generation;
    _detach();
    failures.clear();
    source = AlphabetAudioSource.none;
    _update(AlphabetAudioState.loading);
    _queue = _queue.then((_) async {
      await LearningAudioFocus.claim(this);
      try {
        await _stopPlayers();
        if (!_current(generation)) return;
        final catalog = _catalog;
        final List<AlphabetRecording> recordings;
        if (catalog is TieredAlphabetAudioCatalog) {
          recordings = await catalog.recordingsFor(letter, example: example);
        } else {
          final path = example ? null : await catalog.reviewedPathFor(letter);
          recordings = [
            if (path != null) AlphabetRecording(path, teacher: true),
          ];
        }
        if (!_current(generation)) return;
        await _attempt(generation, letter, example, recordings, 0);
      } catch (error) {
        _configured = false;
        _failed(generation, error);
      }
    });
    return _queue;
  }

  Future<void> _attempt(
    int generation,
    AlphabetLetter letter,
    bool example,
    List<AlphabetRecording> recordings,
    int index,
  ) async {
    if (!_current(generation)) return;
    _watchdog?.cancel();
    _watchdog = Timer(const Duration(seconds: 20), () {
      if (!_current(generation)) return;
      unawaited(
        stop().then((_) {
          if (!_disposed && generation + 1 == _generation) {
            _failed(
              _generation,
              const PlaybackFailure('audio', 'playback-timeout'),
            );
          }
        }),
      );
    });
    if (index >= recordings.length) {
      if (allowTtsFallback) {
        await _speak(generation, letter, example);
      } else {
        _failed(
          generation,
          const PlaybackFailure('audio', 'local-audio-unavailable'),
        );
      }
      return;
    }
    final recording = recordings[index];
    source = recording.teacher
        ? AlphabetAudioSource.local
        : AlphabetAudioSource.bundled;
    _update(AlphabetAudioState.loading);
    var fallingBack = false;
    void fallback([Object? cause]) {
      if (!_current(generation) || fallingBack) return;
      fallingBack = true;
      final failure =
          cause ??
          (_local is PlaybackDiagnostics
              ? (_local as PlaybackDiagnostics).lastFailure
              : null);
      if (failure != null) failures.add(playbackErrorCode(failure));
      _local.onError = null;
      _local.onStart = null;
      _local.onComplete = null;
      _queue = _queue.then((_) async {
        try {
          await _local.stop();
          await _attempt(generation, letter, example, recordings, index + 1);
        } catch (error) {
          _failed(generation, error);
        }
      });
    }

    _local.onStart = () {
      if (_current(generation) && !fallingBack) {
        _update(AlphabetAudioState.playing);
      }
    };
    _local.onComplete = () {
      if (_current(generation) && !fallingBack) {
        _update(AlphabetAudioState.idle);
      }
    };
    _local.onError = fallback;
    try {
      if (_local is VersionedAlphabetPlayer && recording.revision != null) {
        (_local as VersionedAlphabetPlayer).setAssetRevision(
          recording.path,
          recording.revision!,
        );
      }
      await _local.play(recording.path);
    } catch (error) {
      if (fallingBack || !_current(generation)) return;
      fallingBack = true;
      failures.add(playbackErrorCode(error));
      await _local.stop();
      await _attempt(generation, letter, example, recordings, index + 1);
    }
  }

  Future<void> stop() {
    ++_generation;
    _detach();
    _update(AlphabetAudioState.idle);
    final cancellation = _stopPlayers();
    _queue = _queue.then((_) async {
      try {
        await cancellation;
      } catch (_) {
        /* The platform may already have closed playback. */
      }
      if (_disposed) _local.dispose();
    });
    return _queue;
  }

  @override
  void dispose() {
    LearningAudioFocus.unregister(this);
    if (_disposed) return;
    unawaited(stop());
    _disposed = true;
    super.dispose();
  }
}
