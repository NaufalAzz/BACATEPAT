import '../../core/theme/theme_palette.dart';
import '../../core/audio/audio_focus.dart';

import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/theme/app_tokens.dart';
import '../../app/learning_route_observer.dart';
import 'question_speech_engine.dart';
import 'audio/playback_failure.dart';

export 'question_speech_engine.dart';

class QuestionAudioButton extends StatefulWidget {
  const QuestionAudioButton({
    required this.text,
    super.key,
    this.engine,
    this.kind = QuestionSpeechKind.instruction,
    this.prominent = false,
  });

  final String text;
  final QuestionSpeechEngine? engine;
  final QuestionSpeechKind kind;
  final bool prominent;

  @override
  State<QuestionAudioButton> createState() => _QuestionAudioButtonState();
}

class _QuestionAudioButtonState extends State<QuestionAudioButton>
    with WidgetsBindingObserver, RouteAware {
  late QuestionSpeechEngine _engine =
      widget.engine ?? createQuestionSpeechEngine();
  ModalRoute<void>? _route;
  String? _error;
  Timer? _watchdog;
  Future<void> _operations = Future.value();
  bool _isPlaying = false;
  bool _isUnavailable = false;
  bool _isStarting = false;
  bool _isConfigured = false;
  bool _hasPlayed = false;
  bool _disposed = false;
  int _requestId = 0;

  @override
  void initState() {
    super.initState();
    LearningAudioFocus.register(this, () async {
      unawaited(_stop());
      await _engine.stop();
    });
    WidgetsBinding.instance.addObserver(this);
    _bindEngine();
  }

  void _bindEngine([int? requestId]) {
    final generation = requestId ?? _requestId;
    _engine.onStart = () {
      if (_isCurrent(generation)) _markPlaying();
    };
    _engine.onComplete = () {
      if (_isCurrent(generation)) _markStopped();
    };
    _engine.onError = () {
      if (!_isCurrent(generation)) return;
      final failure = _engine is PlaybackDiagnostics
          ? (_engine as PlaybackDiagnostics).lastFailure
          : null;
      _markError(failure?.code ?? 'synthesis-failed');
    };
  }

  @override
  void didUpdateWidget(covariant QuestionAudioButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.text != widget.text ||
        oldWidget.kind != widget.kind ||
        oldWidget.engine != widget.engine) {
      unawaited(_stop());
      if (oldWidget.engine != widget.engine) {
        _engine.onStart = null;
        _engine.onComplete = null;
        _engine.onError = null;
        _engine = widget.engine ?? createQuestionSpeechEngine();
        _isConfigured = false;
        _bindEngine();
      }
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of<void>(context);
    if (_route != route) {
      learningRouteObserver.unsubscribe(this);
      _route = route;
      if (route != null) learningRouteObserver.subscribe(this, route);
    }
  }

  @override
  void didPushNext() => unawaited(_stop());
  @override
  void didPop() => unawaited(_stop());
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) unawaited(_stop());
  }

  void _markError(String code) {
    if (_disposed || !mounted) return;
    _watchdog?.cancel();
    LearningAudioFocus.setActive(this, false);
    setState(() {
      _isStarting = false;
      _isPlaying = false;
      _isUnavailable = true;
      _error = code;
    });
  }

  @override
  void dispose() {
    LearningAudioFocus.unregister(this);
    WidgetsBinding.instance.removeObserver(this);
    learningRouteObserver.unsubscribe(this);
    _watchdog?.cancel();
    _disposed = true;
    _requestId++;
    _engine.onStart = null;
    _engine.onComplete = null;
    _engine.onError = null;
    unawaited(_stopQuietly());
    super.dispose();
  }

  void _markPlaying() {
    if (_disposed || !mounted) return;
    LearningAudioFocus.setActive(this, true);
    setState(() {
      _isStarting = false;
      _isPlaying = true;
      _hasPlayed = true;
    });
  }

  void _markStopped() {
    _watchdog?.cancel();
    LearningAudioFocus.setActive(this, false);
    if (_disposed || !mounted) return;
    setState(() {
      _isStarting = false;
      _isPlaying = false;
    });
  }

  Future<void> _toggle() async {
    if (_isPlaying || _isStarting) {
      await _stop();
      return;
    }

    final requestId = ++_requestId;
    setState(() {
      _isStarting = true;
      _isUnavailable = false;
      _error = null;
    });
    _operations = _operations.then((_) async {
      try {
        await LearningAudioFocus.claim(this);
        if (!_isCurrent(requestId)) return;
        final supported = await _engine.supportsIndonesian();
        if (!_isCurrent(requestId)) return;
        if (!supported) {
          setState(() {
            _isStarting = false;
            _isUnavailable = true;
            _error = 'voice-unavailable';
          });
          return;
        }
        if (!_isConfigured) {
          await _engine.configure();
          if (!_isCurrent(requestId)) return;
          _isConfigured = true;
        }
        await _engine.stop();
        if (!_isCurrent(requestId)) return;
        _bindEngine(requestId);
        _watchdog = Timer(const Duration(seconds: 45), () {
          if (_isCurrent(requestId)) {
            unawaited(_engine.stop());
            _markError('playback-timeout');
          }
        });
        await _engine.speak(_spokenText(widget.text), kind: widget.kind);
      } catch (error) {
        if (_isCurrent(requestId)) _markError(playbackErrorCode(error));
      }
    });
    await _operations;
  }

  Future<void> _stop() async {
    _requestId++;
    LearningAudioFocus.setActive(this, false);
    _watchdog?.cancel();
    final engine = _engine;
    final cancellation = engine.stop().catchError((Object _) {});
    if (mounted) {
      setState(() {
        _isStarting = false;
        _isPlaying = false;
      });
    }
    _operations = _operations.then((_) async {
      await cancellation;
    });
    await _operations;
  }

  Future<void> _stopQuietly() async {
    try {
      await _engine.stop();
    } catch (_) {
      // A platform may not expose text-to-speech in the current environment.
    }
  }

  bool _isCurrent(int requestId) =>
      !_disposed && mounted && requestId == _requestId;

  String _spokenText(String text) => text
      .replaceAll(RegExp(r'_{2,}'), ' bagian yang kosong ')
      .replaceAll('…', ' bagian yang kosong ')
      .replaceAll('...', ' bagian yang kosong ')
      .replaceAllMapped(RegExp(r'\s+([.,!?])'), (match) => match.group(1)!)
      .replaceAll(RegExp(r' {2,}'), ' ')
      .trim();

  @override
  Widget build(BuildContext context) {
    final active = _isPlaying || _isStarting;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.prominent)
          Center(
            child: Semantics(
              button: true,
              label: active ? 'Hentikan audio soal' : 'Putar bunyi soal',
              child: Material(
                color: ThemePalette.of(context)
                    .fill(ThemePalette.of(context).primary),
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(54),
                  topRight: Radius.circular(54),
                  bottomLeft: Radius.circular(16),
                  bottomRight: Radius.circular(16),
                ),
                child: InkWell(
                  key: const ValueKey('question-audio-button'),
                  onTap: _toggle,
                  borderRadius: BorderRadius.circular(24),
                  child: Container(
                    width: 136,
                    constraints: const BoxConstraints(minHeight: 112),
                    padding: const EdgeInsets.symmetric(vertical: 20),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (_isStarting)
                          SizedBox(
                            width: 26,
                            height: 26,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: ThemePalette.of(context).tone(0xFFFFFFFF),
                            ),
                          )
                        else
                          Icon(
                            active
                                ? Icons.stop_rounded
                                : Icons.volume_up_outlined,
                            color: ThemePalette.of(context).tone(0xFFFFFFFF),
                            size: 30,
                          ),
                        const SizedBox(height: 10),
                        Text(
                          active
                              ? 'Hentikan'
                              : _hasPlayed
                              ? 'Putar lagi'
                              : 'Putar bunyi',
                          style: TextStyle(
                            color: ThemePalette.of(context).tone(0xFFFFFFFF),
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          )
        else
          Material(
            color: ThemePalette.of(context).fill(ThemePalette.of(context).sky),
            borderRadius: BorderRadius.circular(AppTokens.radiusLarge),
            child: InkWell(
              key: const ValueKey('question-audio-button'),
              onTap: _toggle,
              borderRadius: BorderRadius.circular(AppTokens.radiusLarge),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppTokens.space16,
                  vertical: AppTokens.space12,
                ),
                child: Row(
                  children: [
                    SizedBox(
                      width: 24,
                      height: 24,
                      child: _isStarting
                          ? CircularProgressIndicator(
                              strokeWidth: 2,
                              color: ThemePalette.of(context).secondary,
                            )
                          : Icon(
                              _isPlaying
                                  ? Icons.stop_rounded
                                  : Icons.play_arrow_rounded,
                              size: 24,
                              color: ThemePalette.of(context).secondary,
                            ),
                    ),
                    const SizedBox(width: AppTokens.space12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _isStarting
                                ? 'Menyiapkan suara…'
                                : _isPlaying
                                ? 'Sedang dibacakan'
                                : _hasPlayed
                                ? 'Ulangi audio'
                                : 'Dengarkan dulu',
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: ThemePalette.of(context).text,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            active
                                ? 'Ketuk untuk berhenti'
                                : 'Ketuk untuk mendengar soal',
                            style: TextStyle(
                              fontSize: 11.5,
                              color: ThemePalette.of(context).mutedText,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        if (_isUnavailable)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              _error == 'voice-unavailable'
                  ? 'Suara bahasa Indonesia tidak tersedia.'
                  : 'Audio gagal diputar (${_error ?? 'unknown'}). Ketuk untuk mencoba lagi.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                color: ThemePalette.of(context).mutedText,
              ),
            ),
          ),
      ],
    );
  }
}
