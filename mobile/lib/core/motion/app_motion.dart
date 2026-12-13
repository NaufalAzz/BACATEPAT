import 'package:flutter/material.dart';

abstract final class AppMotion {
  static const quick = Duration(milliseconds: 130);
  static const standard = Duration(milliseconds: 220);
  static const entrance = Duration(milliseconds: 300);
  static const curve = Curves.easeOutCubic;

  static Duration duration(BuildContext context, Duration value) =>
      MediaQuery.disableAnimationsOf(context) ? Duration.zero : value;

  static Widget loading(BuildContext context, {bool linear = false}) {
    if (MediaQuery.disableAnimationsOf(context)) {
      return linear
          ? Container(height: 3, color: Theme.of(context).colorScheme.primary)
          : Icon(
              Icons.hourglass_empty_rounded,
              size: 28,
              color: Theme.of(context).colorScheme.primary,
            );
    }
    return linear
        ? const LinearProgressIndicator(minHeight: 3)
        : const CircularProgressIndicator();
  }
}

class MotionPress extends StatefulWidget {
  const MotionPress({required this.child, this.enabled = true, super.key});
  final Widget child;
  final bool enabled;

  @override
  State<MotionPress> createState() => _MotionPressState();
}

class _MotionPressState extends State<MotionPress> {
  bool pressed = false;

  void update(bool value) {
    if (pressed != value && mounted) setState(() => pressed = value);
  }

  @override
  Widget build(BuildContext context) => Listener(
    onPointerDown: widget.enabled ? (_) => update(true) : null,
    onPointerUp: (_) => update(false),
    onPointerCancel: (_) => update(false),
    child: AnimatedScale(
      scale: pressed && !MediaQuery.disableAnimationsOf(context) ? .975 : 1,
      duration: AppMotion.duration(context, AppMotion.quick),
      curve: AppMotion.curve,
      child: widget.child,
    ),
  );
}

class AppPageTransitions extends PageTransitionsBuilder {
  const AppPageTransitions();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (route.isFirst || MediaQuery.disableAnimationsOf(context)) return child;
    final curved = animation.drive(CurveTween(curve: AppMotion.curve));
    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(.045, 0),
          end: Offset.zero,
        ).animate(curved),
        child: child,
      ),
    );
  }
}
