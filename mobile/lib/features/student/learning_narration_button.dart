import '../../core/theme/theme_palette.dart';

import 'dart:async';
import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';

import '../../app/learning_route_observer.dart';
import '../../core/api/learning_session.dart';
import '../../core/api/bacatepat_api.dart';
import '../../core/audio/audio_focus.dart';
import '../../core/audio/audio_preferences.dart';
import '../../core/theme/app_tokens.dart';

abstract interface class NarrationPlayback {
  Stream<void> get completed;
  Future<void> play(Uint8List bytes);
  Future<void> pause();
  Future<void> resume();
  Future<void> stop();
  Future<void> dispose();
}

class StoredNarrationPlayback implements NarrationPlayback {
  StoredNarrationPlayback() {
    AudioPreferences.instance.addListener(_preferencesChanged);
  }
  final _player = AudioPlayer();
  bool _disposed = false;
  void _preferencesChanged() {
    unawaited(
      _applyPreferences().catchError((Object error) {
        if (!_disposed) {
          debugPrint('Audio settings could not be applied: $error');
        }
      }),
    );
  }

  Future<void> _applyPreferences() async {
    if (_disposed) return;
    await _player.setVolume(AudioPreferences.instance.effectiveVolume);
    if (!_disposed) {
      await _player.setPlaybackRate(AudioPreferences.instance.speed);
    }
  }

  @override
  Stream<void> get completed => _player.onPlayerComplete;
  @override
  Future<void> play(Uint8List bytes) async {
    await AudioPreferences.instance.load();
    await _player.setSource(BytesSource(bytes, mimeType: 'audio/mpeg'));
    await _applyPreferences();
    await _player.resume();
  }

  @override
  Future<void> pause() => _player.pause();
  @override
  Future<void> resume() => _player.resume();
  @override
  Future<void> stop() => _player.stop();
  @override
  Future<void> dispose() {
    _disposed = true;
    AudioPreferences.instance.removeListener(_preferencesChanged);
    return _player.dispose();
  }
}

class LearningNarrationButton extends StatefulWidget {
  const LearningNarrationButton({
    super.key,
    required this.path,
    this.label = 'Dengarkan bacaan',
    this.prominent = false,
    this.wide = false,
    this.compact = false,
    this.autoPlay = false,
    this.api,
    this.playback,
  });
  final String? path;
  final String label;
  final bool prominent;
  final bool wide;
  final bool compact;
  final bool autoPlay;
  final BacaTepatApi? api;
  final NarrationPlayback? playback;

  @override
  State<LearningNarrationButton> createState() =>
      _LearningNarrationButtonState();
}

class _LearningNarrationButtonState extends State<LearningNarrationButton>
    with WidgetsBindingObserver, RouteAware {
  late final NarrationPlayback _player =
      widget.playback ?? StoredNarrationPlayback();
  BacaTepatApi get _api => widget.api ?? LearningSession.api;
  StreamSubscription<void>? _completed;
  Future<void> _operations = Future.value();
  ModalRoute<void>? _route;
  int _serial = 0;
  String _state = 'idle', _message = '';
  bool _loaded = false;
  bool _aiGenerated = false;
  bool _autoStarted = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    LearningAudioFocus.register(this, _stop);
    _completed = _player.completed.listen((_) {
      if (mounted && _state == 'playing' && LearningAudioFocus.owns(this)) {
        LearningAudioFocus.setActive(this, false);
        setState(() {
          _state = 'replay';
          _message = 'Bacaan selesai.';
        });
      }
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted ||
          _autoStarted ||
          !widget.autoPlay ||
          !AudioPreferences.instance.autoReadQuestions ||
          widget.path == null) {
        return;
      }
      _autoStarted = true;
      unawaited(_toggle());
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route != _route) {
      learningRouteObserver.unsubscribe(this);
      _route = route;
      if (route != null) learningRouteObserver.subscribe(this, route);
    }
  }

  @override
  void didUpdateWidget(covariant LearningNarrationButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.path != widget.path) {
      unawaited(_stop());
      _loaded = false;
      _autoStarted = false;
    }
  }

  Future<void> _stop() {
    _serial++;
    LearningAudioFocus.setActive(this, false);
    if (mounted) {
      setState(() {
        _state = 'idle';
        _message = '';
      });
    }
    return _operations = _operations
        .catchError((Object _) {})
        .then((_) => _player.stop())
        .catchError((Object _) {});
  }

  bool _current(int serial) =>
      mounted && serial == _serial && LearningAudioFocus.owns(this);

  Future<void> _toggle({bool replay = false}) async {
    if (_state == 'loading') return;
    if ((!LearningSession.enabled && widget.api == null) ||
        widget.path == null) {
      setState(
        () => _message = 'Audio belum tersedia. Kamu tetap bisa membaca teks.',
      );
      return;
    }
    final serial = ++_serial;
    final wasPlaying = _state == 'playing', wasPaused = _state == 'paused';
    setState(() {
      _state = 'loading';
      _message = 'Memuat audio\u2026';
    });
    try {
      await LearningAudioFocus.claim(this);
      if (!_current(serial)) return;
      if (!replay && wasPlaying) {
        await (_operations = _operations.then((_) => _player.pause()));
        if (_current(serial)) {
          setState(() {
            _state = 'paused';
            _message = 'Audio dijeda.';
          });
          LearningAudioFocus.setActive(this, false);
        }
        return;
      }
      if (wasPaused && !replay && _loaded) {
        await (_operations = _operations.then((_) async {
          if (_current(serial)) await _player.resume();
        }));
      } else {
        final path = widget.path!;
        await (_operations = _operations
            .catchError((Object _) {})
            .then((_) => _player.stop()));
        LearningAudioFocus.setActive(this, false);
        if (!_current(serial)) return;
        final response = await _api.request(path);
        if (!_current(serial)) return;
        final data = response['data'] as Map<String, dynamic>;
        if (data['status'] != 'ready') {
          setState(() {
            _aiGenerated = false;
            _state = data['status'] as String? ?? 'unavailable';
            _message = _state == 'pending'
                ? 'Audio sedang antre. Kamu tetap bisa belajar; periksa kembali nanti.'
                : _state == 'error'
                ? 'Audio gagal disiapkan. Hubungi guru.'
                : 'Audio belum tersedia. Kamu tetap bisa membaca teks.';
          });
          return;
        }
        _aiGenerated = data['provider'] == 'supertonic-3';
        final bytes = await _api.download(
          '$path${path.contains('?') ? '&' : '?'}file=1&version=${Uri.encodeQueryComponent(data['version'] as String)}',
        );
        if (!_current(serial)) return;
        await (_operations = _operations.catchError((Object _) {}).then((
          _,
        ) async {
          if (!_current(serial)) return;
          await _player.stop();
          if (_current(serial)) {
            await _player.play(bytes);
          }
          if (!_current(serial)) await _player.stop();
        }));
        _loaded = true;
      }
      if (_current(serial)) {
        LearningAudioFocus.setActive(this, true);
        setState(() {
          _state = 'playing';
          _message = 'Sedang dibacakan.';
        });
      }
    } catch (_) {
      LearningAudioFocus.setActive(this, false);
      if (_current(serial)) {
        setState(() {
          _state = 'error';
          _message = 'Audio belum dapat dimuat. Coba lagi.';
        });
      }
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

  @override
  void dispose() {
    _serial++;
    WidgetsBinding.instance.removeObserver(this);
    learningRouteObserver.unsubscribe(this);
    LearningAudioFocus.unregister(this);
    unawaited(_completed?.cancel());
    unawaited(
      _operations
          .catchError((Object _) {})
          .then((_) => _player.dispose())
          .catchError((Object _) {}),
    );
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final label = _state == 'playing'
        ? 'Jeda bacaan'
        : _state == 'paused'
        ? 'Lanjutkan bacaan'
        : widget.label;
    if (widget.compact) {
      final control = IconButton(
        tooltip: label,
        onPressed: _state == 'loading'
            ? null
            : () => _toggle(replay: _state == 'replay'),
        style: IconButton.styleFrom(
          minimumSize: const Size(48, 48),
          backgroundColor: ThemePalette.of(context)
              .fill(ThemePalette.of(context).sky),
          foregroundColor: ThemePalette.of(context).secondary,
          side: BorderSide(color: ThemePalette.of(context).outline),
        ),
        icon: _state == 'loading'
            ? const SizedBox(
                width: 19,
                height: 19,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : Icon(
                _state == 'playing'
                    ? Icons.pause_rounded
                    : Icons.volume_up_outlined,
              ),
      );
      if (!_aiGenerated) return control;
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          control,
          Text(
            'Audio dihasilkan menggunakan teknologi AI. Supertonic 3 · OpenRAIL-M.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.labelSmall,
          ),
        ],
      );
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Material(
          color: widget.prominent
              ? ThemePalette.of(context).fill(ThemePalette.of(context).primary)
              : ThemePalette.of(context).fill(ThemePalette.of(context).sky),
          clipBehavior: Clip.antiAlias,
          borderRadius: widget.wide
              ? const BorderRadius.only(
                  topLeft: Radius.circular(24),
                  topRight: Radius.circular(24),
                  bottomRight: Radius.circular(24),
                  bottomLeft: Radius.circular(8),
                )
              : widget.prominent
              ? const BorderRadius.only(
                  topLeft: Radius.circular(54),
                  topRight: Radius.circular(54),
                  bottomLeft: Radius.circular(16),
                  bottomRight: Radius.circular(16),
                )
              : BorderRadius.circular(AppTokens.radiusLarge),
          child: InkWell(
            onTap: _state == 'loading' ? null : _toggle,
            borderRadius: BorderRadius.circular(24),
            child: Semantics(
              button: true,
              label: label,
              child: Container(
                width: widget.wide
                    ? double.infinity
                    : widget.prominent
                    ? 136
                    : null,
                constraints: widget.prominent || widget.wide
                    ? const BoxConstraints(minHeight: 112)
                    : null,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 16,
                ),
                child: Flex(
                  direction: widget.prominent && !widget.wide
                      ? Axis.vertical
                      : Axis.horizontal,
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: widget.wide
                      ? MainAxisAlignment.start
                      : MainAxisAlignment.center,
                  children: [
                    if (_state == 'loading')
                      const SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    else if (widget.wide)
                      Container(
                        width: 54,
                        height: 54,
                        decoration: BoxDecoration(
                          color: ThemePalette.of(context).fillTone(0xFFFFFFFF),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          _state == 'playing'
                              ? Icons.pause_rounded
                              : Icons.volume_up_outlined,
                          color: ThemePalette.of(context).primary,
                          size: 26,
                        ),
                      )
                    else
                      Icon(
                        _state == 'playing'
                            ? Icons.pause
                            : Icons.volume_up_outlined,
                        color: widget.prominent
                            ? ThemePalette.of(context).tone(0xFFFFFFFF)
                            : ThemePalette.of(context).secondary,
                      ),
                    SizedBox(
                      width: widget.prominent && !widget.wide ? 0 : 12,
                      height: widget.prominent && !widget.wide ? 10 : 0,
                    ),
                    if (widget.wide)
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'DENGARKAN',
                              style: TextStyle(
                                color: ThemePalette.of(context)
                                    .tone(0xFFD5EEE6),
                                fontSize: 9,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 1,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              label,
                              style: TextStyle(
                                color: ThemePalette.of(context)
                                    .tone(0xFFFFFFFF),
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _state == 'playing'
                                  ? 'Sedang dibacakan'
                                  : _state == 'loading'
                                  ? 'Memuat audio\u2026'
                                  : _state == 'paused'
                                  ? 'Audio dijeda'
                                  : 'Tekan untuk mendengarkan',
                              style: TextStyle(
                                color: ThemePalette.of(context)
                                    .tone(0xFFD5EEE6),
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      )
                    else
                      Flexible(
                        child: Text(
                          label,
                          textAlign: widget.prominent && !widget.wide
                              ? TextAlign.center
                              : TextAlign.start,
                          style: TextStyle(
                            color: widget.prominent
                                ? ThemePalette.of(context).tone(0xFFFFFFFF)
                                : ThemePalette.of(context).text,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (['playing', 'paused', 'replay'].contains(_state))
          TextButton(
            onPressed: () => _toggle(replay: true),
            child: const Text('Ulangi bacaan'),
          ),
        if (_message.isNotEmpty)
          Semantics(
            liveRegion: true,
            child: Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(_message),
            ),
          ),
        if (_aiGenerated)
          Semantics(
            child: Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                'Audio dihasilkan menggunakan teknologi AI. Supertonic 3 · OpenRAIL-M.',
                style: Theme.of(context).textTheme.labelSmall,
              ),
            ),
          ),
      ],
    );
  }
}
