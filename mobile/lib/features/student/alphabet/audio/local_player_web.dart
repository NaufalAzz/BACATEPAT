import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:flutter/foundation.dart';

import '../../audio/playback_failure.dart';
import '../../../../core/audio/audio_preferences.dart';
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
  external set playbackRate(double value);
  external set defaultPlaybackRate(double value);
  external set volume(double value);
  external void removeAttribute(String name);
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
        VersionedAlphabetPlayer,
        PreloadingAlphabetPlayer {
  WebAlphabetPlayer({Uri? baseUri}) : _baseUri = baseUri ?? Uri.base {
    AudioPreferences.instance.addListener(_applyPreferences);
  }
  void _applyPreferences() {
    _audio?.volume = AudioPreferences.instance.effectiveVolume;
    _audio?.defaultPlaybackRate = AudioPreferences.instance.speed;
    _audio?.playbackRate = AudioPreferences.instance.speed;
  }

  final Uri _baseUri;
  _Audio? _audio;
  String? _activePath;
  final _preloaded = <String, _Audio>{};
  static WebAlphabetPlayer? _owner;
  static int _playSerial = 0;
  int _request = 0;
  bool _disposed = false;
  final _revisions = <String, String>{};
  Uri? lastPlayedUri;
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
    audio.removeAttribute('src');
    audio.load();
  }

  @override
  void setAssetRevision(String assetPath, String sha256) {
    if (_disposed) return;
    if (!RegExp(r'^[a-f0-9]{64}$').hasMatch(sha256)) {
      throw ArgumentError.value(sha256, 'sha256', 'Expected a SHA-256 digest');
    }
    if (_revisions[assetPath] == sha256) return;
    _revisions[assetPath] = sha256;
    final cached = _preloaded.remove(assetPath);
    if (cached != null) _release(cached);
  }

  Uri _uri(String assetPath) {
    final uri = _baseUri.resolve('assets/$assetPath');
    final revision = _revisions[assetPath];
    return revision == null
        ? uri
        : uri.replace(queryParameters: {'v': revision});
  }

  @override
  Future<void> preload(Iterable<String> assetPaths) async {
    if (_disposed) return;
    final wanted = assetPaths.take(3).toSet();
    for (final path in _preloaded.keys.toList()) {
      if (!wanted.contains(path)) {
        _release(_preloaded.remove(path)!);
      }
    }
    for (final path in wanted) {
      if (path == _activePath || _preloaded.containsKey(path)) continue;
      final audio = _Audio(_uri(path).toString());
      audio.preload = 'auto';
      _preloaded[path] = audio;
      audio.load();
    }
  }

  @override
  Future<void> play(String assetPath) async {
    if (_disposed) return;
    final request = ++_request;
    final serial = ++_playSerial;
    _stopCurrent();
    final owner = _owner;
    if (owner != null && !identical(owner, this)) await owner.stop();
    await AudioPreferences.instance.load();
    if (_disposed || request != _request || serial != _playSerial) return;
    _owner = this;
    lastFailure = null;
    lastPlayedUri = _uri(assetPath);
    final audio =
        _preloaded.remove(assetPath) ?? _Audio(lastPlayedUri.toString());
    audio.defaultPlaybackRate = AudioPreferences.instance.speed;
    audio.playbackRate = AudioPreferences.instance.speed;
    audio.volume = AudioPreferences.instance.effectiveVolume;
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
    ++_request;
    _stopCurrent();
  }

  void _stopCurrent() {
    final audio = _audio;
    _audio = null;
    _activePath = null;
    if (_owner == this) _owner = null;
    if (audio == null) return;
    _release(audio);
  }

  @override
  void dispose() {
    AudioPreferences.instance.removeListener(_applyPreferences);
    _disposed = true;
    stop();
    for (final audio in _preloaded.values) {
      _release(audio);
    }
    _preloaded.clear();
  }
}
