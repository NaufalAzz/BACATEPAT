import '../../../core/theme/theme_palette.dart';

import 'package:flutter/material.dart';

import '../../../core/motion/app_motion.dart';

import '../../../app/app_session.dart';
import '../../../core/components/reference_design.dart';
import '../../../core/theme/app_tokens.dart';
import '../../student/student_demo_store.dart';
import '../teacher_demo_store.dart';
import '../teacher_widgets.dart';

class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key});

  static const _days = [
    'Senin',
    'Selasa',
    'Rabu',
    'Kamis',
    'Jumat',
    'Sabtu',
    'Minggu',
  ];
  static const _months = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];

  @override
  Widget build(BuildContext context) {
    final store = TeacherDemoStore.instance;
    final active = store.activeStudents;
    final studentStore = StudentDemoStore.instance;
    final teacherId = AppSession.teacherId ?? -1;
    final history = studentStore.masteryHistoryForTeacher(teacherId);
    final latestByStudent = _latestMasteryByStudent(history);
    final activeStudentIds = active.map((item) => item.id).toSet();
    final diagnosedStudentCount = latestByStudent.keys
        .where(activeStudentIds.contains)
        .length;
    final diagnosticPercent = active.isEmpty
        ? 0
        : (diagnosedStudentCount * 100 / active.length).round();
    final averages = _averageScores(
      latestByStudent.values.expand((value) => value.values).toList(),
    );
    final supportCount = active
        .where((student) => studentStore.needsSupportForStudent(student.id))
        .length;
    final activeTests = store.accessibleDiagnostics
        .where((item) => item.status == 'aktif')
        .length;
    final scores = averages.values.whereType<int>().toList();
    final averageScore = scores.isEmpty
        ? null
        : (scores.reduce((a, b) => a + b) / scores.length).round();

    final now = DateTime.now();
    final today = history
        .where(
          (record) =>
              record.recordedAt.year == now.year &&
              record.recordedAt.month == now.month &&
              record.recordedAt.day == now.day,
        )
        .length;
    final weekStart = now.subtract(const Duration(days: 7));
    final pending = store.accessibleRecordings
        .where((item) => item.status == 'terkirim')
        .toList();
    final pendingNames = pending
        .map((item) => store.studentById(item.studentId)?.name.split(' ').first)
        .whereType<String>()
        .toSet()
        .toList();
    final recent = [...history]
      ..sort((a, b) => b.recordedAt.compareTo(a.recordedAt));

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '${_days[now.weekday - 1].toUpperCase()}, ${now.day} '
            '${_months[now.month - 1].toUpperCase()} ${now.year}',
            style: TextStyle(
              fontSize: 11,
              letterSpacing: 1.1,
              fontWeight: FontWeight.w800,
              color: ThemePalette.of(context).resolve(ReferenceDesign.teacher),
            ),
          ),
          const SizedBox(height: 9),
          Text(
            '${_greeting(now.hour)}, Bu ${store.teacherName.split(' ').first}.',
            style: TextStyle(
              fontSize: 30,
              height: 1.2,
              letterSpacing: -1.1,
              color: ThemePalette.of(context).text,
            ),
          ),
          const SizedBox(height: 7),
          Text(
            'Yang perlu perhatian hari ini.',
            style: TextStyle(
              fontSize: 13,
              color: ThemePalette.of(context)
                  .resolve(ReferenceDesign.teacherBody),
            ),
          ),
          const SizedBox(height: 18),
          Align(
            alignment: Alignment.centerLeft,
            child: FilledButton.icon(
              onPressed: () => Navigator.pushNamed(context, '/guru/siswa/form'),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Tambah siswa'),
              style: FilledButton.styleFrom(
                foregroundColor: ThemePalette.of(context).dark
                    ? ThemePalette.of(context).background
                    : null,
                minimumSize: const Size(0, 50),
                padding: const EdgeInsets.symmetric(horizontal: 18),
                backgroundColor: ThemePalette.of(context)
                    .actionFill(ReferenceDesign.teacher),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                textStyle: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          const SizedBox(height: 22),
          if (pending.isNotEmpty)
            Container(
              decoration: BoxDecoration(
                color: ThemePalette.of(context).fill(ReferenceDesign.teacher),
                borderRadius: ReferenceDesign.tileRadius,
              ),
              clipBehavior: Clip.antiAlias,
              child: Stack(
                children: [
                  Positioned(
                    top: -46,
                    right: -34,
                    child: _bubble(context, 168),
                  ),
                  Positioned(top: 34, right: 34, child: _bubble(context, 96)),
                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ReferenceEyebrow(
                          'Prioritas hari ini',
                          color: ThemePalette.of(context).tone(0xFFE9C46A),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          '${pending.length} rekaman menunggu penilaian',
                          style: TextStyle(
                            fontSize: 24,
                            height: 1.25,
                            letterSpacing: -0.4,
                            color: ThemePalette.of(context).tone(0xFFFFFFFF),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          pendingNames.isEmpty
                              ? 'Latihan baca lisan menunggu umpan balik Anda.'
                              : '${pendingNames.join(' dan ')} mengirim latihan '
                                    'baca lisan pagi ini.',
                          style: TextStyle(
                            fontSize: 13,
                            height: 1.5,
                            color: ThemePalette.of(context)
                                .resolve(ReferenceDesign.teacherTile),
                          ),
                        ),
                        const SizedBox(height: 18),
                        Material(
                          color: ThemePalette.of(context).fillTone(0xFFFFFFFF),
                          borderRadius: BorderRadius.circular(10),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(10),
                            onTap: () =>
                                Navigator.pushNamed(context, '/guru/rekaman'),
                            child: Padding(
                              padding: EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 15,
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      'Buka antrean evaluasi',
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700,
                                        color: ThemePalette.of(
                                          context,
                                        ).resolve(ReferenceDesign.teacherDeep),
                                      ),
                                    ),
                                  ),
                                  Icon(
                                    Icons.arrow_forward,
                                    size: 19,
                                    color: ThemePalette.of(context)
                                        .resolve(ReferenceDesign.teacherDeep),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            )
          else
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: ThemePalette.of(context)
                    .fill(ThemePalette.of(context).surface),
                border: Border.all(
                  color: ThemePalette.of(context)
                      .stroke(ReferenceDesign.teacherHairline),
                ),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.check_circle_outline,
                    size: 19,
                    color: ThemePalette.of(context)
                        .resolve(ReferenceDesign.teacher),
                  ),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Tidak ada rekaman menunggu penilaian.',
                      style: TextStyle(
                        fontSize: 13,
                        color: ThemePalette.of(context)
                            .resolve(ReferenceDesign.teacherBody),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 24),
          Container(
            height: 2,
            color: ThemePalette.of(context)
                .fill(ThemePalette.of(context).accent),
          ),
          const SizedBox(height: 18),
          const ReferenceEyebrow('Hari ini'),
          const SizedBox(height: 12),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _todayStat(
                    context,
                    '${active.length}',
                    'Siswa aktif',
                    'di ${store.accessibleClasses.length} kelas',
                  ),
                ),
                Container(
                  width: 1,
                  color: ThemePalette.of(context)
                      .fill(ReferenceDesign.teacherHairline),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(left: 18),
                    child: _todayStat(
                      context,
                      '$today',
                      'Latihan selesai',
                      'sejak pukul 07.00',
                      color: ThemePalette.of(context)
                          .resolve(ReferenceDesign.teacher),
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (supportCount > 0) ...[
            const SizedBox(height: 18),
            Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () => Navigator.pushNamed(context, '/guru/siswa'),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          '$supportCount siswa perlu pendampingan',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: ThemePalette.of(context)
                                .resolve(ReferenceDesign.teacher),
                          ),
                        ),
                      ),
                      Icon(
                        Icons.arrow_forward,
                        size: 18,
                        color: ThemePalette.of(context)
                            .resolve(ReferenceDesign.teacher),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
          const SizedBox(height: 26),
          const ReferenceEyebrow('Ringkasan kelas'),
          const SizedBox(height: 8),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Langkah belajar minggu ini',
                  style: TextStyle(fontSize: 22, letterSpacing: -0.5),
                ),
              ),
              TextButton(
                onPressed: () => Navigator.pushNamed(context, '/guru/kelas'),
                style: TextButton.styleFrom(
                  foregroundColor: ThemePalette.of(context)
                      .resolve(ReferenceDesign.teacher),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Semua kelas',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(width: 4),
                    Icon(Icons.arrow_forward, size: 15),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          for (final item in store.accessibleClasses)
            _ClassStep(
              mark: _mark(item.name),
              name: item.name,
              students: active.where((s) => s.classId == item.id).length,
              weekActive: history
                  .where(
                    (record) =>
                        record.classId == item.id &&
                        record.recordedAt.isAfter(weekStart),
                  )
                  .map((record) => record.studentId)
                  .toSet()
                  .length,
              score: _classScore(history, item.id),
              onTap: () => Navigator.pushNamed(context, '/guru/siswa'),
            ),
          const SizedBox(height: 26),
          const ReferenceEyebrow('Aktivitas terbaru'),
          const SizedBox(height: 8),
          const Text(
            'Jejak kelas',
            style: TextStyle(fontSize: 22, letterSpacing: -0.5),
          ),
          const SizedBox(height: 14),
          if (recent.isEmpty)
            Text(
              'Belum ada aktivitas belajar yang selesai.',
              style: TextStyle(
                fontSize: 13,
                color: ThemePalette.of(context)
                    .resolve(ReferenceDesign.teacherBody),
              ),
            )
          else
            for (final (index, record) in recent.take(3).indexed)
              _TraceRow(
                name: store.studentById(record.studentId)?.name ?? 'Siswa',
                detail:
                    '${aspectLabel(record.aspect)} · '
                    '${_relative(record.recordedAt, now)}',
                last: index == recent.take(3).length - 1,
              ),
          const SizedBox(height: 20),
          ExpansionTile(
            tilePadding: EdgeInsets.zero,
            title: const Text(
              'Ringkasan dan tindak lanjut',
              style: TextStyle(fontSize: 16),
            ),
            children: [
              Padding(
                padding: const EdgeInsets.only(bottom: AppTokens.space16),
                child: Text(
                  'Selamat pagi, ${store.teacherName}',
                  style: TextStyle(
                    fontSize: 15,
                    color: ThemePalette.of(context).text,
                  ),
                ),
              ),
              if (store.pendingRecordingCount > 0)
                _PendingRecordingNotice(count: store.pendingRecordingCount),
              if (store.pendingRecordingCount > 0)
                const SizedBox(height: AppTokens.space16),
              _MetricsGrid(
                activeCount: active.length,
                classCount: store.accessibleClasses.length,
                diagnosticPercent: diagnosticPercent,
                activeTests: activeTests,
                supportCount: supportCount,
                averageScore: averageScore,
              ),
              const SizedBox(height: AppTokens.space24),
              _SkillsAndSupportSection(
                averages: averages,
                store: store,
                studentStore: studentStore,
                latestByStudent: latestByStudent,
                teacherId: teacherId,
              ),
              const SizedBox(height: AppTokens.space20),
              _ActiveRecommendationsSection(
                store: store,
                studentStore: studentStore,
                teacherId: teacherId,
              ),
              const SizedBox(height: AppTokens.space20),
              _MaterialGapsSection(
                store: store,
                studentStore: studentStore,
                teacherId: teacherId,
              ),
              const SizedBox(height: AppTokens.space24),
              _RecordingQueueSection(store: store),
            ],
          ),
        ],
      ),
    );
  }
}

class _MetricsGrid extends StatelessWidget {
  const _MetricsGrid({
    required this.activeCount,
    required this.classCount,
    required this.diagnosticPercent,
    required this.activeTests,
    required this.supportCount,
    required this.averageScore,
  });

  final int activeCount;
  final int classCount;
  final int diagnosticPercent;
  final int activeTests;
  final int supportCount;
  final int? averageScore;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final columns = constraints.maxWidth >= 800 ? 2 : 1;
      final tileWidth =
          (constraints.maxWidth - AppTokens.space12 * (columns - 1)) / columns;
      return Wrap(
        spacing: AppTokens.space12,
        runSpacing: AppTokens.space12,
        children: [
          SizedBox(
            width: tileWidth,
            child: MetricTile(
              label: 'Siswa aktif',
              value: '$activeCount',
              icon: Icons.people_alt_outlined,
              tint: ThemePalette.of(context).resolve(ReferenceDesign.teacher),
              subtitle: 'di $classCount kelas',
            ),
          ),
          SizedBox(
            width: tileWidth,
            child: MetricTile(
              label: 'Tes aktif',
              value: '$activeTests',
              icon: Icons.assignment_outlined,
              tint: ThemePalette.of(context).secondary,
              subtitle: '$diagnosticPercent siswa sudah selesai',
            ),
          ),
          SizedBox(
            width: tileWidth,
            child: MetricTile(
              label: 'Perlu dampingan',
              value: '$supportCount',
              icon: Icons.warning_amber_rounded,
              tint: ThemePalette.of(context).coral,
              subtitle: 'Tindak lanjut siswa',
            ),
          ),
          SizedBox(
            width: tileWidth,
            child: MetricTile(
              label: 'Rata-rata kelas',
              value: '${averageScore ?? 0}',
              icon: Icons.bar_chart_rounded,
              tint: ThemePalette.of(context).warning,
            ),
          ),
        ],
      );
    },
  );
}

class _PendingRecordingNotice extends StatelessWidget {
  const _PendingRecordingNotice({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(AppTokens.space16),
    decoration: BoxDecoration(
      color: ThemePalette.of(context).fill(ThemePalette.of(context).sunshine),
      border: Border.all(
        color: ThemePalette.of(context).strokeTone(0xFFEBD78D),
      ),
      borderRadius: BorderRadius.circular(AppTokens.radiusXLarge),
    ),
    child: Column(
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              Icons.mic_none_rounded,
              size: 20,
              color: ThemePalette.of(context).warning,
            ),
            const SizedBox(width: AppTokens.space12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$count rekaman menunggu penilaian',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: ThemePalette.of(context).text,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Dua rekaman sudah menunggu lebih dari 24 jam.',
                    style: TextStyle(
                      fontSize: 11.5,
                      color: ThemePalette.of(context).warning,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: AppTokens.space12),
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: () => Navigator.pushNamed(context, '/guru/rekaman'),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(44),
            ),
            child: const Text('Nilai sekarang'),
          ),
        ),
      ],
    ),
  );
}

class _SkillsAndSupportSection extends StatelessWidget {
  const _SkillsAndSupportSection({
    required this.averages,
    required this.store,
    required this.studentStore,
    required this.latestByStudent,
    required this.teacherId,
  });

  final Map<String, int?> averages;
  final TeacherDemoStore store;
  final StudentDemoStore studentStore;
  final Map<int, Map<String, MasteryRecord>> latestByStudent;
  final int teacherId;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final skillsPanel = TeacherPanel(
        eyebrow: 'Kemampuan membaca',
        title: store.accessibleClasses.isEmpty
            ? 'Ringkasan kelas'
            : 'Ringkasan Kelas ${store.className(store.accessibleClasses.first.id).replaceFirst('Kelas ', '')}',
        trailing: TextButton(
          onPressed: () =>
              Navigator.pushReplacementNamed(context, '/guru/perkembangan'),
          style: TextButton.styleFrom(minimumSize: const Size(0, 30)),
          child: Text(
            'Lihat grafik  ›',
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: ThemePalette.of(context).resolve(ReferenceDesign.teacher),
            ),
          ),
        ),
        child: Column(
          children: [
            for (final aspect in const [
              'huruf',
              'suku_kata',
              'kata',
              'kalimat',
            ])
              _AspectAverageCard(
                label: aspectLabel(aspect),
                value: averages[aspect],
              ),
          ],
        ),
      );

      final supportStudents = store.activeStudents
          .where((item) => studentStore.needsSupportForStudent(item.id))
          .toList();

      final supportPanel = TeacherPanel(
        title: 'Perlu pendampingan',
        trailing: TextButton(
          onPressed: () =>
              Navigator.pushReplacementNamed(context, '/guru/siswa'),
          child: Text(
            'Semua siswa',
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: ThemePalette.of(context).resolve(ReferenceDesign.teacher),
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        child: supportStudents.isEmpty
            ? EmptyState(
                message: 'Tidak ada siswa yang perlu pendampingan saat ini.',
                icon: Icons.celebration_rounded,
                iconColor: ThemePalette.of(context).success,
              )
            : Column(
                children: [
                  for (final student in supportStudents)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: TeacherAvatar(name: student.name),
                      title: Text(
                        student.name,
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text(
                        '${store.className(student.classId)} • ${masterySummaryFor({for (final entry in (latestByStudent[student.id] ?? const <String, MasteryRecord>{}).entries) entry.key: entry.value.score})}',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: ThemePalette.of(context)
                              .resolve(ReferenceDesign.teacherBody),
                        ),
                      ),
                      trailing: Icon(
                        Icons.chevron_right_rounded,
                        color: ThemePalette.of(context)
                            .resolve(ReferenceDesign.teacherBody),
                      ),
                      onTap: () => Navigator.pushNamed(
                        context,
                        '/guru/siswa/detail',
                        arguments: student.id,
                      ),
                    ),
                ],
              ),
      );

      if (constraints.maxWidth < 760) {
        return Column(
          children: [
            skillsPanel,
            const SizedBox(height: AppTokens.space16),
            supportPanel,
          ],
        );
      }
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: skillsPanel),
          const SizedBox(width: AppTokens.space16),
          Expanded(child: supportPanel),
        ],
      );
    },
  );
}

class _ActiveRecommendationsSection extends StatelessWidget {
  const _ActiveRecommendationsSection({
    required this.store,
    required this.studentStore,
    required this.teacherId,
  });

  final TeacherDemoStore store;
  final StudentDemoStore studentStore;
  final int teacherId;

  @override
  Widget build(BuildContext context) {
    final recommendations = studentStore.activeRecommendationsForTeacher(
      teacherId,
    );
    return TeacherPanel(
      title: 'Rekomendasi aktif',
      trailing: recommendations.isNotEmpty
          ? Text(
              '${recommendations.length} aktif',
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: ThemePalette.of(context)
                    .resolve(ReferenceDesign.teacher),
                fontWeight: FontWeight.w700,
              ),
            )
          : null,
      child: recommendations.isEmpty
          ? const EmptyState(
              message: 'Belum ada rekomendasi aktif.\nTambah rekomendasi dari halaman detail siswa.',
              icon: Icons.recommend_rounded,
            )
          : Column(
              children: [
                for (final recommendation in recommendations)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: AppTokens.space8,
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: ThemePalette.of(context)
                                .fill(ReferenceDesign.teacher)
                                .withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(
                              AppTokens.radiusMedium,
                            ),
                          ),
                          child: Icon(
                            Icons.auto_stories_rounded,
                            color: ThemePalette.of(context)
                                .resolve(ReferenceDesign.teacher),
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: AppTokens.space12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                store
                                        .studentById(recommendation.studentId)
                                        ?.name ??
                                    'Siswa',
                                style: Theme.of(context).textTheme.titleSmall
                                    ?.copyWith(fontWeight: FontWeight.w700),
                              ),
                              Text(
                                store
                                        .materialById(recommendation.materialId)
                                        ?.title ??
                                    'Materi tidak tersedia',
                                style: Theme.of(context).textTheme.bodySmall
                                    ?.copyWith(
                                      color: ThemePalette.of(context)
                                          .resolve(ReferenceDesign.teacherBody),
                                    ),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          'Tingkat ${recommendation.level}',
                          style: Theme.of(context).textTheme.labelMedium
                              ?.copyWith(
                                color: ThemePalette.of(context)
                                    .resolve(ReferenceDesign.teacher),
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                        const SizedBox(width: AppTokens.space8),
                        StatusBadge(
                          label: recommendation.source == 'guru'
                              ? 'Dari Guru'
                              : 'Sistem',
                          variant: recommendation.source == 'guru'
                              ? StatusVariant.active
                              : StatusVariant.info,
                        ),
                      ],
                    ),
                  ),
              ],
            ),
    );
  }
}

class _MaterialGapsSection extends StatelessWidget {
  const _MaterialGapsSection({
    required this.store,
    required this.studentStore,
    required this.teacherId,
  });

  final TeacherDemoStore store;
  final StudentDemoStore studentStore;
  final int teacherId;

  @override
  Widget build(BuildContext context) {
    final gaps = studentStore.materialGapsForTeacher(teacherId);
    return TeacherPanel(
      title: 'Materi yang perlu disiapkan',
      trailing: gaps.isNotEmpty
          ? Text(
              '${gaps.length} item',
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: ThemePalette.of(context).warning,
                fontWeight: FontWeight.w700,
              ),
            )
          : null,
      child: gaps.isEmpty
          ? EmptyState(
              message: 'Tidak ada kekurangan materi saat ini.',
              icon: Icons.check_circle_outline_rounded,
              iconColor: ThemePalette.of(context).success,
            )
          : Column(
              children: [
                for (final gap in gaps)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: AppTokens.space8,
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: ThemePalette.of(context)
                                .fill(ThemePalette.of(context).warning)
                                .withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(
                              AppTokens.radiusMedium,
                            ),
                          ),
                          child: Icon(
                            Icons.library_add_rounded,
                            color: ThemePalette.of(context).warning,
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: AppTokens.space12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                store.studentById(gap.studentId)?.name ??
                                    'Siswa',
                                style: Theme.of(context).textTheme.titleSmall
                                    ?.copyWith(fontWeight: FontWeight.w700),
                              ),
                              Text(
                                '${aspectLabel(gap.aspect)} tingkat ${gap.level}',
                                style: Theme.of(context).textTheme.bodySmall
                                    ?.copyWith(
                                      color: ThemePalette.of(context)
                                          .resolve(ReferenceDesign.teacherBody),
                                    ),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          gap.reason,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(
                                color: ThemePalette.of(context).warning,
                                fontWeight: FontWeight.w600,
                              ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
    );
  }
}

class _RecordingQueueSection extends StatelessWidget {
  const _RecordingQueueSection({required this.store});

  final TeacherDemoStore store;

  @override
  Widget build(BuildContext context) {
    final pending = store.accessibleRecordings
        .where((item) => item.status == 'terkirim')
        .toList();

    return TeacherPanel(
      title: 'Antrean evaluasi rekaman',
      trailing: TextButton(
        onPressed: () =>
            Navigator.pushReplacementNamed(context, '/guru/rekaman'),
        child: Text(
          'Buka antrean',
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
            color: ThemePalette.of(context).resolve(ReferenceDesign.teacher),
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      child: pending.isEmpty
          ? const EmptyState(
              message: 'Tidak ada rekaman yang menunggu evaluasi.',
              icon: Icons.mic_none_rounded,
            )
          : Column(
              children: [
                for (final recording in pending)
                  Builder(
                    builder: (context) {
                      final student = store.studentById(recording.studentId)!;
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: CircleAvatar(
                          backgroundColor: ThemePalette.of(context)
                              .fill(ThemePalette.of(context).secondary)
                              .withValues(alpha: 0.12),
                          child: Icon(
                            Icons.graphic_eq_rounded,
                            color: ThemePalette.of(context).secondary,
                            size: 20,
                          ),
                        ),
                        title: Text(
                          student.name,
                          style: Theme.of(context).textTheme.titleSmall
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          '${aspectLabel(recording.aspect)} • ${recording.durationSeconds} detik',
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(
                                color: ThemePalette.of(context)
                                    .resolve(ReferenceDesign.teacherBody),
                              ),
                        ),
                        trailing: StatusBadge(
                          label: 'Menunggu',
                          variant: StatusVariant.pending,
                        ),
                        onTap: () => Navigator.pushReplacementNamed(
                          context,
                          '/guru/rekaman',
                        ),
                      );
                    },
                  ),
              ],
            ),
    );
  }
}

Map<String, int?> _averageScores(List<MasteryRecord> records) {
  final result = <String, int?>{};
  for (final aspect in const ['huruf', 'suku_kata', 'kata', 'kalimat']) {
    final scores = records
        .where((item) => item.aspect == aspect)
        .map((item) => item.score)
        .toList();
    result[aspect] = scores.isEmpty
        ? null
        : (scores.reduce((a, b) => a + b) / scores.length).round();
  }
  return result;
}

Map<int, Map<String, MasteryRecord>> _latestMasteryByStudent(
  List<MasteryRecord> records,
) {
  final ordered = records.toList()
    ..sort((a, b) => a.recordedAt.compareTo(b.recordedAt));
  final result = <int, Map<String, MasteryRecord>>{};
  for (final record in ordered) {
    result.putIfAbsent(record.studentId, () => {})[record.aspect] = record;
  }
  return result;
}

class _AspectAverageCard extends StatelessWidget {
  const _AspectAverageCard({required this.label, required this.value});

  final String label;
  final int? value;

  @override
  Widget build(BuildContext context) {
    final hasValue = value != null;
    final progressColor = hasValue
        ? (value! < 60
              ? ThemePalette.of(context).warning
              : value! < 80
              ? ThemePalette.of(context).accent
              : ThemePalette.of(context).success)
        : ThemePalette.of(context).resolve(ReferenceDesign.teacherHairline);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppTokens.space8),
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: Text(
              label,
              style: Theme.of(context).textTheme.titleSmall
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
          Expanded(
            flex: 7,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppTokens.radiusRound),
              child: LinearProgressIndicator(
                value: hasValue ? value! / 100 : 0,
                minHeight: 10,
                backgroundColor: ThemePalette.of(context)
                    .fill(ReferenceDesign.teacherHairline),
                color: progressColor,
              ),
            ),
          ),
          const SizedBox(width: AppTokens.space12),
          SizedBox(
            width: 56,
            child: Text(
              hasValue ? '$value%' : '—',
              textAlign: TextAlign.end,
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w800,
                color: hasValue
                    ? progressColor
                    : ThemePalette.of(context)
                          .resolve(ReferenceDesign.teacherBody),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

String _greeting(int hour) {
  if (hour < 11) return 'Selamat pagi';
  if (hour < 15) return 'Selamat siang';
  if (hour < 18) return 'Selamat sore';
  return 'Selamat malam';
}

String _mark(String name) {
  final label = name
      .replaceFirst(RegExp(r'^kelas\s+', caseSensitive: false), '')
      .trim();
  if (label.length <= 4) return label.toUpperCase();
  final words = label.split(RegExp(r'\s+'));
  if (words.first.length <= 4) return words.first.toUpperCase();
  return words.take(3).map((word) => word[0]).join().toUpperCase();
}

String _relative(DateTime time, DateTime now) {
  final diff = now.difference(time);
  if (diff.inMinutes < 60) return '${diff.inMinutes.clamp(1, 59)} menit lalu';
  if (diff.inHours < 24) return '${diff.inHours} jam lalu';
  if (diff.inDays == 1) return 'Kemarin';
  return '${diff.inDays} hari lalu';
}

int _classScore(List<MasteryRecord> history, int classId) {
  final latest = <String, MasteryRecord>{};
  for (final record in history.where((item) => item.classId == classId)) {
    final key = '${record.studentId}-${record.aspect}';
    final current = latest[key];
    if (current == null || current.recordedAt.isBefore(record.recordedAt)) {
      latest[key] = record;
    }
  }
  if (latest.isEmpty) return 0;
  return (latest.values.map((record) => record.score).reduce((a, b) => a + b) /
          latest.length)
      .round();
}

Widget _bubble(BuildContext context, double size) => Container(
  width: size,
  height: size,
  decoration: BoxDecoration(
    shape: BoxShape.circle,
    color: ThemePalette.of(context)
        .fillTone(0xFFFFFFFF)
        .withValues(alpha: 0.06),
  ),
);

Widget _todayStat(
  BuildContext context,
  String value,
  String label,
  String meta, {
  Color? color,
}) => Column(
  crossAxisAlignment: CrossAxisAlignment.start,
  children: [
    Text(
      value,
      style: TextStyle(
        fontSize: 34,
        height: 1.1,
        letterSpacing: -1,
        color: color ?? ThemePalette.of(context).text,
      ),
    ),
    const SizedBox(height: 6),
    Text(
      label,
      style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
    ),
    const SizedBox(height: 3),
    Text(
      meta,
      style: TextStyle(
        fontSize: 11.5,
        color: ThemePalette.of(context).resolve(ReferenceDesign.teacherBody),
      ),
    ),
  ],
);

class _ClassStep extends StatelessWidget {
  const _ClassStep({
    required this.mark,
    required this.name,
    required this.students,
    required this.weekActive,
    required this.score,
    required this.onTap,
  });

  final String mark, name;
  final int students, weekActive, score;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.transparent,
    child: InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: ThemePalette.of(context)
                  .stroke(ReferenceDesign.teacherHairline),
            ),
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 58,
              height: 62,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: ThemePalette.of(context)
                    .fill(ReferenceDesign.teacherTile),
                borderRadius: ReferenceDesign.tileRadius,
              ),
              child: Text(
                mark,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                  color: ThemePalette.of(context).text,
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    '$students siswa · $weekActive aktif minggu ini',
                    style: TextStyle(
                      fontSize: 12,
                      color: ThemePalette.of(context)
                          .resolve(ReferenceDesign.teacherBody),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(3),
                          child: TweenAnimationBuilder<double>(
                            tween: Tween(end: (score / 100).clamp(0.0, 1.0)),
                            duration: AppMotion.duration(
                              context,
                              AppMotion.entrance,
                            ),
                            curve: AppMotion.curve,
                            builder: (context, progress, _) =>
                                LinearProgressIndicator(
                                  value: progress,
                                  minHeight: 4,
                                  color: ThemePalette.of(context)
                                      .resolve(ReferenceDesign.teacher),
                                  backgroundColor: ThemePalette.of(context)
                                      .fill(ThemePalette.of(context).surface),
                                ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        '$score%',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: ThemePalette.of(context)
                              .resolve(ReferenceDesign.teacherBody),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(
              Icons.arrow_forward,
              size: 18,
              color: ThemePalette.of(context).resolve(ReferenceDesign.teacher),
            ),
          ],
        ),
      ),
    ),
  );
}

class _TraceRow extends StatelessWidget {
  const _TraceRow({
    required this.name,
    required this.detail,
    required this.last,
  });

  final String name, detail;
  final bool last;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Column(
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: ThemePalette.of(context)
                .fill(ReferenceDesign.teacherTile),
            child: Text(
              name
                  .split(' ')
                  .map((part) => part.characters.first)
                  .take(2)
                  .join(),
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: ThemePalette.of(context)
                    .resolve(ReferenceDesign.teacherDeep),
              ),
            ),
          ),
          if (!last)
            Container(
              width: 1,
              height: 24,
              margin: const EdgeInsets.symmetric(vertical: 4),
              color: ThemePalette.of(context)
                  .fill(ReferenceDesign.teacherHairline),
            ),
        ],
      ),
      const SizedBox(width: 14),
      Expanded(
        child: Padding(
          padding: EdgeInsets.only(bottom: last ? 0 : 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                detail,
                style: TextStyle(
                  fontSize: 12,
                  color: ThemePalette.of(context)
                      .resolve(ReferenceDesign.teacherBody),
                ),
              ),
            ],
          ),
        ),
      ),
    ],
  );
}
