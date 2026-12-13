import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../audio/audio_focus.dart';
import '../audio/audio_preferences.dart';
import 'feedback_preferences.dart';

enum FeedbackCue {
  click,
  select,
  correct,
  incorrect,
  material,
  exercise,
  achievement,
  save,
  notification,
  error,
  recordStart,
  recordStop,
}

bool feedbackAllowed(
  FeedbackCue cue,
  FeedbackPreferences prefs, {
  required bool foreground,
  required bool recording,
  required bool educationalAudio,
  required bool globalMute,
}) {
  if (!foreground ||
      recording ||
      educationalAudio ||
      globalMute ||
      !prefs.enabled ||
      prefs.volume == 0) {
    return false;
  }
  return switch (cue) {
    FeedbackCue.click ||
    FeedbackCue.select ||
    FeedbackCue.recordStart ||
    FeedbackCue.recordStop => prefs.interaction,
    FeedbackCue.correct || FeedbackCue.incorrect => prefs.exercise,
    FeedbackCue.material ||
    FeedbackCue.exercise ||
    FeedbackCue.achievement => prefs.celebration,
    _ => prefs.notification,
  };
}

class MobileFeedback with WidgetsBindingObserver {
  MobileFeedback({FeedbackPreferences? preferences, AudioPlayer? player})
    : preferences = preferences ?? FeedbackPreferences.instance,
      _player = player ?? AudioPlayer() {
    WidgetsBinding.instance.addObserver(this);
    LearningAudioFocus.beforeClaim = stop;
    this.preferences.addListener(_settingsChanged);
    AudioPreferences.instance.addListener(_settingsChanged);
    _player.onPlayerComplete.listen((_) {
      _playing = false;
      _currentCue = null;
    });
  }
  static final instance = MobileFeedback();
  final FeedbackPreferences preferences;
  final AudioPlayer _player;
  final _last = <FeedbackCue, DateTime>{};
  FeedbackCue? _currentCue;
  DateTime? _lastHaptic;
  bool _recording = false, _foreground = true, _playing = false;
  int _serial = 0;

  bool get recording => _recording;
  void _settingsChanged() {
    if (!preferences.enabled ||
        preferences.volume == 0 ||
        AudioPreferences.instance.muted) {
      unawaited(stop());
    } else if (_playing) {
      unawaited(
        _player.setVolume(preferences.volume).catchError((Object _) {}),
      );
    }
  }

  void setRecording(bool value) {
    _recording = value;
    if (value) unawaited(stop());
  }

  Future<bool> play(
    FeedbackCue cue, {
    bool preview = false,
    bool awaitEnd = false,
  }) async {
    await preferences.load();
    if (!feedbackAllowed(
      cue,
      preferences,
      foreground: _foreground,
      recording: _recording,
      educationalAudio: LearningAudioFocus.decorativeBlocked,
      globalMute: AudioPreferences.instance.muted,
    )) {
      return false;
    }
    final now = DateTime.now();
    if (!preview &&
        now.difference(_last[cue] ?? DateTime(2000)).inMilliseconds < 220) {
      return false;
    }
    if (_playing &&
        _currentCue != null &&
        _priority(cue) < _priority(_currentCue!)) {
      return false;
    }
    _last[cue] = now;
    final serial = ++_serial;
    try {
      await _player.stop();
    } catch (_) {
      _playing = false;
      return false;
    }
    if (serial != _serial ||
        _recording ||
        LearningAudioFocus.decorativeBlocked) {
      return false;
    }
    try {
      _playing = true;
      _currentCue = cue;
      await _player.play(
        AssetSource('audio/sfx/${cue.name}.wav'),
        volume: preferences.volume,
      );
      if (awaitEnd) {
        await _player.onPlayerComplete.first.timeout(
          const Duration(milliseconds: 950),
          onTimeout: () async {
            await stop();
          },
        );
      }
      return true;
    } catch (_) {
      _playing = false;
      _currentCue = null;
      return false;
    }
  }

  int _priority(FeedbackCue cue) => switch (cue) {
    FeedbackCue.click => 1,
    FeedbackCue.select => 2,
    FeedbackCue.recordStart || FeedbackCue.recordStop => 4,
    FeedbackCue.incorrect || FeedbackCue.correct => 5,
    FeedbackCue.material ||
    FeedbackCue.exercise ||
    FeedbackCue.achievement => 8,
    _ => 6,
  };

  Future<void> emit(
    FeedbackCue cue, {
    bool preview = false,
    bool awaitEnd = false,
  }) async {
    if (!_foreground || _recording || LearningAudioFocus.decorativeBlocked) {
      return;
    }
    final now = DateTime.now();
    if (preferences.haptic &&
        now.difference(_lastHaptic ?? DateTime(2000)).inMilliseconds >= 180) {
      _lastHaptic = now;
      try {
        switch (cue) {
          case FeedbackCue.select:
            await HapticFeedback.selectionClick();
          case FeedbackCue.material:
          case FeedbackCue.exercise:
          case FeedbackCue.correct:
            await HapticFeedback.mediumImpact();
          case FeedbackCue.incorrect:
          case FeedbackCue.error:
            await HapticFeedback.lightImpact();
          default:
            await HapticFeedback.lightImpact();
        }
      } catch (_) {
        /* Haptics are optional on web and unsupported devices. */
      }
    }
    await play(cue, preview: preview, awaitEnd: awaitEnd);
  }

  Future<void> previewHaptic() async {
    if (!_recording && _foreground && preferences.haptic) {
      try {
        await HapticFeedback.selectionClick();
      } catch (_) {}
    }
  }

  Future<void> stop() async {
    _serial++;
    _playing = false;
    _currentCue = null;
    try {
      await _player.stop();
    } catch (_) {}
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    if (!_foreground) unawaited(stop());
  }

  Future<void> dispose() async {
    WidgetsBinding.instance.removeObserver(this);
    preferences.removeListener(_settingsChanged);
    AudioPreferences.instance.removeListener(_settingsChanged);
    if (LearningAudioFocus.beforeClaim == stop) {
      LearningAudioFocus.beforeClaim = null;
    }
    await stop();
    await _player.dispose();
  }
}
