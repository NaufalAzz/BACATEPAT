import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

import 'question_speech_config.dart';
import 'audio/playback_failure.dart';
import 'audio/speech_factory_native.dart'
    if (dart.library.js_interop) 'audio/speech_factory_web.dart'
    as platform;
export 'question_speech_config.dart';

QuestionSpeechEngine createQuestionSpeechEngine() =>
    platform.createSpeechEngine();

abstract interface class QuestionSpeechEngine {
  set onStart(VoidCallback? callback);
  set onComplete(VoidCallback? callback);
  set onError(VoidCallback? callback);

  QuestionSpeechVoiceInfo? get selectedVoiceInfo;
  Future<bool> supportsIndonesian();
  Future<void> configure();
  Future<void> speak(
    String text, {
    QuestionSpeechKind kind = QuestionSpeechKind.instruction,
  });
  Future<void> stop();
}

class FlutterTtsQuestionSpeechEngine
    implements QuestionSpeechEngine, PlaybackDiagnostics {
  @override
  PlaybackFailure? lastFailure;

  final FlutterTts _tts = FlutterTts();
  Map<String, String>? _preferredAndroidVoice;
  QuestionSpeechVoiceInfo? _selectedVoiceInfo;
  int _speechRequest = 0;

  @override
  QuestionSpeechVoiceInfo? get selectedVoiceInfo => _selectedVoiceInfo;

  @override
  set onStart(VoidCallback? callback) =>
      _tts.setStartHandler(callback ?? () {});

  @override
  set onComplete(VoidCallback? callback) =>
      _tts.setCompletionHandler(callback ?? () {});

  @override
  set onError(VoidCallback? callback) => _tts.setErrorHandler((error) {
    lastFailure = PlaybackFailure('tts', error.toString());
    debugPrint('[BacaTepat audio] $lastFailure');
    callback?.call();
  });

  @override
  Future<bool> supportsIndonesian() async {
    try {
      if (defaultTargetPlatform == TargetPlatform.android) {
        _preferredAndroidVoice = chooseIndonesianOfflineVoice(
          await _indonesianAndroidVoices(),
        );
        return _preferredAndroidVoice != null;
      }
      final voices = await _tts.getVoices;
      return voices is List &&
          voices.whereType<Map>().any((v) => _isIndonesianLocale(v['locale']));
    } catch (_) {
      if (defaultTargetPlatform == TargetPlatform.android) return false;
      try {
        final languages = await _tts.getLanguages;
        return languages is List && languages.any(_isIndonesianLocale);
      } catch (_) {
        return false;
      }
    }
  }

  bool _isIndonesianLocale(Object? language) {
    final normalized = language.toString().replaceAll('_', '-').toLowerCase();
    return normalized == 'id' || normalized.startsWith('id-');
  }

  @override
  Future<void> configure() async {
    if (defaultTargetPlatform != TargetPlatform.android) {
      final voices = await _tts.getVoices;
      final candidates = (voices is List ? voices.whereType<Map>() : <Map>[])
          .where((v) => _isIndonesianLocale(v['locale']))
          .toList();
      if (candidates.isEmpty) {
        throw const PlaybackFailure('tts', 'voice-unavailable');
      }
      final voice = candidates.first;
      final locale = voice['locale'].toString();
      final name = voice['name'].toString();
      await _tts.setLanguage(locale);
      final result = await _tts.setVoice({'name': name, 'locale': locale});
      if (result == 0) {
        throw const PlaybackFailure('tts', 'voice-selection-failed');
      }
      _selectedVoiceInfo = QuestionSpeechVoiceInfo(
        name: name,
        locale: locale,
        networkRequired: false,
      );
    } else {
      await _tts.setLanguage('id-ID');
    }
    if (defaultTargetPlatform == TargetPlatform.android) {
      final voice = _preferredAndroidVoice;
      if (voice == null) {
        throw StateError('No installed Indonesian voice is available.');
      }
      final selected = await _tts.setVoice({
        'name': voice['name']!,
        'locale': voice['locale']!,
      });
      if (selected == 0) {
        throw StateError(
          'The installed Indonesian voice could not be selected.',
        );
      }
      _selectedVoiceInfo = QuestionSpeechVoiceInfo.fromAndroidMap(voice);
      if (kDebugMode) {
        String? engine;
        try {
          engine = (await _tts.getDefaultEngine)?.toString();
        } catch (_) {
          // Voice identity remains useful when the engine name is unavailable.
        }
        debugPrint(
          '[BacaTepat TTS] setVoice accepted: '
          '${_selectedVoiceInfo!.toDiagnosticString(engine: engine)}',
        );
      }
    }
    await _tts.setPitch(1.0);
    await _tts.setVolume(1.0);
    await _tts.awaitSpeakCompletion(false);
  }

  @override
  Future<void> speak(
    String text, {
    QuestionSpeechKind kind = QuestionSpeechKind.instruction,
  }) async {
    final request = ++_speechRequest;
    final profile = questionSpeechProfileFor(kind);
    await _tts.setSpeechRate(profile.rate);
    if (request != _speechRequest) return;
    await _tts.setPitch(profile.pitch);
    if (request != _speechRequest) return;
    lastFailure = null;
    final result = await _tts.speak(text);
    if (result == 0) throw const PlaybackFailure('tts', 'synthesis-failed');
  }

  @override
  Future<void> stop() async {
    ++_speechRequest;
    await _tts.stop();
  }

  Future<List<Map<String, String>>> _indonesianAndroidVoices() async {
    final voices = await _tts.getVoices;
    if (voices is! List) return const [];
    return voices
        .whereType<Map>()
        .map(
          (voice) => voice.map(
            (key, value) => MapEntry(key.toString(), value.toString()),
          ),
        )
        .where((voice) {
          final locale = voice['locale']?.replaceAll('_', '-').toLowerCase();
          return locale == 'id' || (locale?.startsWith('id-') ?? false);
        })
        .where((voice) => voice['network_required'] == '0')
        .where(
          (voice) =>
              !(voice['features']?.toLowerCase().contains('notinstalled') ??
                  false),
        )
        .toList();
  }
}

@visibleForTesting
Map<String, String>? chooseIndonesianOfflineVoice(
  Iterable<Map<String, String>> voices,
) {
  final candidates = voices.where((voice) {
    final locale = voice['locale']?.replaceAll('_', '-').toLowerCase();
    final features = voice['features']?.toLowerCase() ?? '';
    final isIndonesian = locale == 'id' || (locale?.startsWith('id-') ?? false);
    return isIndonesian &&
        voice['network_required'] == '0' &&
        !features.contains('notinstalled');
  }).toList();
  if (candidates.isEmpty) return null;

  int localeRank(String? locale) =>
      locale?.replaceAll('_', '-').toLowerCase() == 'id-id' ? 1 : 0;
  int qualityRank(String? quality) => switch (quality?.toLowerCase()) {
    'very high' => 4,
    'high' => 3,
    'normal' => 2,
    'low' => 1,
    _ => 0,
  };
  int latencyRank(String? latency) => switch (latency?.toLowerCase()) {
    'very low' => 5,
    'low' => 4,
    'normal' => 3,
    'high' => 2,
    'very high' => 1,
    _ => 0,
  };
  candidates.sort((left, right) {
    final localeDifference =
        localeRank(right['locale']) - localeRank(left['locale']);
    if (localeDifference != 0) return localeDifference;
    final latencyDifference =
        latencyRank(right['latency']) - latencyRank(left['latency']);
    if (latencyDifference != 0) return latencyDifference;
    return qualityRank(right['quality']) - qualityRank(left['quality']);
  });
  return candidates.first;
}
