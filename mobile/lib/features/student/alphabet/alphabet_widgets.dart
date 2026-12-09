import '../../../core/theme/theme_palette.dart';

import 'dart:math' as math;

import 'package:flutter/material.dart';

abstract final class AlphabetColors {
  static const pastels = [
    Color(0xFFE5F1E7),
    Color(0xFFFBE6DA),
    Color(0xFFE5EFF5),
    Color(0xFFFAEDC8),
  ];
  static Color forLetter(String id) =>
      pastels[(id.codeUnitAt(0) - 97) % pastels.length];
  static const border = Color(0xFF728B80);
}

class AlphabetButton extends StatefulWidget {
  const AlphabetButton({
    required this.onPressed,
    required this.child,
    this.selected = false,
    this.label,
    this.color = Colors.white,
    this.tile = false,
    this.compact = false,
    super.key,
  });
  final VoidCallback? onPressed;
  final Widget child;
  final bool selected;
  final String? label;
  final Color color;
  final bool tile;
  final bool compact;

  @override
  State<AlphabetButton> createState() => _AlphabetButtonState();
}

class _AlphabetButtonState extends State<AlphabetButton> {
  final _states = WidgetStatesController();
  bool _framePending = false;
  @override
  void initState() {
    super.initState();
    _states.addListener(_refreshFeedback);
  }

  void _refreshFeedback() {
    if (_framePending) return;
    _framePending = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _framePending = false;
      if (mounted) setState(() {});
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  @override
  void dispose() {
    _states.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduced = MediaQuery.disableAnimationsOf(context);
    return Semantics(
      selected: widget.selected,
      label: widget.label,
      excludeSemantics: widget.label != null,
      button: true,
      enabled: widget.onPressed != null,
      onTap: widget.label == null ? null : widget.onPressed,
      child: Builder(
        builder: (context) {
          final pressed = _states.value.contains(WidgetState.pressed);
          final hovered = _states.value.contains(WidgetState.hovered);
          return AnimatedScale(
            scale: reduced
                ? 1
                : pressed
                ? .96
                : hovered
                ? 1.025
                : 1,
            duration: reduced
                ? Duration.zero
                : const Duration(milliseconds: 160),
            curve: Curves.easeOutBack,
            child: OutlinedButton(
              statesController: _states,
              onPressed: widget.onPressed,
              style: ButtonStyle(
                animationDuration: reduced
                    ? Duration.zero
                    : const Duration(milliseconds: 160),
                minimumSize: const WidgetStatePropertyAll(Size(48, 52)),
                textStyle: WidgetStatePropertyAll(
                  TextStyle(
                    fontFamily: 'Arimo',
                    fontSize: widget.compact ? 14 : 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                padding: WidgetStatePropertyAll(
                  EdgeInsets.symmetric(
                    horizontal: widget.tile
                        ? 6
                        : widget.compact
                        ? 10
                        : 16,
                    vertical: 12,
                  ),
                ),
                shape: WidgetStatePropertyAll(
                  RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(widget.tile ? 20 : 12),
                  ),
                ),
                backgroundColor: WidgetStateProperty.resolveWith(
                  (states) => states.contains(WidgetState.disabled)
                      ? ThemePalette.of(context).fillTone(0xFFFCFBF4)
                      : widget.selected
                      ? ThemePalette.of(context)
                            .fill(ThemePalette.of(context).primary)
                      : ThemePalette.of(context).fill(widget.color),
                ),
                foregroundColor: WidgetStateProperty.resolveWith(
                  (states) => states.contains(WidgetState.disabled)
                      ? ThemePalette.of(context).tone(0xFF9AAEAA)
                      : widget.selected
                      ? ThemePalette.of(context).tone(0xFFFFFFFF)
                      : ThemePalette.of(context).text,
                ),
                side: WidgetStateProperty.resolveWith(
                  (states) => BorderSide(
                    color: states.contains(WidgetState.disabled)
                        ? ThemePalette.of(context).tone(0xFFE8ECE7)
                        : states.contains(WidgetState.focused)
                        ? ThemePalette.of(context).text
                        : widget.selected
                        ? ThemePalette.of(context).primary
                        : ThemePalette.of(context)
                              .resolve(AlphabetColors.border),
                    width: states.contains(WidgetState.focused)
                        ? 4
                        : widget.selected
                        ? 1
                        : 1,
                  ),
                ),
                overlayColor: WidgetStateProperty.resolveWith(
                  (states) => states.contains(WidgetState.pressed)
                      ? ThemePalette.of(context).accent.withValues(alpha: .25)
                      : states.contains(WidgetState.hovered)
                      ? ThemePalette.of(context).primary.withValues(alpha: .08)
                      : null,
                ),
              ),
              child: widget.child,
            ),
          );
        },
      ),
    );
  }
}

class AlphabetEntrance extends StatelessWidget {
  const AlphabetEntrance({required this.child, this.order = 0, super.key});
  final Widget child;
  final int order;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    final delay = math.min(order, 7) * .065;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 650),
      curve: Interval(delay, 1, curve: Curves.easeOutCubic),
      builder: (context, value, child) => Opacity(
        opacity: value,
        child: Transform.translate(
          offset: Offset(0, 12 * (1 - value)),
          child: child,
        ),
      ),
      child: child,
    );
  }
}

class AlphabetAudioWave extends StatefulWidget {
  const AlphabetAudioWave({required this.playing, super.key});
  final bool playing;
  @override
  State<AlphabetAudioWave> createState() => _AlphabetAudioWaveState();
}

class _AlphabetAudioWaveState extends State<AlphabetAudioWave>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animation = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 600),
  );
  void _sync() {
    if (widget.playing && !MediaQuery.disableAnimationsOf(context)) {
      if (!_animation.isAnimating) _animation.repeat(reverse: true);
    } else {
      _animation.stop();
      _animation.value = 0;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(covariant AlphabetAudioWave oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  @override
  void dispose() {
    _animation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox(
      width: 36,
      height: 24,
      child: AnimatedBuilder(
        animation: _animation,
        builder: (context, _) => Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: List.generate(
            5,
            (index) => Container(
              width: 4,
              height: widget.playing
                  ? 7 +
                        16 *
                            (index.isEven
                                ? _animation.value
                                : 1 - _animation.value)
                  : 4,
              decoration: BoxDecoration(
                color: ThemePalette.of(context)
                    .fill(ThemePalette.of(context).primary),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
