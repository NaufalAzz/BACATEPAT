import '../core/theme/theme_preferences.dart';
import '../core/components/theme_toggle.dart';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import '../core/theme/app_theme.dart';
import 'app_router.dart';
import 'app_session.dart';
import '../core/api/learning_session.dart';
import 'navigation_plan.dart';
import 'learning_route_observer.dart';
import '../core/components/reference_design.dart';
import '../core/components/living_world.dart';

final _themeRoleObserver = ThemeRoleObserver();

class BacaTepatApp extends StatelessWidget {
  const BacaTepatApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([
        ThemePreferences.instance,
        ReadingPreferences.instance,
      ]),
      builder: (context, _) => MaterialApp(
        title: 'BacaTepat',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.forMode(
          false,
          teacher: ThemePreferences.instance.teacher,
        ),
        darkTheme: AppTheme.forMode(
          true,
          teacher: ThemePreferences.instance.teacher,
        ),
        themeMode: ThemePreferences.instance.dark
            ? ThemeMode.dark
            : ThemeMode.light,
        themeAnimationDuration:
            MediaQuery.maybeOf(context)?.disableAnimations == true ||
                WidgetsBinding
                    .instance
                    .platformDispatcher
                    .accessibilityFeatures
                    .disableAnimations ||
                ReadingPreferences.instance.reducedMotion
            ? Duration.zero
            : ThemePreferences.instance.cinematicTransition
            ? const Duration(milliseconds: 1100)
            : const Duration(milliseconds: 160),
        themeAnimationCurve: Curves.easeInOutCubic,
        builder: (context, child) => ListenableBuilder(
          listenable: ReadingPreferences.instance,
          builder: (context, _) {
            final prefs = ReadingPreferences.instance;
            final media = MediaQuery.of(context);
            return MediaQuery(
              data: media.copyWith(
                disableAnimations:
                    media.disableAnimations || prefs.reducedMotion,
                textScaler:
                    AppSession.role == AppRole.teacher &&
                        prefs.teacherLargerText
                    ? TextScaler.linear(media.textScaler.scale(16) / 16 * 1.12)
                    : media.textScaler,
              ),
              child: LivingWorld(child: child!),
            );
          },
        ),
        locale: const Locale('id'),
        supportedLocales: const [Locale('id')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        navigatorKey: AppRouter.navigatorKey,
        navigatorObservers: [learningRouteObserver, _themeRoleObserver],
        onGenerateRoute: AppRouter.onGenerateRoute,
        onGenerateInitialRoutes: (_) => [
          AppRouter.onGenerateRoute(
            RouteSettings(
              name: LearningSession.enabled && AppSession.role != null
                  ? (AppSession.role == AppRole.teacher ? '/guru' : '/siswa')
                  : '/welcome',
            ),
          ),
        ],
        initialRoute: '/welcome',
      ),
    );
  }
}
