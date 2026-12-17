import '../library/assignments_page.dart';
import '../library/material_library_page.dart';
import '../library/material_editor_page.dart';
import '../../app/app_session.dart';
// Fresh page widgets rebuild existing elements when the account cache notifies.
// ignore_for_file: prefer_const_constructors

import '../../core/components/account_refresh.dart';

import 'package:flutter/material.dart';

import '../../app/navigation_plan.dart';
import 'audio_review/audio_review_page.dart';
import 'classes/classes_page.dart';
import 'dashboard/dashboard_page.dart';
import 'diagnostics/diagnostics_pages.dart';
import 'profile/profile_page.dart';
import 'progress/progress_page.dart';
import 'questions/questions_pages.dart';
import 'reports/reports_page.dart';
import 'students/students_pages.dart';
import 'studio/studio_page.dart';
import 'teacher_demo_store.dart';

class TeacherFeaturePage extends StatelessWidget {
  const TeacherFeaturePage({required this.screen, this.arguments, super.key});

  final PlannedScreen screen;
  final Object? arguments;

  @override
  Widget build(BuildContext context) => AccountRefresh(
    child: TeacherPageBody(screen: screen, arguments: arguments),
  );
}

class TeacherPageBody extends StatelessWidget {
  const TeacherPageBody({required this.screen, this.arguments, super.key});

  final PlannedScreen screen;
  final Object? arguments;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: TeacherDemoStore.instance,
    builder: (context, _) {
      if (AppSession.role != AppRole.teacher) return const SizedBox.shrink();
      return switch (screen.id) {
        'G2' => DashboardPage(),
        'G3' => StudentsPage(),
        'G4' => StudentFormPage(
          studentId: arguments is int ? arguments as int : null,
        ),
        'G5' => ClassesPage(),
        'G6' => const MaterialLibraryPage(teacher: true),
        'G7' => MaterialEditorPage(
          id: arguments is int ? arguments as int : null,
        ),
        'G8' => const StudioPage(),
        'G9' => QuestionsPage(),
        'G10' => const StudioPage(initialKind: 'soal'),
        'G11' => DiagnosticsPage(),
        'G12' => DiagnosticResultsPage(
          diagnosticId: arguments is int ? arguments as int : null,
        ),
        'G13' => AudioReviewPage(
          recordingId: arguments is int ? arguments as int : null,
        ),
        'G14' => StudentDetailPage(
          studentId: arguments is int ? arguments as int : null,
        ),
        'G15' => ProgressPage(),
        'G16' => ReportsPage(),
        'G17' => ProfilePage(),
        'G18' => ClassFormPage(
          classId: arguments is int ? arguments as int : null,
        ),
        'G20' => const AssignmentListPage(teacher: true),
        'G19' => DiagnosticBuilderPage(),
        _ => const Center(child: Text('Halaman Guru tidak ditemukan.')),
      };
    },
  );
}
