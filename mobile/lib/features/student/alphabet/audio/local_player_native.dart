import 'package:flutter/services.dart';

import '../../audio/playback_failure.dart';
import '../../../../core/audio/audio_preferences.dart';
import 'local_alphabet_player.dart';

LocalAlphabetPlayer createLocalAlphabetPlayer() => _NativePlayer();

class _NativePlayer implements LocalAlphabetPlayer, PlaybackDiagnostics {
  _NativePlayer() {
    AudioPreferences.instance.addListener(_applyPreferences);
  }
  Map<String, double> get _settings => {
    'volume': AudioPreferences.instance.effectiveVolume,
    'speed': AudioPreferences.instance.speed,
  };
  Future<void> _applyPreferences() async {
    if (identical(_owner, this)) {
      try {
        await _channel.invokeMethod<void>('settings', _settings);
      } on PlatformException catch (error) {
        lastFailure = PlaybackFailure('media', error.code);
        onError?.call();
      } on MissingPluginException {
        /* No native player on unsupported targets. */
      }
    }
  }

  @override
  PlaybackFailure? lastFailure;
  static const _channel = MethodChannel('bacatepat/alphabet_audio');
  static _NativePlayer? _owner;
  int _request = 0;
  @override
  VoidCallback? onStart;
  @override
  VoidCallback? onComplete;
  @override
  VoidCallback? onError;

  @override
  Future<void> play(String assetPath) async {
    final loadingRequest = ++_request;
    await AudioPreferences.instance.load();
    if (loadingRequest != _request) return;
    await _owner?.stop();
    _owner = this;
    lastFailure = null;
    final request = ++_request;
    _channel.setMethodCallHandler((call) async {
      final arguments = call.arguments;
      final eventRequest = arguments is Map ? arguments['request'] : arguments;
      if (eventRequest != request) return;
      switch (call.method) {
        case 'started':
          onStart?.call();
        case 'completed':
          onComplete?.call();
        case 'failed':
          lastFailure = PlaybackFailure(
            'media',
            arguments is Map ? arguments['code'].toString() : 'playback-failed',
          );
          onError?.call();
      }
    });
    await _channel.invokeMethod<void>('play', {
      ..._settings,
      'asset': assetPath,
      'request': request,
    });
  }

  @override
  Future<void> stop() async {
    ++_request;
    if (_owner != null && !identical(_owner, this)) return;
    try {
      await _channel.invokeMethod<void>('stop');
    } on MissingPluginException {
      /* Unsupported platforms keep the TTS fallback. */
    }
  }

  @override
  void dispose() {
    ++_request;
    AudioPreferences.instance.removeListener(_applyPreferences);
    if (identical(_owner, this)) {
      _channel.setMethodCallHandler(null);
      _owner = null;
    }
  }
}
