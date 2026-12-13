import 'package:flutter/material.dart';

import '../theme/theme_preferences.dart';
import '../theme/theme_palette.dart';
import '../motion/app_motion.dart';
import 'living_world.dart';

class ThemeToggle extends StatelessWidget {
  const ThemeToggle({super.key});
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: ThemePreferences.instance,
    builder: (context, _) => MotionPress(
      child: IconButton(
        tooltip: ThemePreferences.instance.dark
            ? 'Gunakan mode terang'
            : 'Gunakan mode gelap',
        isSelected: ThemePreferences.instance.dark,
        onPressed: ThemePreferences.instance.toggle,
        icon: AnimatedSwitcher(
          duration: AppMotion.duration(
            context,
            const Duration(milliseconds: 450),
          ),
          transitionBuilder: (child, animation) => FadeTransition(
            opacity: animation,
            child: RotationTransition(
              turns: Tween<double>(begin: -.08, end: 0).animate(animation),
              child: child,
            ),
          ),
          child: Icon(
            ThemePreferences.instance.dark
                ? Icons.light_mode_outlined
                : Icons.dark_mode_outlined,
            key: ValueKey(ThemePreferences.instance.dark),
            size: 22,
          ),
        ),
        style: IconButton.styleFrom(
          minimumSize: const Size(44, 44),
          foregroundColor: ThemePalette.of(context).primary,
          backgroundColor: ThemePalette.of(context)
              .fill(ThemePalette.of(context).surface),
          side: BorderSide(color: ThemePalette.of(context).outline),
        ),
      ),
    ),
  );
}

class ThemeRoleObserver extends NavigatorObserver {
  int _revision = 0;
  void _update(Route<dynamic>? route) {
    final name = route?.settings.name;
    if (name == null || !name.startsWith('/')) return;
    final revision = ++_revision;
    WidgetsBinding.instance.addPostFrameCallback(
      (_) {
        if (revision != _revision) return;
        livingWorldRoute.value = name;
        ThemePreferences.instance.setTeacher(name.startsWith('/guru'));
      },
    );
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _update(route);
  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _update(previousRoute);
  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) =>
      _update(newRoute);
}
