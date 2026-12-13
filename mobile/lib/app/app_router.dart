import 'package:flutter/material.dart';

import '../core/motion/app_motion.dart';
import '../core/components/reference_design.dart';

import '../core/components/route_message_page.dart';
import '../features/auth/login_page.dart';
import 'role_selection_page.dart';
import 'signature_welcome.dart';
import '../features/student/student_shell.dart';
import '../features/teacher/teacher_shell.dart';
import '../features/teacher/teacher_demo_store.dart';
import '../features/student/student_demo_store.dart';
import 'app_session.dart';
import '../core/api/learning_session.dart';
import 'navigation_plan.dart';

abstract final class AppRouter {
  static final navigatorKey = GlobalKey<NavigatorState>();
  static final _screens = [
    ...NavigationPlan.teacher,
    ...NavigationPlan.student,
  ];

  static Route<void> onGenerateRoute(RouteSettings settings) {
    if (settings.name == '/welcome') {
      return MotionPageRoute<void>(
        settings: settings,
        builder: (_) => AppSession.role == null
            ? SignatureWelcome(
                destination: (_, anchor, active) => RoleSelectionPage(
                  brandAnchor: anchor,
                  introductionActive: active,
                ),
              )
            : const RoleSelectionPage(),
      );
    }

    PlannedScreen? screen;
    for (final candidate in _screens) {
      if (candidate.path == settings.name) {
        screen = candidate;
        break;
      }
    }
    final resolvedScreen = screen;
    if (resolvedScreen == null) {
      return MotionPageRoute<void>(
        settings: settings,
        builder: (_) => RouteMessagePage(
          title: 'Halaman tidak ditemukan',
          message: 'Tujuan ini tidak tersedia dalam pratinjau BacaTepat.',
          actionLabel: 'Pilih role',
          onAction: (context) => Navigator.pushNamedAndRemoveUntil(
            context,
            '/welcome',
            (_) => false,
          ),
        ),
      );
    }

    if (resolvedScreen.id == 'G1' || resolvedScreen.id == 'S1') {
      return MotionPageRoute<void>(
        settings: settings,
        builder: (_) => LoginPage(role: resolvedScreen.role),
      );
    }

    final activeRole = AppSession.role;
    final hasValidIdentity = activeRole == AppRole.student
        ? StudentDemoStore.instance.currentStudentId != null
        : activeRole == AppRole.teacher &&
              AppSession.userId != null &&
              AppSession.teacherId == AppSession.userId &&
              (LearningSession.enabled ||
                  AppSession.teacherId ==
                      TeacherDemoStore.instance.demoTeacherId);
    if (activeRole == null || !hasValidIdentity) {
      return MotionPageRoute<void>(
        settings: settings,
        builder: (_) => const RoleSelectionPage(),
      );
    }
    if (activeRole != resolvedScreen.role) {
      return MotionPageRoute<void>(
        settings: settings,
        builder: (_) => RouteMessagePage(
          title: 'Akses tidak tersedia',
          message: 'Halaman ini tidak termasuk dalam pratinjau role Anda.',
          actionLabel: 'Kembali ke beranda',
          onAction: (context) => Navigator.pushNamedAndRemoveUntil(
            context,
            activeRole == AppRole.teacher ? '/guru' : '/siswa',
            (_) => false,
          ),
        ),
      );
    }

    if (activeRole == AppRole.teacher) {
      return MotionPageRoute<void>(
        settings: settings,
        builder: (_) =>
            TeacherShell(screen: resolvedScreen, arguments: settings.arguments),
      );
    }

    if (resolvedScreen.placement == NavigationPlacement.primary) {
      return MotionPageRoute<void>(
        settings: settings,
        builder: (_) =>
            StudentShell(screen: resolvedScreen, arguments: settings.arguments),
      );
    }

    if (activeRole == AppRole.student) {
      return MotionPageRoute<void>(
        settings: settings,
        builder: (_) =>
            StudentShell(screen: resolvedScreen, arguments: settings.arguments),
      );
    }

    return MotionPageRoute<void>(
      settings: settings,
      builder: (_) => RouteMessagePage.forScreen(resolvedScreen),
    );
  }
}

class MotionPageRoute<T> extends MaterialPageRoute<T> {
  MotionPageRoute({required super.builder, super.settings});

  bool get _reduced =>
      ReadingPreferences.instance.reducedMotion ||
      WidgetsBinding
          .instance
          .platformDispatcher
          .accessibilityFeatures
          .disableAnimations;

  @override
  Duration get transitionDuration =>
      _reduced ? Duration.zero : AppMotion.standard;

  @override
  Duration get reverseTransitionDuration =>
      _reduced ? Duration.zero : AppMotion.standard;
}
