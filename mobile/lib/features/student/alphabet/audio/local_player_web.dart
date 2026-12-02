import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:flutter/foundation.dart';

import '../../audio/playback_failure.dart';
import 'local_alphabet_player.dart';

@JS('Audio')
extension type _Audio._(JSObject _) implements JSObject {
  external factory _Audio(String src);
  external JSPromise<JSAny?> play();
  external void pause();
  external set src(String value);
  external set onplaying(JSFunction? callback);
  external set onended(JSFunction? callback);
  external set onerror(JSFunction? callback);
  external set preload(String value);
  external _MediaError? get error;
  external void load();
}

extension type _MediaError._(JSObject _) implements JSObject {
  external int get code;
  external String get message;
}

LocalAlphabetPlayer createLocalAlphabetPlayer() => WebAlphabetPlayer();

class WebAlphabetPlayer
    implements
        LocalAlphabetPlayer,
        PlaybackDiagnostics,
        PreloadingAlphabetPlayer {
  WebAlphabetPlayer({Uri? baseUri}) : _baseUri = baseUri ?? Uri.base;
  final Uri _baseUri;
  _Audio? _audio;
  String? _activePath;
  final _preloaded = <String, _Audio>{};
  static WebAlphabetPlayer? _owner;
  @override
  PlaybackFailure? lastFailure;
  @override
  VoidCallback? onStart;
  @override
  VoidCallback? onComplete;
  @override
  VoidCallback? onError;

  void _release(_Audio audio) {
    audio.onplaying = null;
    audio.onended = null;
    audio.onerror = null;
    audio.pause();
    audio.src = '';
    audio.load();
  }

  @override
  Future<void> preload(Iterable<String> assetPaths) async {
    final wanted = assetPaths.take(3).toSet();
    for (final path in _preloaded.keys.toList()) {
      if (!wanted.contains(path)) {
        _release(_preloaded.remove(path)!);
      }
    }
    for (final path in wanted) {
      if (path == _activePath || _preloaded.containsKey(path)) continue;
      final audio = _Audio(_baseUri.resolve('assets/$path').toString());
      audio.preload = 'auto';
      _preloaded[path] = audio;
      audio.load();
    }
  }

  @override
  Future<void> play(String assetPath) async {
    await stop();
    await _owner?.stop();
    _owner = this;
    lastFailure = null;
    final audio =
        _preloaded.remove(assetPath) ??
        _Audio(_baseUri.resolve('assets/$assetPath').toString());
    _activePath = assetPath;
    _audio = audio;
    audio.onplaying = (() {
      if (_audio == audio) onStart?.call();
    }).toJS;
    audio.onended = (() {
      if (_audio == audio) onComplete?.call();
    }).toJS;
    audio.onerror = (() {
      if (_audio != audio) return;
      lastFailure = PlaybackFailure(
        'media',
        'media-${audio.error?.code ?? 0}',
        audio.error?.message,
      );
      debugPrint('[BacaTepat audio] $lastFailure');
      onError?.call();
    }).toJS;
    try {
      await audio.play().toDart;
    } catch (error) {
      if (_audio != audio) return;
      String code = 'playback-rejected';
      try {
        code =
            (error as JSObject).getProperty<JSString?>('name'.toJS)?.toDart ??
            code;
      } catch (_) {
        /* A Dart transport exception has no DOMException name. */
      }
      lastFailure ??= PlaybackFailure('media', code);
      throw lastFailure!;
    }
  }

  @override
  Future<void> stop() async {
    final audio = _audio;
    _audio = null;
    _activePath = null;
    if (_owner == this) _owner = null;
    if (audio == null) return;
    _release(audio);
  }

  @override
  void dispose() {
    stop();
    for (final audio in _preloaded.values) {
      _release(audio);
    }
    _preloaded.clear();
  }
}
