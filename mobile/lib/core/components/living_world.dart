import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/theme_preferences.dart';
import 'reference_design.dart';

final livingWorldRoute = ValueNotifier<String>('/welcome');

class LivingWorld extends StatefulWidget {
  const LivingWorld({required this.child, super.key});
  final Widget child;

  @override
  State<LivingWorld> createState() => _LivingWorldState();
}

class _LivingWorldState extends State<LivingWorld>
    with WidgetsBindingObserver, SingleTickerProviderStateMixin {
  final ValueNotifier<double> _phase = ValueNotifier(0);
  late final AnimationController _night;
  late bool _targetDark;
  int _elapsedMs = 0;
  Timer? _tick;
  bool _foreground = true;

  @override
  void initState() {
    super.initState();
    _targetDark = ThemePreferences.instance.dark;
    _night = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
      value: _targetDark ? 1 : 0,
    );
    WidgetsBinding.instance.addObserver(this);
    ReadingPreferences.instance.addListener(_syncSettings);
    ThemePreferences.instance.addListener(_syncTheme);
    livingWorldRoute.addListener(_syncMotion);
    WidgetsBinding.instance.addPostFrameCallback((_) => _syncSettings());
  }

  bool get _quiet =>
      livingWorldRoute.value.contains('kerjakan') ||
      livingWorldRoute.value.contains('diagnostik') ||
      livingWorldRoute.value.contains('baca-suara') ||
      livingWorldRoute.value.contains('/materi/');

  bool get _reduceMotion =>
      ReadingPreferences.instance.reducedMotion ||
      WidgetsBinding
          .instance
          .platformDispatcher
          .accessibilityFeatures
          .disableAnimations ||
      MediaQuery.maybeOf(context)?.disableAnimations == true;

  void _syncSettings() {
    _syncMotion();
    _syncTheme();
  }

  void _syncTheme() {
    if (!mounted) return;
    final selected = ThemePreferences.instance.dark;
    final changed = selected != _targetDark;
    _targetDark = selected;
    final target = selected ? 1.0 : 0.0;
    if (_reduceMotion ||
        !_foreground ||
        !ThemePreferences.instance.cinematicTransition) {
      if (_night.value != target) _night.value = target;
    } else if (changed) {
      _night.animateTo(
        target,
        duration: Duration(
          milliseconds: (1100 * (target - _night.value).abs()).round(),
        ),
        curve: Curves.easeInOutCubic,
      );
    }
  }

  void _syncMotion() {
    if (!mounted) return;
    if (_foreground && !_reduceMotion && !_quiet) {
      if (_tick != null) return;
      _tick = Timer.periodic(const Duration(milliseconds: 50), (_) {
        _elapsedMs += 50;
        _phase.value = (_elapsedMs % 9000) / 9000;
      });
    } else {
      _tick?.cancel();
      _tick = null;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    WidgetsBinding.instance.addPostFrameCallback((_) => _syncSettings());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    _syncSettings();
  }

  @override
  void didChangeAccessibilityFeatures() => _syncSettings();

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    ReadingPreferences.instance.removeListener(_syncSettings);
    ThemePreferences.instance.removeListener(_syncTheme);
    livingWorldRoute.removeListener(_syncMotion);
    _tick?.cancel();
    _phase.dispose();
    _night.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<String>(
    valueListenable: livingWorldRoute,
    builder: (context, route, _) {
      final teacher = route.startsWith('/guru');
      final scene = route.contains('/materi/')
          ? 'reader'
          : route.endsWith('/materi')
          ? 'library'
          : route.contains('kerjakan') || route.contains('diagnostik')
          ? 'focus'
          : route.contains('baca-suara')
          ? 'record'
          : route.endsWith('/siswa') || route.endsWith('/beranda')
          ? 'home'
          : route.contains('latihan') || route.contains('kemajuan')
          ? 'learn'
          : 'quiet';
      return Stack(
        children: [
          Positioned.fill(
            child: ExcludeSemantics(
              child: IgnorePointer(
                child: RepaintBoundary(
                  child: AnimatedBuilder(
                    animation: Listenable.merge([_phase, _night]),
                    builder: (context, _) => CustomPaint(
                      painter: _WorldPainter(
                        teacher: teacher,
                        scene: scene,
                        phase: _phase.value,
                        nightMix: _night.value,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          widget.child,
        ],
      );
    },
  );
}

class _WorldPainter extends CustomPainter {
  const _WorldPainter({
    required this.teacher,
    required this.scene,
    required this.phase,
    required this.nightMix,
  });
  final bool teacher;
  final String scene;
  final double phase;
  final double nightMix;

  @override
  void paint(Canvas canvas, Size size) {
    final mix = nightMix.clamp(0.0, 1.0);
    Color themed(
      int studentDay,
      int studentNight,
      int teacherDay,
      int teacherNight,
    ) => Color.lerp(
      Color(teacher ? teacherDay : studentDay),
      Color(teacher ? teacherNight : studentNight),
      mix,
    )!;
    final background = themed(0xFFFBF8F0, 0xFF141C26, 0xFFF5F8FC, 0xFF141C28);
    canvas.drawRect(Offset.zero & size, Paint()..color = background);
    final far = themed(0xFFE6EEE6, 0xFF22343D, 0xFFE9F0F8, 0xFF213247);
    final near = themed(0xFFD5E5D9, 0xFF213830, 0xFFE0EAF4, 0xFF22374D);
    final low = size.height * .72;
    final angle = phase * math.pi * 2;
    final compact = size.width < 500;
    final amplitude = teacher
        ? (compact ? 10.0 : 18.0)
        : scene == 'home'
        ? (compact ? 22.0 : 42.0)
        : scene == 'library'
        ? (compact ? 16.0 : 28.0)
        : (compact ? 14.0 : 24.0);
    final sway = math.sin(angle) * amplitude;
    final nearSway = math.sin(angle + 1.25) * amplitude * .62;
    final farPath = Path()
      ..moveTo(0, low + sway)
      ..cubicTo(
        size.width * .25,
        low - 85 + sway,
        size.width * .41,
        low + 45 - sway,
        size.width * .67,
        low - 18 + sway,
      )
      ..cubicTo(
        size.width * .84,
        low - 75 - sway * .55,
        size.width * .93,
        low - 20 + sway * .6,
        size.width,
        low - 50 + sway * .5,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(farPath, Paint()..color = far);
    final nearPath = Path()
      ..moveTo(0, low + 76 + nearSway)
      ..cubicTo(
        size.width * .24,
        low + 5 + nearSway,
        size.width * .34,
        low + 110 - nearSway * .6,
        size.width * .55,
        low + 60 + nearSway,
      )
      ..cubicTo(
        size.width * .78,
        low - 12 - nearSway * .5,
        size.width * .9,
        low + 67 + nearSway,
        size.width,
        low + 40 - nearSway * .4,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(nearPath, Paint()..color = near);
    if (scene != 'focus' && scene != 'record') {
      final air = themed(0xFFB8D8C9, 0xFF294139, 0xFFADC6D9, 0xFF405C78);
      final quiet = scene == 'reader';
      canvas.drawCircle(
        Offset(-24 + sway, size.height * .29 + nearSway * .4),
        compact ? 75 : 125,
        Paint()
          ..color = air.withValues(
            alpha: quiet
                ? .035
                : teacher
                ? .09
                : scene == 'home'
                ? .17
                : .11,
          ),
      );
      if (size.width > 500 && !quiet) {
        canvas.drawCircle(
          Offset(size.width + 35 - nearSway, size.height * .61 + sway * .3),
          105,
          Paint()..color = air.withValues(alpha: teacher ? .07 : .11),
        );
      }
    }
    if (!teacher) {
      final center = Offset(size.width * .87, size.height * .14);
      final pulse = (math.sin(angle - .5) + 1) * .5;
      final sunVisible = (1 - mix * 2).clamp(0.0, 1.0);
      final moonVisible = ((mix - .25) / .75).clamp(0.0, 1.0);
      final calm = scene == 'reader' || scene == 'focus' || scene == 'record';
      final strength = calm ? .3 : 1.0;
      final radius = compact ? 25.0 : 36.0;
      void celestial(Color color, double visible) {
        if (visible <= 0) return;
        final point = center.translate(0, (1 - visible) * 80);
        canvas.drawCircle(
          point,
          radius + 9 + pulse * 15,
          Paint()
            ..color = color.withValues(
              alpha: (.07 + pulse * .06) * visible * strength,
            ),
        );
        canvas.drawCircle(
          point,
          radius,
          Paint()..color = color.withValues(alpha: .48 * visible * strength),
        );
      }

      celestial(const Color(0xFFF4DFA9), sunVisible);
      celestial(const Color(0xFFD5E2DC), moonVisible);
    }
    if (teacher || scene == 'reader' || scene == 'focus' || scene == 'record') {
      return;
    }
    if (mix > 0) {
      var index = 0;
      for (final star in <Offset>[
        Offset(size.width * .12, size.height * .12),
        Offset(size.width * .28, size.height * .23),
        Offset(size.width * .71, size.height * .18),
      ]) {
        canvas.drawCircle(
          star,
          2.2,
          Paint()
            ..color = const Color(0xFFB5C8C4).withValues(
              alpha:
                  mix * (.22 + .32 * (math.sin(angle + index * 2.1) + 1) / 2),
            ),
        );
        index++;
      }
    }
    if (mix < 1) {
      final cloud = Paint()
        ..color = const Color(0xFFFFFEFA)
            .withValues(alpha: (scene == 'home' ? .3 : .16) * (1 - mix));
      final x =
          (compact ? size.width * .08 : size.width * .24) +
          math.sin(angle) * (compact ? 27 : 54);
      final y = size.height * .18;
      canvas.drawOval(Rect.fromLTWH(x, y, 65, 17), cloud);
      canvas.drawOval(Rect.fromLTWH(x + 14, y - 11, 28, 27), cloud);
      canvas.drawOval(Rect.fromLTWH(x + 34, y - 6, 24, 21), cloud);
    }
    final particle = Color.lerp(
      const Color(0xFF9BBAA8),
      const Color(0xFF7EAAA0),
      mix,
    )!;
    for (var i = 0; i < 3; i++) {
      final drift = math.sin(angle + i * 2.2);
      canvas.drawCircle(
        Offset(
          i == 1
              ? size.width * .91 + drift * 12
              : size.width * (.14 + i * .12) + drift * 15,
          size.height * (.36 + i * .15) - drift * 16,
        ),
        i == 0 ? 3 : 2.3,
        Paint()
          ..color = particle.withValues(alpha: .14 + .13 * (drift + 1) / 2),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _WorldPainter old) =>
      old.phase != phase ||
      old.nightMix != nightMix ||
      old.teacher != teacher ||
      old.scene != scene;
}
