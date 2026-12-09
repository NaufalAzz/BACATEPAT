import 'package:flutter/material.dart';

import '../theme/theme_preferences.dart';
import '../theme/theme_palette.dart';

class ThemeToggle extends StatelessWidget {
  const ThemeToggle({super.key});
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: ThemePreferences.instance,
    builder: (context, _) => IconButton(
      tooltip: ThemePreferences.instance.dark
          ? 'Gunakan mode terang'
          : 'Gunakan mode gelap',
      isSelected: ThemePreferences.instance.dark,
      onPressed: ThemePreferences.instance.toggle,
      icon: const Icon(Icons.dark_mode_outlined, size: 22),
      selectedIcon: const Icon(Icons.light_mode_outlined, size: 22),
      style: IconButton.styleFrom(
        minimumSize: const Size(44, 44),
        foregroundColor: ThemePalette.of(context).primary,
        backgroundColor: ThemePalette.of(context)
            .fill(ThemePalette.of(context).surface),
        side: BorderSide(color: ThemePalette.of(context).outline),
      ),
    ),
  );
}

class ThemeRoleObserver extends NavigatorObserver {
  void _update(Route<dynamic>? route) {
    final name = route?.settings.name;
    if (name == null || !name.startsWith('/')) return;
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => ThemePreferences.instance.setTeacher(name.startsWith('/guru')),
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
