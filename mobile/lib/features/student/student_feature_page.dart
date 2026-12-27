import '../library/assignments_page.dart';
import '../library/material_library_page.dart';
// Fresh page widgets rebuild existing elements when the account cache notifies.
// ignore_for_file: prefer_const_constructors

import '../../core/components/account_refresh.dart';
import '../../app/app_session.dart';
import '../../core/audio/recording_request.dart';

import 'package:flutter/material.dart';

import '../../app/navigation_plan.dart';
import '../teacher/teacher_demo_store.dart';
import 'audio/student_audio_page.dart';
import 'audio/reading_list_page.dart';
import 'alphabet/alphabet_page.dart';
import 'dashboard/student_dashboard_page.dart';
import 'diagnostic/student_diagnostic_page.dart';
import 'practice/student_practice_pages.dart';
import 'practice/reading_practice_request.dart';
import 'progress/student_progress_page.dart';
import 'student_demo_store.dart';

class StudentFeatureBody extends StatelessWidget {
  const StudentFeatureBody({required this.screen, this.arguments, super.key});

  final PlannedScreen screen;
  final Object? arguments;

  @override
  Widget build(BuildContext context) => AccountRefresh(
    child: AnimatedBuilder(
      animation: Listenable.merge([
        StudentDemoStore.instance,
        // Consent and Teacher evaluations are shared with the Teacher preview data.
        TeacherDemoStore.instance,
      ]),
      builder: (context, _) {
        if (AppSession.role != AppRole.student) return const SizedBox.shrink();
        return switch (screen.id) {
          'S2' => StudentDashboardPage(),
          'S14' => const AssignmentListPage(),
          'S13' => const MaterialLibraryPage(),
          'S3' => StudentDiagnosticPage(),
          'S4' => StudentPracticeListPage(),
          'S11' => AlphabetPage(),
          'S5' => StudentMaterialDetailPage(
            materialId: arguments is int
                ? arguments as int
                : arguments is ReadingPracticeRequest
                ? (arguments as ReadingPracticeRequest).materialId
                : null,
            oralReadingOnly: arguments is ReadingPracticeRequest,
          ),
          'S6' => StudentExercisePage(
            materialId: arguments is int
                ? arguments as int
                : arguments is ReadingPracticeRequest
                ? (arguments as ReadingPracticeRequest).materialId
                : null,
            oralReadingOnly: arguments is ReadingPracticeRequest,
          ),
          'S7' => StudentRecordingPage(
            targetText: arguments is String ? arguments as String : null,
            demoQuestion: arguments is DemoQuestion
                ? arguments as DemoQuestion
                : null,
            request: arguments is RecordingRequest
                ? arguments as RecordingRequest
                : null,
          ),
          'S12' => StudentVoiceReadingListPage(),
          'S8' => StudentEvaluationPage(),
          'S9' => StudentProgressPage(),
          'S10' => StudentProfilePage(),
          _ => const Center(child: Text('Halaman Siswa tidak ditemukan.')),
        };
      },
    ),
  );
}
