import '../../../core/theme/theme_palette.dart';

import 'package:flutter/material.dart';

import '../../../app/app_session.dart';
import '../../../core/components/reference_design.dart';
import '../../student/mastery_history_chart.dart';
import '../../student/student_demo_store.dart';
import '../teacher_demo_store.dart';
import '../teacher_widgets.dart';

class ProgressPage extends StatefulWidget {
  const ProgressPage({super.key});

  @override
  State<ProgressPage> createState() => _ProgressPageState();
}

class _ProgressPageState extends State<ProgressPage> {
  int? _studentId;
  String _aspect = 'suku_kata';

  @override
  Widget build(BuildContext context) {
    final store = TeacherDemoStore.instance;
    final studentStore = StudentDemoStore.instance;
    final teacherId = AppSession.teacherId ?? -1;
    final allRecords = studentStore.masteryHistoryForTeacher(teacherId);
    final records =
        allRecords
            .where(
              (record) =>
                  (_studentId == null || record.studentId == _studentId) &&
                  record.aspect == _aspect,
            )
            .toList()
          ..sort((a, b) => b.recordedAt.compareTo(a.recordedAt));
    final chartPoints = _chartPoints(records, classAverage: _studentId == null);
    final latestByStudent = <int, MasteryRecord>{};
    for (final record in records.reversed) {
      latestByStudent[record.studentId] = record;
    }
    final aspectScores = _aspectScores(allRecords, _studentId);
    final title = _studentId == null
        ? 'Rata-rata kelas'
        : store.studentById(_studentId!)?.name ?? 'Siswa';
    final subtitle = _studentId == null
        ? 'Ringkasan ${store.activeStudents.length} siswa · seluruh catatan'
        : 'Ringkasan perjalanan membaca · ${aspectLabel(_aspect)}';
    final hero = aspectScores[_aspect];

    return ListView(
      padding: ReferenceDesign.pagePadding,
      children: [
        TeacherPageHeading(
          section: 'Perkembangan belajar',
          title: title,
          subtitle: subtitle,
        ),
        Row(
          children: [
            Expanded(
              flex: 3,
              child: DropdownButtonFormField<int?>(
                isExpanded: true,
                initialValue: _studentId,
                decoration: const InputDecoration(
                  isDense: true,
                  labelText: 'Siswa',
                ),
                items: [
                  const DropdownMenuItem<int?>(
                    value: null,
                    child: Text('Rata-rata kelas'),
                  ),
                  for (final student in store.activeStudents)
                    DropdownMenuItem<int?>(
                      value: student.id,
                      child: Text(student.name),
                    ),
                ],
                onChanged: (value) => setState(() => _studentId = value),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: 2,
              child: DropdownButtonFormField<String>(
                isExpanded: true,
                initialValue: _aspect,
                decoration: const InputDecoration(
                  isDense: true,
                  labelText: 'Aspek',
                ),
                items: const [
                  DropdownMenuItem(value: 'huruf', child: Text('Huruf')),
                  DropdownMenuItem(
                    value: 'suku_kata',
                    child: Text('Suku kata'),
                  ),
                  DropdownMenuItem(value: 'kata', child: Text('Kata')),
                  DropdownMenuItem(value: 'kalimat', child: Text('Kalimat')),
                ],
                onChanged: (value) =>
                    setState(() => _aspect = value ?? _aspect),
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        Container(
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 14),
          decoration: BoxDecoration(
            color: ThemePalette.of(context)
                .fill(ThemePalette.of(context).surface),
            borderRadius: ReferenceDesign.panelRadius,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          (_studentId == null
                                  ? 'Rata-rata kelas'
                                  : 'Riwayat siswa')
                              .toUpperCase(),
                          style: TextStyle(
                            fontSize: 9.5,
                            letterSpacing: 1.2,
                            fontWeight: FontWeight.w800,
                            color: ThemePalette.of(context)
                                .resolve(ReferenceDesign.teacher),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Penguasaan membaca',
                          style: TextStyle(
                            fontSize: 22,
                            letterSpacing: -.7,
                            color: ThemePalette.of(context).text,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    hero == null ? '–' : '$hero%',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w700,
                      color: ThemePalette.of(context)
                          .resolve(ReferenceDesign.teacherDeep),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Divider(
                height: 1,
                color: ThemePalette.of(context)
                    .resolve(ReferenceDesign.teacherHairline),
              ),
              const SizedBox(height: 10),
              if (chartPoints.isEmpty)
                const EmptyState(
                  message: 'Belum ada riwayat untuk ditampilkan pada grafik.',
                )
              else
                MasteryHistoryChart(
                  chartKey: const ValueKey('teacher-mastery-history-chart'),
                  points: chartPoints,
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Container(
          height: 2,
          color: ThemePalette.of(context).fill(ReferenceDesign.orange),
        ),
        const SizedBox(height: 14),
        Text(
          'Aspek terbaru',
          style: TextStyle(
            fontSize: 9.5,
            letterSpacing: 1.2,
            fontWeight: FontWeight.w800,
            color: ThemePalette.of(context)
                .resolve(ReferenceDesign.teacherBody)
                .withValues(alpha: .75),
          ),
        ),
        const SizedBox(height: 8),
        for (final aspect in const ['huruf', 'suku_kata', 'kata', 'kalimat'])
          _aspectBar(
            aspectLabel(aspect),
            aspectScores[aspect],
            active: aspect == _aspect,
            onTap: () => setState(() => _aspect = aspect),
          ),
        const SizedBox(height: 20),
        Text(
          'Riwayat penguasaan',
          style: TextStyle(
            fontSize: 9.5,
            letterSpacing: 1.2,
            fontWeight: FontWeight.w800,
            color: ThemePalette.of(context)
                .resolve(ReferenceDesign.teacherBody)
                .withValues(alpha: .75),
          ),
        ),
        const SizedBox(height: 10),
        if (records.isEmpty)
          const EmptyState(
            message: 'Belum ada riwayat penguasaan untuk pilihan ini.',
          )
        else
          Container(
            decoration: BoxDecoration(
              color: ThemePalette.of(context)
                  .fill(ThemePalette.of(context).surface),
              borderRadius: ReferenceDesign.panelRadius,
            ),
            child: Column(
              children: [
                for (final record in records)
                  Container(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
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
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${store.studentById(record.studentId)?.name ?? 'Siswa'} · ${_masteryStatus(record.status)}',
                                style: TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w700,
                                  color: ThemePalette.of(context).text,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                '${record.source == 'diagnostik' ? 'Diagnostik' : 'Latihan'} · Tingkat ${record.level} · ${_formatDate(record.recordedAt)}',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: ThemePalette.of(context)
                                      .resolve(ReferenceDesign.teacherBody),
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                record.reason,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11,
                                  color: ThemePalette.of(context)
                                      .resolve(ReferenceDesign.teacherBody)
                                      .withValues(alpha: .8),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          '${record.score}%',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: ThemePalette.of(context)
                                .resolve(ReferenceDesign.teacherDeep),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        const SizedBox(height: 18),
        Text(
          'Grafik dan riwayat memakai catatan penguasaan aktual. Catatan lama tetap tersimpan saat hasil baru masuk.',
          style: TextStyle(
            fontSize: 12,
            height: 1.5,
            color: ThemePalette.of(context)
                .resolve(ReferenceDesign.teacherBody),
          ),
        ),
      ],
    );
  }

  Widget _aspectBar(
    String label,
    int? score, {
    required bool active,
    required VoidCallback onTap,
  }) => InkWell(
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(
        children: [
          SizedBox(
            width: 76,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                color: ThemePalette.of(context).text,
              ),
            ),
          ),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(3),
              child: LinearProgressIndicator(
                value: (score ?? 0) / 100,
                minHeight: 5,
                backgroundColor: ThemePalette.of(context)
                    .fill(ReferenceDesign.teacherTile),
                valueColor: AlwaysStoppedAnimation<Color>(
                  active
                      ? ThemePalette.of(context)
                            .resolve(ReferenceDesign.teacher)
                      : ThemePalette.of(context)
                            .resolve(ReferenceDesign.teacher)
                            .withValues(alpha: .55),
                ),
              ),
            ),
          ),
          SizedBox(
            width: 48,
            child: Text(
              score == null ? '–' : '$score%',
              textAlign: TextAlign.right,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: ThemePalette.of(context)
                    .resolve(ReferenceDesign.teacherDeep),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

Map<String, int> _aspectScores(List<MasteryRecord> all, int? studentId) {
  final latest = <String, Map<int, MasteryRecord>>{};
  for (final record in all) {
    if (studentId != null && record.studentId != studentId) continue;
    final byStudent = latest.putIfAbsent(record.aspect, () => {});
    final existing = byStudent[record.studentId];
    if (existing == null || record.recordedAt.isAfter(existing.recordedAt)) {
      byStudent[record.studentId] = record;
    }
  }
  return {
    for (final entry in latest.entries)
      entry.key:
          (entry.value.values
                      .map((record) => record.score)
                      .reduce((a, b) => a + b) /
                  entry.value.length)
              .round(),
  };
}

List<MasteryPoint> _chartPoints(
  List<MasteryRecord> records, {
  required bool classAverage,
}) {
  final ordered = records.toList()
    ..sort((a, b) => a.recordedAt.compareTo(b.recordedAt));
  if (!classAverage) {
    return [
      for (final record in ordered)
        MasteryPoint(recordedAt: record.recordedAt, score: record.score),
    ];
  }
  final scoresByDate = <DateTime, List<int>>{};
  for (final record in ordered) {
    final date = DateTime(
      record.recordedAt.year,
      record.recordedAt.month,
      record.recordedAt.day,
    );
    scoresByDate.putIfAbsent(date, () => []).add(record.score);
  }
  return [
    for (final entry in scoresByDate.entries)
      MasteryPoint(
        recordedAt: entry.key,
        score: (entry.value.reduce((a, b) => a + b) / entry.value.length)
            .round(),
      ),
  ];
}

String _masteryStatus(String status) => switch (status) {
  'dikuasai' => 'Dikuasai',
  'sedang_berlatih' => 'Sedang berlatih',
  _ => 'Belum dikuasai',
};

String _formatDate(DateTime value) =>
    '${value.day.toString().padLeft(2, '0')}/${value.month.toString().padLeft(2, '0')}/${value.year}';
