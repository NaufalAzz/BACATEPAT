import 'dart:async';
import 'dart:js_interop';

import 'package:flutter/foundation.dart';

import '../question_speech_engine.dart';
import 'playback_failure.dart';

@JS('globalThis.speechSynthesis')
external _Synth? get _synth;

extension type _Synth._(JSObject _) implements JSObject {
  external JSArray<_Voice> getVoices();
  external void addEventListener(String type, JSFunction listener);
  external void removeEventListener(String type, JSFunction listener);
  external void speak(_Utterance utterance);
  external void cancel();
}

extension type _Voice._(JSObject _) implements JSObject {
  external String get lang;
  external String get name;
  external bool get localService;
}

@JS('SpeechSynthesisUtterance')
extension type _Utterance._(JSObject _) implements JSObject {
  external factory _Utterance(String text);
  external set lang(String value);
  external set voice(_Voice value);
  external set rate(double value);
  external set pitch(double value);
  external set onstart(JSFunction? callback);
  external set onend(JSFunction? callback);
  external set onerror(JSFunction? callback);
}

extension type _SpeechError._(JSObject _) implements JSObject {
  external String get error;
}

QuestionSpeechEngine createSpeechEngine() => BrowserQuestionSpeechEngine();

class BrowserQuestionSpeechEngine
    implements QuestionSpeechEngine, PlaybackDiagnostics {
  _Voice? _voice;
  _Utterance? _utterance;
  static BrowserQuestionSpeechEngine? _owner;
  @override
  VoidCallback? onStart;
  @override
  VoidCallback? onComplete;
  @override
  VoidCallback? onError;
  @override
  PlaybackFailure? lastFailure;
  @override
  QuestionSpeechVoiceInfo? get selectedVoiceInfo => _voice == null
      ? null
      : QuestionSpeechVoiceInfo(
          name: _voice!.name,
          locale: _voice!.lang,
          networkRequired: !_voice!.localService,
        );

  _Voice? _findVoice() {
    final voices =
        _synth?.getVoices().toDart.where((voice) {
          final locale = voice.lang.replaceAll('_', '-').toLowerCase();
          return locale == 'id' || locale.startsWith('id-');
        }).toList() ??
        [];
    voices.sort((a, b) => (b.localService ? 1 : 0) - (a.localService ? 1 : 0));
    return voices.isEmpty ? null : voices.first;
  }

  @override
  Future<bool> supportsIndonesian() async {
    final synth = _synth;
    if (synth == null) return false;
    _voice = _findVoice();
    if (_voice != null) return true;
    final ready = Completer<bool>();
    final listener = (() {
      _voice = _findVoice();
      if (_voice != null && !ready.isCompleted) ready.complete(true);
    }).toJS;
    synth.addEventListener('voiceschanged', listener);
    final timer = Timer(const Duration(seconds: 3), () {
      if (!ready.isCompleted) ready.complete(false);
    });
    try {
      _voice = _findVoice();
      if (_voice != null) return true;
      return await ready.future;
    } finally {
      timer.cancel();
      synth.removeEventListener('voiceschanged', listener);
    }
  }

  @override
  Future<void> configure() async {
    _voice = _findVoice();
    if (_voice == null) throw const PlaybackFailure('tts', 'voice-unavailable');
  }

  @override
  Future<void> speak(
    String text, {
    QuestionSpeechKind kind = QuestionSpeechKind.instruction,
  }) async {
    final synth = _synth;
    final voice = _findVoice();
    if (synth == null || voice == null) {
      throw const PlaybackFailure('tts', 'voice-unavailable');
    }
    await _owner?.stop();
    _owner = this;
    _voice = voice;
    lastFailure = null;
    final utterance = _Utterance(text);
    _utterance = utterance;
    utterance.lang = voice.lang;
    utterance.voice = voice;
    // Web Speech uses 1.0 as normal rate, unlike Flutter TTS on Android.
    utterance.rate = questionSpeechProfileFor(kind).rate * 1.7;
    utterance.pitch = questionSpeechProfileFor(kind).pitch;
    utterance.onstart = (() {
      if (_utterance == utterance) onStart?.call();
    }).toJS;
    utterance.onend = (() {
      if (_utterance != utterance) return;
      _detach();
      onComplete?.call();
    }).toJS;
    utterance.onerror = ((_SpeechError event) {
      if (_utterance != utterance) return;
      lastFailure = PlaybackFailure('tts', event.error);
      debugPrint('[BacaTepat audio] $lastFailure');
      _detach();
      onError?.call();
    }).toJS;
    synth.speak(utterance);
  }

  void _detach() {
    _utterance?.onstart = null;
    _utterance?.onend = null;
    _utterance?.onerror = null;
    _utterance = null;
  }

  @override
  Future<void> stop() async {
    _detach();
    if (_owner == this) {
      _owner = null;
      _synth?.cancel();
    }
  }
}
