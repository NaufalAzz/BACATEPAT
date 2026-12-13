import '../../library/assignments_page.dart';
import '../../../core/theme/theme_palette.dart';

import 'package:flutter/material.dart';

import '../../../core/theme/app_tokens.dart';
import '../../teacher/teacher_demo_store.dart';
import '../student_demo_store.dart';
import '../student_widgets.dart';
import '../adaptive_learning_card.dart';
import '../../../core/components/reference_design.dart';
import '../../../core/components/reference_learning.dart';
import '../../../core/api/learning_session.dart';

class StudentDashboardPage extends StatelessWidget {
  const StudentDashboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    final student = StudentDemoStore.instance;
    final teacherData = TeacherDemoStore.instance;
    return AnimatedBuilder(
      animation: student,
      builder: (context, _) {
        final id = student.recommendedMaterialId;
        final material = id == null ? null : teacherData.materialById(id);
        final active = material?.status == 'aktif' ? material : null;
        final recommendation = student.activeRecommendation;
        final hasActiveTest = teacherData.diagnostics.any(
          (item) =>
              item.classId == student.student.classId && item.status == 'aktif',
        );
        final activities = student.activities.take(2).toList();
        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 34, 20, AppTokens.space24),
          children: [
            _Greeting(name: student.studentName, className: student.className),
            if (LearningSession.enabled) const AssignmentReminder(),
            if (LearningSession.enabled)
              AdaptiveLearningCard(key: ValueKey('adaptive-${recommendation?.id ?? 0}-${student.activities.length}')),
            const SizedBox(height: 28),
            ReferenceLetterFeature(
              home: true,
              onTap: () =>
                  Navigator.pushNamed(context, '/siswa/latihan/kenali-huruf'),
            ),
            const SizedBox(height: 14),
            _VoiceReadingEntry(
              onTap: () => Navigator.pushNamed(context, '/siswa/baca-suara'),
            ),
            const SizedBox(height: 30),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ReferenceEyebrow('Pilihan untukmu'),
                      SizedBox(height: 6),
                      Text('Belajar hari ini', style: TextStyle(fontSize: 20)),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: () =>
                      Navigator.pushNamed(context, '/siswa/latihan'),
                  child: const Text('Lihat semua'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            for (final item in [
              teacherData.materials
                  .where((m) => m.status == 'aktif' && m.aspect == 'suku_kata')
                  .firstOrNull,
              teacherData.materials
                  .where((m) => m.status == 'aktif' && m.aspect == 'kata')
                  .firstOrNull,
            ].whereType<DemoMaterial>())
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: ReferenceLearningTile(
                  title: item.title,
                  subtitle:
                      '${aspectLabel(item.aspect)} · Tingkat ${item.level}',
                  glyph: item.aspect == 'kata' ? 'tas' : 'ba',
                  tint: item.aspect == 'kata'
                      ? ThemePalette.of(context).sunshine
                      : ThemePalette.of(context).coralSoft,
                  onTap: () => Navigator.pushNamed(
                    context,
                    '/siswa/latihan/materi',
                    arguments: item.id,
                  ),
                ),
              ),
            const SizedBox(height: 15),
            const Divider(),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 20),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Rangkaian belajar',
                          style: TextStyle(
                            color: ThemePalette.of(context).mutedText,
                          ),
                        ),
                        const SizedBox(height: 7),
                        Text(
                          '${student.activities.length} latihan selesai',
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          'Terus bertumbuh, ${student.studentName.split(' ').first}.',
                          style: TextStyle(
                            fontSize: 11,
                            color: ThemePalette.of(context).mutedText,
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox.square(
                    dimension: 62,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        CircularProgressIndicator(
                          value:
                              (student.practiceScores.values.firstOrNull ?? 0) /
                              100,
                          strokeWidth: 7,
                          backgroundColor: ThemePalette.of(context)
                              .fill(ThemePalette.of(context).mint),
                          color: ThemePalette.of(context).accent,
                        ),
                        Text(
                          '${student.practiceScores.values.firstOrNull ?? 0}%',
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const Divider(),
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              title: const Text(
                'Aktivitas dan tes diagnostik',
                style: TextStyle(fontSize: 13),
              ),
              children: [
                if (active != null)
                  _Recommendation(
                    material: active,
                    reason: _studentReason(
                      recommendation?.source,
                      recommendation?.reason,
                    ),
                    progress: student.practiceScores[active.aspect] ?? 0,
                    onStart: () => Navigator.pushNamed(
                      context,
                      '/siswa/latihan/materi',
                      arguments: active.id,
                    ),
                  )
                else
                  _NoRecommendation(
                    message: student.hasCompleteDiagnosticBaseline
                        ? 'Hebat, semua aspek sudah dikuasai!'
                        : student.hasAnyDiagnostic
                        ? 'Hasil tesmu belum lengkap. Minta bantuan Gurumu ya.'
                        : 'Ayo mulai dengan tes membaca bersama Gurumu.',
                    buttonLabel: student.hasAnyDiagnostic
                        ? 'Pilih latihan'
                        : 'Buka tes diagnostik',
                    onOpen: () => Navigator.pushNamed(
                      context,
                      student.hasAnyDiagnostic
                          ? '/siswa/latihan'
                          : '/siswa/diagnostik',
                    ),
                  ),
                const SizedBox(height: AppTokens.space16),
                _DiagnosticCard(
                  completed: student.diagnosticCompleted,
                  active: hasActiveTest,
                  onOpen: () => Navigator.pushNamed(
                    context,
                    student.diagnosticCompleted
                        ? '/siswa/evaluasi'
                        : '/siswa/diagnostik',
                  ),
                ),
                const SizedBox(height: AppTokens.space24),
                _ActivitySection(activities: activities),
              ],
            ),
          ],
        );
      },
    );
  }
}

class _VoiceReadingEntry extends StatelessWidget {
  const _VoiceReadingEntry({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final available = LearningSession.enabled
        ? TeacherDemoStore.instance.questions
              .where(
                (q) =>
                    q.type == 'Baca lisan' &&
                    q.status == 'disetujui' &&
                    q.usage != 'diagnostik' &&
                    q.materialId != null,
              )
              .map((q) => q.materialId)
              .toSet()
              .length
        : null;
    return Material(
      color: ThemePalette.of(context).dark
          ? ThemePalette.of(context).featuredSurface
          : ThemePalette.of(context).fillTone(0xFF176F63),
      borderRadius: const BorderRadius.only(
        topLeft: Radius.circular(18),
        topRight: Radius.circular(34),
        bottomLeft: Radius.circular(18),
        bottomRight: Radius.circular(18),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(18),
          topRight: Radius.circular(34),
          bottomLeft: Radius.circular(18),
          bottomRight: Radius.circular(18),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
          child: Row(
            children: [
              Icon(
                Icons.mic_none_rounded,
                color: ThemePalette.of(context).dark
                    ? ThemePalette.of(context).featuredGold
                    : ThemePalette.of(context).tone(0xFFFFF0B8),
                size: 26,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Baca dengan Suara',
                      style: TextStyle(
                        color: ThemePalette.of(context).dark
                            ? ThemePalette.of(context).featuredHeading
                            : ThemePalette.of(context).tone(0xFFFFFFFF),
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      available == null
                          ? 'Hubungkan akun belajar untuk melihat bacaan dari Guru.'
                          : available == 0
                          ? 'Belum ada bacaan yang ditugaskan Guru.'
                          : '$available materi dengan bacaan untukmu',
                      style: TextStyle(
                        color: ThemePalette.of(context).dark
                            ? ThemePalette.of(context).featuredCopy
                            : ThemePalette.of(context).tone(0xFFD5EEE6),
                        fontSize: 11.5,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.arrow_forward_rounded,
                color: ThemePalette.of(context).dark
                    ? ThemePalette.of(context).featuredGold
                    : ThemePalette.of(context).tone(0xFFFFF0B8),
                size: 21,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

String _studentReason(String? source, String? reason) {
  if (source == 'guru') return 'Pilihan khusus dari Gurumu.';
  if (reason == null) return 'Latihan ini dipilih dari hasil belajarmu.';
  if (reason.contains('dua latihan berturut-turut')) {
    return 'Hebat! Saatnya mencoba tingkat berikutnya.';
  }
  if (reason.contains('Nilai sudah baik')) {
    return 'Kamu sudah bagus. Coba bacaan yang berbeda.';
  }
  if (reason.contains('penguatan')) {
    return 'Latihan ini membantu menguatkan bacaanmu.';
  }
  if (reason.contains('Ulangi materi')) return 'Kita coba lagi pelan-pelan ya.';
  if (reason.contains('diagnostik')) {
    return 'Kita mulai dari bagian yang masih perlu dilatih.';
  }
  return 'Kita lanjut berlatih membaca bersama.';
}

class _Greeting extends StatelessWidget {
  const _Greeting({required this.name, required this.className});
  final String name;
  final String className;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Selamat pagi,',
              style: TextStyle(
                fontSize: 16,
                color: ThemePalette.of(context).text,
              ),
            ),
            Text(
              '${name.split(' ').first}!',
              style: TextStyle(
                fontSize: 42,
                height: 1.2,
                fontWeight: FontWeight.w400,
                color: ThemePalette.of(context).text,
              ),
            ),
            const SizedBox(height: AppTokens.space4),
            Text(
              'Kelas $className · Langkahmu makin mantap',
              style: TextStyle(
                fontSize: 14,
                color: ThemePalette.of(context).mutedText,
              ),
            ),
          ],
        ),
      ),
      const SizedBox(width: AppTokens.space12),
      Image.asset(
        'assets/images/reference/learner-avatar.png',
        width: 79,
        height: 92,
        semanticLabel: 'Ilustrasi siswa',
      ),
    ],
  );
}

class PendarIllustration extends StatelessWidget {
  const PendarIllustration({this.size = 78, super.key});
  final double size;

  @override
  Widget build(BuildContext context) => Semantics(
    image: true,
    label: 'Ilustrasi siswa',
    child: CustomPaint(
      size: Size.square(size),
      painter: _ReferenceAvatarPainter(),
    ),
  );
}

class _ReferenceAvatarPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 80, size.height / 80);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(3, 0, 74, 88),
        const Radius.circular(37),
      ),
      Paint()..color = Color(0xFFDCEFE7),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(14, 57, 53, 27),
        const Radius.circular(20),
      ),
      Paint()..color = Color(0xFF2A7086),
    );
    final ink = Paint()..color = Color(0xFF688085);
    canvas.drawCircle(const Offset(26, 39), 3.5, ink);
    canvas.drawCircle(const Offset(54, 39), 3.5, ink);
    canvas.drawArc(
      const Rect.fromLTWH(29, 41, 22, 8),
      0,
      3.14,
      false,
      ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
  }

  @override
  bool shouldRepaint(_ReferenceAvatarPainter oldDelegate) => false;
}

class _Recommendation extends StatelessWidget {
  const _Recommendation({
    required this.material,
    required this.reason,
    required this.progress,
    required this.onStart,
  });
  final DemoMaterial material;
  final String reason;
  final int progress;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: ThemePalette.of(context).dark
          ? ThemePalette.of(context).featuredSurface
          : ThemePalette.of(context).fill(ThemePalette.of(context).primary),
      borderRadius: BorderRadius.circular(AppTokens.radiusXLarge),
    ),
    padding: const EdgeInsets.all(AppTokens.space20),
    child: Stack(
      clipBehavior: Clip.none,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: ThemePalette.of(context)
                    .fill(ThemePalette.of(context).sunshine),
                borderRadius: BorderRadius.circular(AppTokens.radiusRound),
              ),
              child: Text(
                'PILIHAN UNTUKMU',
                style: TextStyle(
                  fontSize: 9,
                  letterSpacing: 0.7,
                  fontWeight: FontWeight.w900,
                  color: ThemePalette.of(context).warning,
                ),
              ),
            ),
            const SizedBox(height: AppTokens.space16),
            Text(
              '${aspectLabel(material.aspect)} · Tingkat ${material.level}',
              style: TextStyle(
                fontSize: 11.5,
                color: ThemePalette.of(context).dark
                    ? ThemePalette.of(context).featuredCopy
                    : ThemePalette.of(context).resolve(Colors.white70),
              ),
            ),
            const SizedBox(height: 2),
            Padding(
              padding: const EdgeInsets.only(right: 90),
              child: Text(
                material.title,
                style: TextStyle(
                  fontSize: 22,
                  height: 1.25,
                  fontWeight: FontWeight.w400,
                  color: ThemePalette.of(context).dark
                      ? ThemePalette.of(context).featuredHeading
                      : const Color(0xFFFFFFFF),
                ),
              ),
            ),
            const SizedBox(height: AppTokens.space12),
            Padding(
              padding: const EdgeInsets.only(right: 90),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      reason,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.5,
                        height: 1.4,
                        color: ThemePalette.of(context).dark
                            ? ThemePalette.of(context).featuredCopy
                            : ThemePalette.of(context).resolve(Colors.white70),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppTokens.space12),
                  Text(
                    '$progress%',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: ThemePalette.of(context).dark
                          ? ThemePalette.of(context).featuredHeading
                          : const Color(0xFFFFFFFF),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppTokens.space6),
            Padding(
              padding: const EdgeInsets.only(right: 90),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(AppTokens.radiusRound),
                child: LinearProgressIndicator(
                  value: progress / 100,
                  minHeight: 4,
                  backgroundColor: ThemePalette.of(context)
                      .fill(Colors.white24),
                  color: ThemePalette.of(context).accent,
                ),
              ),
            ),
            const SizedBox(height: AppTokens.space16),
            FilledButton.icon(
              key: const ValueKey('home-start-practice'),
              onPressed: onStart,
              icon: Icon(
                Icons.play_arrow_rounded,
                size: 18,
                color: ThemePalette.of(context).dark
                    ? ThemePalette.of(context).featuredActionInk
                    : ThemePalette.of(context).primary,
              ),
              label: Text(
                'Lanjut membaca',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  color: ThemePalette.of(context).dark
                      ? ThemePalette.of(context).featuredActionInk
                      : ThemePalette.of(context).primary,
                ),
              ),
              style: FilledButton.styleFrom(
                foregroundColor: ThemePalette.of(context).dark
                    ? ThemePalette.of(context).featuredActionInk
                    : null,
                backgroundColor: ThemePalette.of(context).dark
                    ? ThemePalette.of(context).featuredAction
                    : ThemePalette.of(context).fillTone(0xFFFFFFFF),
                minimumSize: const Size(0, 40),
                padding: const EdgeInsets.symmetric(
                  horizontal: AppTokens.space16,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppTokens.radiusSmall),
                ),
              ),
            ),
          ],
        ),
        Positioned(
          top: -8,
          right: -4,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              _WordSticker(
                word: 'buku',
                background: ThemePalette.of(context).dark
                    ? ThemePalette.of(context).featuredAction
                    : const Color(0xFFFFFFFF),
                foreground: ThemePalette.of(context).dark
                    ? ThemePalette.of(context).featuredActionInk
                    : ThemePalette.of(context).text,
                angle: 0.1,
              ),
              const SizedBox(height: AppTokens.space6),
              _WordSticker(
                word: 'meja',
                background: ThemePalette.of(context).accent,
                foreground: ThemePalette.of(context).dark
                    ? ThemePalette.of(context).featuredActionInk
                    : ThemePalette.of(context).text,
                angle: -0.08,
              ),
              const SizedBox(height: AppTokens.space6),
              _WordSticker(
                word: 'tas',
                background: Color(0xFFF6C6BC),
                foreground: ThemePalette.of(context).coralDark,
                angle: 0.08,
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _WordSticker extends StatelessWidget {
  const _WordSticker({
    required this.word,
    required this.background,
    required this.foreground,
    required this.angle,
  });
  final String word;
  final Color background;
  final Color foreground;
  final double angle;

  @override
  Widget build(BuildContext context) => Transform.rotate(
    angle: angle,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(4),
        boxShadow: [
          BoxShadow(
            color: Color(0x1A000000),
            blurRadius: 3,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Text(
        word,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w800,
          color: foreground,
        ),
      ),
    ),
  );
}

class _NoRecommendation extends StatelessWidget {
  const _NoRecommendation({
    required this.onOpen,
    required this.message,
    required this.buttonLabel,
  });
  final VoidCallback onOpen;
  final String message;
  final String buttonLabel;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(AppTokens.space20),
    decoration: BoxDecoration(
      color: ThemePalette.of(context).dark
          ? ThemePalette.of(context).featuredSurface
          : ThemePalette.of(context).fill(ThemePalette.of(context).primary),
      borderRadius: BorderRadius.circular(AppTokens.radiusXLarge),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'PILIHAN UNTUKMU',
          style: TextStyle(
            fontSize: 9,
            letterSpacing: 0.7,
            fontWeight: FontWeight.w900,
            color: ThemePalette.of(context).accent,
          ),
        ),
        const SizedBox(height: AppTokens.space12),
        Text(
          message,
          style: TextStyle(
            fontSize: 20,
            height: 1.3,
            fontWeight: FontWeight.w600,
            color: ThemePalette.of(context).dark
                ? ThemePalette.of(context).featuredHeading
                : const Color(0xFFFFFFFF),
          ),
        ),
        const SizedBox(height: AppTokens.space16),
        FilledButton.icon(
          onPressed: onOpen,
          icon: Icon(
            Icons.arrow_forward_rounded,
            size: 18,
            color: ThemePalette.of(context).dark
                ? ThemePalette.of(context).featuredActionInk
                : ThemePalette.of(context).primary,
          ),
          label: Text(
            buttonLabel,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
              color: ThemePalette.of(context).dark
                  ? ThemePalette.of(context).featuredActionInk
                  : ThemePalette.of(context).primary,
            ),
          ),
          style: FilledButton.styleFrom(
            foregroundColor: ThemePalette.of(context).dark
                ? ThemePalette.of(context).featuredActionInk
                : null,
            backgroundColor: ThemePalette.of(context).dark
                ? ThemePalette.of(context).featuredAction
                : ThemePalette.of(context).fillTone(0xFFFFFFFF),
            minimumSize: const Size(0, 40),
            padding: const EdgeInsets.symmetric(horizontal: AppTokens.space16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppTokens.radiusSmall),
            ),
          ),
        ),
      ],
    ),
  );
}

class _DiagnosticCard extends StatelessWidget {
  const _DiagnosticCard({
    required this.completed,
    required this.active,
    required this.onOpen,
  });
  final bool completed;
  final bool active;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) => Material(
    color: ThemePalette.of(context).fill(ThemePalette.of(context).surface),
    borderRadius: BorderRadius.circular(AppTokens.radiusXLarge),
    child: InkWell(
      onTap: onOpen,
      borderRadius: BorderRadius.circular(AppTokens.radiusXLarge),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppTokens.radiusXLarge),
          border: Border.all(color: ThemePalette.of(context).outline),
        ),
        padding: const EdgeInsets.all(AppTokens.space12),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: ThemePalette.of(context)
                    .fill(ThemePalette.of(context).sky),
                borderRadius: BorderRadius.circular(AppTokens.radiusSmall),
              ),
              child: Icon(
                completed
                    ? Icons.assignment_turned_in_outlined
                    : Icons.assignment_outlined,
                size: 20,
                color: ThemePalette.of(context).secondary,
              ),
            ),
            const SizedBox(width: AppTokens.space12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    completed
                        ? 'Tes membaca selesai'
                        : active
                        ? 'Tes membaca siap'
                        : 'Belum ada tes diagnostik',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: ThemePalette.of(context).text,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    completed
                        ? 'Lihat hasil dan rekomendasi'
                        : '10 soal · sekitar 8 menit',
                    style: TextStyle(
                      fontSize: 11.5,
                      color: ThemePalette.of(context).mutedText,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              color: ThemePalette.of(context).mutedText,
              size: 20,
            ),
          ],
        ),
      ),
    ),
  );
}

class _ActivitySection extends StatelessWidget {
  const _ActivitySection({required this.activities});
  final List<StudentActivity> activities;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const StudentSectionLabel('Aktivitas terbaru'),
      const SizedBox(height: 2),
      Row(
        children: [
          Expanded(
            child: Text(
              'Teruskan langkahmu',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: ThemePalette.of(context).text,
              ),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pushNamed(context, '/siswa/evaluasi'),
            style: TextButton.styleFrom(
              minimumSize: const Size(0, 32),
              padding: EdgeInsets.zero,
            ),
            child: Text(
              'Lihat semua',
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: ThemePalette.of(context).secondary,
              ),
            ),
          ),
        ],
      ),
      const SizedBox(height: AppTokens.space8),
      StudentPanel(
        padding: EdgeInsets.zero,
        child: Column(
          children: [
            if (activities.isEmpty)
              StudentEmptyState(
                message:
                    'Belum ada aktivitas membaca.\nMulai latihan pertama mu!',
                icon: Icons.auto_stories_outlined,
                action: StudentAction(
                  label: 'Mulai latihan',
                  icon: Icons.play_arrow_rounded,
                  onPressed: () =>
                      Navigator.pushNamed(context, '/siswa/latihan'),
                  expanded: false,
                ),
              )
            else
              for (var i = 0; i < activities.length; i++) ...[
                _ActivityTile(activity: activities[i]),
                if (i != activities.length - 1)
                  Divider(
                    height: 1,
                    indent: AppTokens.space14,
                    endIndent: AppTokens.space14,
                    color: ThemePalette.of(context).outline,
                  ),
              ],
          ],
        ),
      ),
    ],
  );
}

class _ActivityTile extends StatelessWidget {
  const _ActivityTile({required this.activity});
  final StudentActivity activity;

  @override
  Widget build(BuildContext context) {
    final hasScore = activity.score > 0;
    return Padding(
      padding: const EdgeInsets.all(AppTokens.space14),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: hasScore
                  ? ThemePalette.of(context).fill(ThemePalette.of(context).mint)
                  : ThemePalette.of(context)
                        .fill(ThemePalette.of(context).sunshine),
              borderRadius: BorderRadius.circular(AppTokens.radiusSmall),
            ),
            child: Icon(
              hasScore ? Icons.check_rounded : Icons.menu_book_outlined,
              size: 19,
              color: hasScore
                  ? ThemePalette.of(context).primary
                  : ThemePalette.of(context).warning,
            ),
          ),
          const SizedBox(width: AppTokens.space12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  activity.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: ThemePalette.of(context).text,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${aspectLabel(activity.aspect)} · ${hasScore ? 'Selesai' : 'Belum dinilai'}',
                  style: TextStyle(
                    fontSize: 11.5,
                    color: ThemePalette.of(context).mutedText,
                  ),
                ),
              ],
            ),
          ),
          if (hasScore)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: ThemePalette.of(context)
                    .fill(ThemePalette.of(context).mint),
                borderRadius: BorderRadius.circular(AppTokens.radiusRound),
              ),
              child: Text(
                '${activity.score}',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                  color: ThemePalette.of(context).primary,
                ),
              ),
            )
          else
            Icon(
              Icons.chevron_right_rounded,
              size: 20,
              color: ThemePalette.of(context).mutedText,
            ),
        ],
      ),
    );
  }
}
