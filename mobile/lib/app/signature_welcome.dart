import '../core/theme/theme_palette.dart';

import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/theme/app_tokens.dart';
import 'learning_route_observer.dart';

class SignatureWelcome extends StatefulWidget {
  const SignatureWelcome({super.key, required this.destination});
  final Widget Function(BuildContext, GlobalKey, bool) destination;
  static bool hasPlayed = false;
  @override
  State<SignatureWelcome> createState() => _SignatureWelcomeState();
}

class _SignatureWelcomeState extends State<SignatureWelcome>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver, RouteAware {
  final _anchor = GlobalKey();
  final _stage = GlobalKey();
  late final AnimationController _motion;
  late bool _finished;
  bool _started = false, _quiet = false;
  ModalRoute<void>? _route;
  ImageStream? _stream;
  ImageStreamListener? _listener;
  ui.Image? _logo;
  Rect? _target;
  Timer? _deadline;

  @override
  void initState() {
    super.initState();
    _finished = SignatureWelcome.hasPlayed;
    SignatureWelcome.hasPlayed = true;
    _motion =
        AnimationController(
          vsync: this,
          duration: const Duration(milliseconds: 4800),
          animationBehavior: AnimationBehavior.preserve,
        )..addStatusListener((status) {
          if (status == AnimationStatus.completed) _finish();
        });
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of<void>(context);
    if (route != _route) {
      learningRouteObserver.unsubscribe(this);
      _route = route;
      if (route != null) learningRouteObserver.subscribe(this, route);
    }
    final quiet = MediaQuery.disableAnimationsOf(context);
    if (_started && quiet != _quiet && !_finished) {
      _motion.stop();
      WidgetsBinding.instance.addPostFrameCallback((_) => _finish());
    }
    _quiet = quiet;
    WidgetsBinding.instance.addPostFrameCallback((_) => _measure());
    if (!_started && !_finished) {
      _started = true;
      if (_quiet) _motion.duration = const Duration(milliseconds: 650);
      _stream = const AssetImage('assets/images/reference/brand-student.png')
          .resolve(createLocalImageConfiguration(context));
      _listener = ImageStreamListener(
        (info, synchronous) {
          if (mounted && !_finished) {
            _logo?.dispose();
            _logo = info.image.clone();
          }
          info.dispose();
        },
        onError: (Object error, StackTrace? stack) {
          WidgetsBinding.instance.addPostFrameCallback((_) => _finish());
        },
      );
      _stream!.addListener(_listener!);
      _motion.forward();
      _deadline = Timer(const Duration(seconds: 5), _finish);
    }
  }

  void _measure() {
    if (!mounted || _finished) return;
    final anchor = _anchor.currentContext?.findRenderObject();
    final stage = _stage.currentContext?.findRenderObject();
    if (anchor is RenderBox && stage is RenderBox && anchor.hasSize) {
      final fitted = applyBoxFit(
        BoxFit.contain,
        const Size(346, 98),
        anchor.size,
      );
      final local = Alignment.center.inscribe(
        fitted.destination,
        Offset.zero & anchor.size,
      );
      _target = local.shift(anchor.localToGlobal(Offset.zero, ancestor: stage));
    }
  }

  void _finish() {
    if (!mounted || _finished) return;
    _motion.stop();
    _deadline?.cancel();
    if (_listener != null) _stream?.removeListener(_listener!);
    _listener = null;
    setState(() => _finished = true);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) _finish();
  }

  @override
  void didPushNext() => _finish();
  @override
  void dispose() {
    _deadline?.cancel();
    if (_listener != null) _stream?.removeListener(_listener!);
    _logo?.dispose();
    _motion.dispose();
    learningRouteObserver.unsubscribe(this);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(
    key: _stage,
    fit: StackFit.expand,
    children: [
      // Keep the destination's scroll position and state through the handoff.
      ExcludeFocus(
        excluding: !_finished,
        child: IgnorePointer(
          ignoring: !_finished,
          child: ExcludeSemantics(
            excluding: !_finished,
            child: widget.destination(context, _anchor, !_finished),
          ),
        ),
      ),
      if (!_finished)
        AnimatedBuilder(
          animation: _motion,
          builder: (context, _) => Semantics(
            label: 'Selamat datang di BACATEPAT. Setiap huruf, sebuah awal.',
            scopesRoute: true,
            explicitChildNodes: true,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Positioned.fill(
                  child: ExcludeSemantics(
                    child: RepaintBoundary(
                      child: CustomPaint(
                        key: const ValueKey('signature-welcome'),
                        painter: _JourneyPainter(
                          _motion.value,
                          _logo,
                          _target,
                          _quiet,
                          MediaQuery.paddingOf(context),
                          ThemePalette.of(context),
                        ),
                      ),
                    ),
                  ),
                ),
                SafeArea(
                  minimum: const EdgeInsets.all(24),
                  child: Align(
                    alignment: Alignment.bottomRight,
                    child: Material(
                      color: Colors.transparent,
                      child: CallbackShortcuts(
                        bindings: {
                          const SingleActivator(LogicalKeyboardKey.escape):
                              _finish,
                        },
                        child: _WelcomeSkipButton(onPressed: _finish),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
    ],
  );
}

class _WelcomeSkipButton extends StatefulWidget {
  const _WelcomeSkipButton({required this.onPressed});
  final VoidCallback onPressed;
  @override
  State<_WelcomeSkipButton> createState() => _WelcomeSkipButtonState();
}

class _WelcomeSkipButtonState extends State<_WelcomeSkipButton> {
  final _states = WidgetStatesController();
  @override
  void dispose() {
    _states.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = ThemePalette.of(context);
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 160);
    return ValueListenableBuilder<Set<WidgetState>>(
      valueListenable: _states,
      builder: (context, states, _) {
        final focus = states.contains(WidgetState.focused);
        final hover = states.contains(WidgetState.hovered);
        final pressed = states.contains(WidgetState.pressed);
        return AnimatedScale(
          scale: pressed ? .97 : 1,
          duration: duration,
          child: OutlinedButton(
            key: const ValueKey('signature-skip'),
            statesController: _states,
            autofocus: true,
            onPressed: widget.onPressed,
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(108, 48),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
              shape: const StadiumBorder(),
              backgroundColor: hover ? palette.mint : palette.surface,
              foregroundColor: palette.primary,
              side: BorderSide(
                color: focus || hover ? palette.primary : palette.outline,
                width: focus ? 2 : 1,
              ),
              overlayColor: palette.primary.withValues(alpha: .08),
              animationDuration: duration,
              textStyle: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Lewati'),
                const SizedBox(width: 10),
                AnimatedSlide(
                  offset: hover || focus ? const Offset(.11, 0) : Offset.zero,
                  duration: duration,
                  curve: Curves.easeOut,
                  child: const Icon(Icons.arrow_forward_rounded, size: 18),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

double _mix(double a, double b, double t) => a + (b - a) * t;
double _phase(double t, double start, double end) {
  final x = ((t - start) / (end - start)).clamp(0.0, 1.0);
  return x * x * x * (x * (x * 6 - 15) + 10);
}

double _bezier(double a, double b, double c, double d, double t) {
  final s = 1 - t;
  return s * s * s * a + 3 * s * s * t * b + 3 * s * t * t * c + t * t * t * d;
}

class _JourneyPainter extends CustomPainter {
  _JourneyPainter(
    this.t,
    this.logo,
    this.target,
    this.quiet,
    this.safeArea,
    this.palette,
  );
  final ThemePalette palette;
  final double t;
  final ui.Image? logo;
  final Rect? target;
  final bool quiet;
  final EdgeInsets safeArea;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final unit = math
        .min(w / 390, (h - safeArea.vertical) / 650)
        .clamp(.3, 1.25);
    final cx = w / 2, cy = safeArea.top + (h - safeArea.vertical) * .44;
    final fold = _phase(t, .34, .59),
        opening = _phase(t, .59, .75),
        landing = _phase(t, .77, 1);
    final hero = math.min(346.0, w - 48),
        mark = _mix(132 * unit, hero * 88 / 346, opening);
    final ox = cx - mark / 2 - opening * (hero - mark) / 2,
        oy = cy - mark * 49 / 88;
    final ow = _mix(mark * 346 / 88, hero, opening);
    final end =
        target ?? Rect.fromLTWH(24, safeArea.top + 32, 174, 174 * 98 / 346);
    final lx = _bezier(ox, ox, end.left, end.left, landing);
    final ly = _bezier(oy, oy - 55 * unit, end.top, end.top, landing);
    final lw = _mix(ow, end.width, landing), lh = lw * 98 / 346;
    final background = Path()..addRect(Offset.zero & size);
    final aperture = quiet ? 0.0 : _phase(t, .79, .985);
    if (aperture > 0) {
      final windows = Path();
      for (var side = 0; side < 2; side++) {
        final x = _mix(
          lx + lw * (side == 1 ? 48 : 24) / 346,
          side == 1 ? w / 2 - 2 : -2,
          aperture,
        );
        final y = _mix(ly + lw * 27 / 346, -2, aperture);
        final rw = _mix(lw * 16 / 346, w / 2 + 4, aperture),
            rh = _mix(lw * 35 / 346, h + 4, aperture);
        windows.addRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(x, y, rw, rh),
            Radius.circular(math.min(rw / 2, 28 * (1 - aperture))),
          ),
        );
      }
      canvas.drawPath(
        Path.combine(PathOperation.difference, background, windows),
        Paint()..color = palette.background,
      );
    } else {
      canvas.drawPath(background, Paint()..color = palette.background);
    }
    if (quiet) {
      _image(
        canvas,
        Rect.fromLTWH(
          (w - hero) / 2,
          cy - hero * 49 / 346,
          hero,
          hero * 98 / 346,
        ),
      );
      return;
    }
    if (t < .59) {
      canvas.save();
      canvas.translate(cx, cy);
      canvas.scale(unit);
      final plate = _phase(t, .43, .59), scale = 132 / 88;
      if (plate > 0) {
        canvas.save();
        canvas.scale(scale);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(-44 * plate, -49 * plate, 88 * plate, 98 * plate),
            Radius.circular(28 * plate),
          ),
          Paint()..color = AppTokens.accent,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(-44 * plate, -49 * plate, 88 * plate, 88 * plate),
            Radius.circular(28 * plate),
          ),
          Paint()..color = const Color(0xff187164),
        );
        canvas.restore();
      }
      const pairs = [-127.0, -63.0, 16.0, 80.0], fontSize = 108.0;
      for (var i = 0; i < 4; i++) {
        final arrive = _phase(t, i * .018, .23 + i * .018),
            side = i < 2 ? -1.0 : 1.0,
            slot = i % 2;
        final sx = pairs[i] + side * 35, sy = i < 2 ? -155.0 : 125.0;
        final x = _bezier(
          sx,
          sx - side * 90,
          pairs[i] - side * 24,
          pairs[i],
          arrive,
        );
        final y = _bezier(sy, sy - side * 70, -32, 0, arrive);
        final sink = _phase(t, .37 + slot * .018, .57 + slot * .018);
        canvas.save();
        canvas.translate(_mix(x, side * 18, fold), _mix(y, 8, fold));
        canvas.rotate(
          (1 - arrive) * side * (slot == 1 ? .24 : -.24) + fold * side * .12,
        );
        canvas.scale(_mix(1.16, 1, arrive) * (1 - .78 * fold));
        canvas.clipRect(
          Rect.fromLTWH(
            -20,
            -fontSize * 1.3,
            fontSize * 1.1,
            fontSize * 1.6 * (1 - sink),
          ),
        );
        final text = TextPainter(
          text: TextSpan(
            text: 'baca'[i],
            style: TextStyle(
              fontFamily: 'Arimo',
              fontSize: fontSize,
              fontWeight: FontWeight.w700,
              color: palette.primaryDark,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        final baseline = text.computeDistanceToActualBaseline(
          TextBaseline.alphabetic,
        );
        text.paint(canvas, Offset(0, fontSize * .32 - baseline));
        text.dispose();
        canvas.restore();
      }
      for (var side = 0; side < 2; side++) {
        final left = side == 1 ? 14.0 : -128.0,
            right = left + 129,
            base = 53.0,
            s = 132 / 88;
        final ax = (side == 1 ? 20 : -20) * s, bx = (side == 1 ? 4 : -4) * s;
        final outer = side == 1 ? right : left,
            inner = side == 1 ? left : right;
        double p(double a, double b) => _mix(a, b, fold);
        final path = Path()
          ..moveTo(p(outer, ax), p(base, -22 * s))
          ..quadraticBezierTo(
            p((left + right) / 2, ax),
            p(base, -16 * s),
            p(inner, bx),
            p(base, -16 * s),
          )
          ..lineTo(p(inner, bx), p(base + 3, 13 * s))
          ..quadraticBezierTo(
            p(outer, ax),
            p(base + 3, 13 * s),
            p(outer, ax),
            p(base, -2 * s),
          )
          ..close();
        final color = Color.lerp(
          AppTokens.primary,
          palette.background,
          _phase(t, .44, .56),
        )!;
        canvas.drawPath(
          path,
          Paint()..color = color.withValues(alpha: _phase(t, .1, .22)),
        );
      }
      final seed = _phase(t, .49, .59);
      canvas.drawCircle(
        const Offset(0, 28.5),
        6.5 * seed,
        Paint()..color = AppTokens.accent,
      );
      canvas.restore();
    }
    if (t >= .59) {
      canvas.save();
      canvas.clipRect(
        Rect.fromLTWH(lx, ly, lw * _mix(88, 346, opening) / 346, lh),
      );
      _image(canvas, Rect.fromLTWH(lx, ly, lw, lh));
      canvas.restore();
    }
    final caption = _phase(t, .68, .74) * (1 - _phase(t, .78, .85));
    if (caption > 0) {
      final text = TextPainter(
        text: TextSpan(
          text: 'Setiap huruf, sebuah awal.',
          style: TextStyle(
            fontFamily: 'Arimo',
            fontSize: 18,
            color: palette.primaryDark.withValues(alpha: caption),
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: w - 48);
      text.paint(canvas, Offset((w - text.width) / 2, cy + 72 * unit));
      text.dispose();
    }
  }

  void _image(Canvas canvas, Rect rect) {
    if (logo == null) return;
    canvas.drawImageRect(
      logo!,
      Rect.fromLTWH(0, 0, logo!.width.toDouble(), logo!.height.toDouble()),
      rect,
      Paint()..filterQuality = FilterQuality.high,
    );
  }

  @override
  bool shouldRepaint(_JourneyPainter old) =>
      t != old.t ||
      logo != old.logo ||
      target != old.target ||
      quiet != old.quiet ||
      safeArea != old.safeArea;
}
