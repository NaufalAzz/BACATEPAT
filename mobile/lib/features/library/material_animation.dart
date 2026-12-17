import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/learning_route_observer.dart';
import '../../core/api/learning_session.dart';
import '../../core/audio/audio_focus.dart';
import '../../core/audio/audio_preferences.dart';

class MaterialAnimation extends StatefulWidget {
  const MaterialAnimation({super.key, required this.block, this.materialId});
  final Map<String, dynamic> block;
  final int? materialId;
  @override
  State<MaterialAnimation> createState() => _MaterialAnimationState();
}

class _MaterialAnimationState extends State<MaterialAnimation>
    with RouteAware, WidgetsBindingObserver {
  static final active = <_MaterialAnimationState>{};
  final audio = AudioPlayer();
  Timer? timer;
  ModalRoute<void>? route;
  OverlayEntry? overlay;
  LocalHistoryEntry? history;
  int index = 0, audioTicket = 0;
  bool playing = false;
  bool audioLoading = false;
  String audioError = '';
  Duration remaining = Duration.zero;
  DateTime? deadline;
  List<dynamic> get steps =>
      widget.block['steps'] is List ? widget.block['steps'] as List : const [];
  String get illustration {
    for (var i = index; i >= 0; i--) {
      final value = (steps[i] as Map)['illustration'];
      if (value is String && value.isNotEmpty) return value;
    }
    return '';
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    LearningAudioFocus.register(this, () async {
      stop();
      await audio.stop();
    });
    audio.onPlayerComplete.listen(
      (_) => LearningAudioFocus.setActive(this, false),
    );
    AudioPreferences.instance.addListener(updateAudio);
  }

  void refresh() {
    if (mounted) setState(() {});
    overlay?.markNeedsBuild();
  }

  void updateAudio() {
    unawaited(audio.setVolume(AudioPreferences.instance.effectiveVolume));
    unawaited(audio.setPlaybackRate(AudioPreferences.instance.speed));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final next = ModalRoute.of(context);
    if (route != next) {
      learningRouteObserver.unsubscribe(this);
      route = next;
      if (next != null) learningRouteObserver.subscribe(this, next);
    }
  }

  @override
  void didPushNext() => stop();
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) stop();
  }

  void closeExpanded() {
    final item = overlay;
    if (item == null) return;
    overlay = null;
    item.remove();
    item.dispose();
    final entry = history;
    history = null;
    entry?.remove();
    refresh();
  }

  void toggleExpanded() {
    if (overlay != null) {
      closeExpanded();
      return;
    }
    overlay = OverlayEntry(
      builder: (overlayContext) => Material(
        color: Theme.of(context).colorScheme.scrim.withValues(alpha: .88),
        child: SafeArea(
          child: CallbackShortcuts(
            bindings: {
              const SingleActivator(LogicalKeyboardKey.escape): closeExpanded,
            },
            child: Focus(
              autofocus: true,
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 960),
                    child: _panel(context, true),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    Overlay.of(context).insert(overlay!);
    history = LocalHistoryEntry(
      onRemove: () {
        history = null;
        if (overlay != null) closeExpanded();
      },
    );
    route?.addLocalHistoryEntry(history!);
    refresh();
  }

  void stop() {
    LearningAudioFocus.setActive(this, false);
    timer?.cancel();
    timer = null;
    remaining = Duration.zero;
    deadline = null;
    active.remove(this);
    audioTicket++;
    unawaited(audio.stop());
    playing = false;
    closeExpanded();
    refresh();
  }

  Future<void> playStepAudio() async {
    final ticket = ++audioTicket;
    audioLoading = true;
    final step = steps[index] is Map
        ? Map<String, dynamic>.from(steps[index] as Map)
        : <String, dynamic>{};
    final path = step['audio_path'];
    final validAsset =
        path is String &&
        RegExp(r'^assets/audio/alphabet/(letters|words)/[a-z]\.mp3$')
            .hasMatch(path);
    final reference = step['audio_ref'];
    final validReference =
        reference is Map &&
        reference['provider'] == 'supertonic-3' &&
        reference['hash'] is String &&
        RegExp(r'^[a-f0-9]{64}$').hasMatch(reference['hash'] as String) &&
        widget.materialId != null &&
        LearningSession.enabled;
    if (!validAsset && !validReference) {
      LearningAudioFocus.setActive(this, false);
      audioLoading = false;
      await audio.stop();
      return;
    }
    try {
      await LearningAudioFocus.claim(this);
      if (ticket != audioTicket || !mounted) return;
      await audio.stop();
      if (ticket != audioTicket || !mounted) return;
      if (validReference) {
        final hash = (reference['hash'] as String);
        final route =
            'learning-audio/material/${widget.materialId}/animation?ref=$hash';
        final state = await LearningSession.api.request(route);
        if (ticket != audioTicket || !mounted) return;
        final data = state['data'];
        if (data is Map &&
            data['status'] == 'ready' &&
            data['version'] == hash) {
          final bytes = await LearningSession.api.download(
            '$route&file=1&version=$hash',
          );
          if (ticket != audioTicket || !mounted) return;
          if (bytes.isEmpty) throw const FormatException('Audio kosong.');
          await audio.play(
            BytesSource(bytes, mimeType: 'audio/mpeg'),
            volume: AudioPreferences.instance.effectiveVolume,
          );
        } else if (validAsset) {
          audioError = 'Audio daring belum tersedia; memakai audio lokal.';
          await audio.play(
            AssetSource(path.replaceFirst('assets/', '')),
            volume: AudioPreferences.instance.effectiveVolume,
          );
        } else {
          LearningAudioFocus.setActive(this, false);
          audioError = data is Map && data['status'] == 'pending'
              ? 'Audio langkah sedang disiapkan. Kamu tetap bisa membaca.'
              : 'Audio langkah belum tersedia. Kamu tetap bisa membaca.';
          refresh();
          return;
        }
      } else {
        await audio.play(
          AssetSource(path.replaceFirst('assets/', '')),
          volume: AudioPreferences.instance.effectiveVolume,
        );
      }
      LearningAudioFocus.setActive(this, true);
      if (ticket != audioTicket || !mounted) return;
      await audio.setPlaybackRate(AudioPreferences.instance.speed);
      if (audioError.isNotEmpty) {
        audioError = '';
        refresh();
      }
    } catch (_) {
      if (ticket != audioTicket || !mounted) return;
      if (validAsset) {
        try {
          await audio.stop();
          await audio.play(
            AssetSource(path.replaceFirst('assets/', '')),
            volume: AudioPreferences.instance.effectiveVolume,
          );
          LearningAudioFocus.setActive(this, true);
          audioError = 'Audio daring belum dapat dimuat; memakai audio lokal.';
        } catch (_) {
          LearningAudioFocus.setActive(this, false);
          audioError =
              'Audio langkah belum dapat diputar. Lanjutkan membaca teksnya.';
        }
      } else {
        LearningAudioFocus.setActive(this, false);
        audioError =
            'Audio langkah belum dapat diputar. Lanjutkan membaca teksnya.';
      }
      refresh();
    } finally {
      if (ticket == audioTicket) audioLoading = false;
    }
  }

  Duration get interval => Duration(
    milliseconds: (2600 / AudioPreferences.instance.speed).round().clamp(
      1200,
      5200,
    ),
  );
  void schedule([Duration? delay]) {
    if (!playing) return;
    timer?.cancel();
    final duration = delay ?? interval;
    remaining = duration;
    deadline = DateTime.now().add(duration);
    timer = Timer(duration, () {
      timer = null;
      if (!mounted) return;
      if (audioLoading || audio.state == PlayerState.playing) {
        schedule(const Duration(milliseconds: 300));
        return;
      }
      if (index >= steps.length - 1) {
        playing = false;
        remaining = Duration.zero;
        active.remove(this);
        audioTicket++;
        unawaited(audio.stop());
        refresh();
        return;
      }
      index++;
      refresh();
      unawaited(playStepAudio());
      schedule();
    });
  }

  void togglePlay() {
    if (playing) {
      remaining = deadline?.difference(DateTime.now()) ?? Duration.zero;
      if (remaining.isNegative) remaining = Duration.zero;
      timer?.cancel();
      timer = null;
      playing = false;
      audioTicket++;
      unawaited(audio.pause());
      LearningAudioFocus.setActive(this, false);
      refresh();
      return;
    }
    for (final other in active.toList()) {
      if (other != this) other.stop();
    }
    active.add(this);
    playing = true;
    refresh();
    if (remaining == Duration.zero) {
      unawaited(playStepAudio());
    } else if (audio.state == PlayerState.paused) {
      LearningAudioFocus.setActive(this, true);
      unawaited(audio.resume());
    }
    schedule(
      remaining == Duration.zero
          ? const Duration(milliseconds: 850)
          : remaining,
    );
  }

  void advance(int value) {
    timer?.cancel();
    timer = null;
    remaining = Duration.zero;
    playing = false;
    active.remove(this);
    audioTicket++;
    index = value.clamp(0, steps.length - 1);
    refresh();
    unawaited(playStepAudio());
  }

  @override
  void dispose() {
    timer?.cancel();
    overlay?.remove();
    overlay?.dispose();
    overlay = null;
    history?.remove();
    active.remove(this);
    unawaited(audio.dispose());
    LearningAudioFocus.unregister(this);
    AudioPreferences.instance.removeListener(updateAudio);
    learningRouteObserver.unsubscribe(this);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Widget _illustration(ColorScheme colors) {
    if (illustration == 'apel') {
      return SizedBox(
        width: 76,
        height: 76,
        child: Image.asset(
          'assets/images/reference/apple.png',
          fit: BoxFit.contain,
        ),
      );
    }
    if (illustration == 'ikan') {
      return SizedBox(
        width: 76,
        height: 76,
        child: CustomPaint(
          key: const Key('fish-illustration'),
          painter: _FishPainter(colors.primary),
        ),
      );
    }
    final icon = _art[illustration];
    return icon == null
        ? const SizedBox.shrink()
        : Icon(icon, color: colors.primary, size: 64);
  }

  Widget _panel(BuildContext context, bool expanded) {
    final colors = Theme.of(context).colorScheme,
        step = Map<String, dynamic>.from(steps[index] as Map),
        parts = List<String>.from(step['parts'] as List? ?? const []),
        focus = (step['focus'] as num?)?.toInt() ?? 0;
    return Container(
      margin: expanded
          ? EdgeInsets.zero
          : const EdgeInsets.symmetric(vertical: 18),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        border: Border.all(color: colors.outlineVariant),
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(28),
          topRight: Radius.circular(44),
          bottomLeft: Radius.circular(26),
          bottomRight: Radius.circular(18),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Animasi Pembelajaran',
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      color: colors.primary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    '${widget.block['keterangan'] ?? widget.block['animation_type'] ?? ''}',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ],
              ),
              TextButton.icon(
                onPressed: toggleExpanded,
                icon: Icon(
                  expanded ? Icons.close_fullscreen : Icons.open_in_full,
                ),
                label: Text(expanded ? 'Perkecil' : 'Perbesar'),
              ),
            ],
          ),
          const SizedBox(height: 14),
          AnimatedContainer(
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : const Duration(milliseconds: 240),
            constraints: BoxConstraints(minHeight: expanded ? 340 : 175),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(20),
                topRight: Radius.circular(34),
                bottomLeft: Radius.circular(20),
                bottomRight: Radius.circular(26),
              ),
            ),
            child: Center(
              child: Wrap(
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (illustration.isNotEmpty)
                    SizedBox(
                      width: double.infinity,
                      child: Center(child: _illustration(colors)),
                    ),
                  for (var i = 0; i < parts.length; i++) ...[
                    AnimatedScale(
                      scale: playing && i == focus ? 1.08 : 1,
                      duration: MediaQuery.disableAnimationsOf(context)
                          ? Duration.zero
                          : const Duration(milliseconds: 220),
                      child: Container(
                        constraints: const BoxConstraints(
                          minWidth: 48,
                          minHeight: 62,
                        ),
                        alignment: Alignment.center,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: i == focus
                              ? colors.primary
                              : colors.primaryContainer,
                          borderRadius: const BorderRadius.only(
                            topLeft: Radius.circular(16),
                            topRight: Radius.circular(25),
                            bottomLeft: Radius.circular(16),
                            bottomRight: Radius.circular(20),
                          ),
                        ),
                        child: Text(
                          parts[i],
                          style: Theme.of(context).textTheme.headlineMedium
                              ?.copyWith(
                                color: i == focus
                                    ? colors.onPrimary
                                    : colors.onPrimaryContainer,
                                fontWeight: FontWeight.w800,
                              ),
                        ),
                      ),
                    ),
                    if (i < parts.length - 1)
                      Icon(
                        Icons.arrow_forward_rounded,
                        color: colors.primary,
                        size: 20,
                      ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            '${step['caption'] ?? ''}',
            style: Theme.of(context).textTheme.bodyLarge,
          ),
          if (step['audio_ref'] is Map &&
              (step['audio_ref'] as Map)['provider'] == 'supertonic-3')
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                'Audio dihasilkan menggunakan teknologi AI. Supertonic 3 · OpenRAIL-M.',
                style: Theme.of(context).textTheme.labelSmall
                    ?.copyWith(color: colors.onSurfaceVariant),
              ),
            ),
          if (audioError.isNotEmpty)
            Text(audioError, style: TextStyle(color: colors.error)),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              IconButton.outlined(
                onPressed: index == 0 ? null : () => advance(index - 1),
                tooltip: 'Langkah sebelumnya',
                icon: const Icon(Icons.arrow_back_rounded),
              ),
              FilledButton.icon(
                onPressed: togglePlay,
                icon: Icon(
                  playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                ),
                label: Text(playing ? 'Jeda' : 'Putar'),
              ),
              IconButton.outlined(
                onPressed: index == steps.length - 1
                    ? null
                    : () => advance(index + 1),
                tooltip: 'Langkah berikutnya',
                icon: const Icon(Icons.arrow_forward_rounded),
              ),
              TextButton.icon(
                onPressed: () => advance(0),
                icon: const Icon(Icons.replay_rounded),
                label: const Text('Ulangi'),
              ),
              Text('Langkah ${index + 1} dari ${steps.length}'),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (steps.isEmpty) return const SizedBox.shrink();
    return overlay == null
        ? _panel(context, false)
        : const SizedBox(height: 260);
  }
}

class _FishPainter extends CustomPainter {
  const _FishPainter(this.color);
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 28, size.height / 28);
    final pen = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final body = Path()
      ..moveTo(4, 14)
      ..cubicTo(9, 6, 19, 6, 24, 14)
      ..cubicTo(19, 22, 9, 22, 4, 14)
      ..moveTo(7, 14)
      ..lineTo(3, 10)
      ..lineTo(3, 18)
      ..close();
    canvas.drawPath(body, pen);
    canvas.drawCircle(const Offset(18, 12), 1, pen);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _FishPainter oldDelegate) =>
      oldDelegate.color != color;
}

const _art = <String, IconData>{
  'buku': Icons.menu_book_rounded,
  'bola': Icons.sports_soccer_rounded,
  'pensil': Icons.edit_rounded,
  'sapu': Icons.cleaning_services_rounded,
  'mata': Icons.visibility_rounded,
  'pintu': Icons.door_front_door_rounded,
};
