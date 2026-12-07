import 'package:flutter/material.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../core/components/reference_design.dart';
import '../../teacher/teacher_demo_store.dart';
import '../mastery_history_chart.dart';
import '../student_demo_store.dart';
import '../student_widgets.dart';

class StudentProgressPage extends StatefulWidget {
  const StudentProgressPage({super.key});

  @override
  State<StudentProgressPage> createState() => _StudentProgressPageState();
}

class _StudentProgressPageState extends State<StudentProgressPage> {
  String _aspect = 'suku_kata';

  static const _aspects = ['huruf', 'suku_kata', 'kata', 'kalimat'];

  @override
  void initState() {
    super.initState();
    StudentDemoStore.instance.addListener(_onStoreChanged);
  }

  @override
  void dispose() {
    StudentDemoStore.instance.removeListener(_onStoreChanged);
    super.dispose();
  }

  void _onStoreChanged() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final store = StudentDemoStore.instance;
    final latestMastery = store.latestMasteryByAspect;
    final diagnosticScores = store.diagnosticScores;
    final masteryHistory =
        store.masteryHistory.where((item) => item.aspect == _aspect).toList()
          ..sort((a, b) => a.recordedAt.compareTo(b.recordedAt));
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 26, 20, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _StreakBanner(
            streak: _streakDays(store.activities),
            total: store.activities.length,
          ),
          const SizedBox(height: AppTokens.space16),
          const SizedBox(height: 24),
          const ReferenceEyebrow('JEJAK KEMAJUAN'),
          const SizedBox(height: 8),
          _LevelCard(mastery: latestMastery[_aspect], aspect: _aspect),
          const SizedBox(height: AppTokens.space16),
          _DiagnosticScoresPanel(
            scores: diagnosticScores,
            aspects: _aspects,
            selectedAspect: _aspect,
          ),
          _WeeklyChartCard(records: masteryHistory, aspect: _aspect),
          ExpansionTile(
            title: const Text('Pilih aspek', style: TextStyle(fontSize: 12)),
            children: [
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final aspect in _aspects)
                      Padding(
                        padding: const EdgeInsets.only(right: AppTokens.space8),
                        child: StudentChip(
                          key: ValueKey('progress-aspect-$aspect'),
                          label: aspectLabel(aspect),
                          selected: _aspect == aspect,
                          onTap: () => setState(() => _aspect = aspect),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppTokens.space16),
          StudentPanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                StudentSectionLabel('Perkembangan ${aspectLabel(_aspect)}'),
                const SizedBox(height: AppTokens.space8),
                if (masteryHistory.isEmpty)
                  const Text(
                    'Belum ada riwayat untuk aspek ini.',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: AppTokens.mutedText,
                    ),
                  )
                else
                  MasteryHistoryChart(
                    chartKey: const ValueKey('student-mastery-history-chart'),
                    points: [
                      for (final record in masteryHistory)
                        MasteryPoint(
                          recordedAt: record.recordedAt,
                          score: record.score,
                        ),
                    ],
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppTokens.space16),
          const SizedBox(height: AppTokens.space16),
          _HistoryPanel(records: masteryHistory.reversed.toList()),
          const SizedBox(height: AppTokens.space16),
          _ActivityHistoryPanel(
            records:
                [
                  ...store.practiceHistory.map(
                    (item) => _JournalRecord(
                      key: 'latihan-${item.id}',
                      kind: 'Latihan',
                      title: item.title,
                      aspect: item.aspect,
                      status: item.status == 'selesai'
                          ? 'Selesai'
                          : item.status,
                      score: item.score,
                      date: item.finishedAt,
                      icon: Icons.menu_book_outlined,
                    ),
                  ),
                  ...store.diagnosticHistory.map(
                    (item) => _JournalRecord(
                      key: 'diagnostik-${item.id}',
                      kind: 'Tes Diagnostik',
                      title: item.title,
                      aspect: 'kalimat',
                      status: item.status == 'selesai'
                          ? 'Selesai'
                          : item.status,
                      score: item.score,
                      date: item.finishedAt,
                      icon: Icons.trending_up_rounded,
                    ),
                  ),
                  ...TeacherDemoStore.instance.recordings
                      .where((item) => item.studentId == store.currentStudentId)
                      .map(
                        (item) => _JournalRecord(
                          key: 'baca-${item.id}',
                          kind: 'Baca dengan Suara',
                          title: item.targetText,
                          aspect: item.aspect,
                          status: item.status == 'dievaluasi'
                              ? 'Sudah dinilai'
                              : 'Menunggu penilaian',
                          score:
                              item.accuracyScore == null ||
                                  item.fluencyScore == null
                              ? null
                              : ((item.accuracyScore! + item.fluencyScore!) / 2)
                                    .round(),
                          date: null,
                          icon: Icons.mic_none_rounded,
                        ),
                      ),
                ]..sort((a, b) {
                  if (a.date == null) return b.date == null ? 0 : -1;
                  if (b.date == null) return 1;
                  return b.date!.compareTo(a.date!);
                }),
          ),
        ],
      ),
    );
  }
}

int _streakDays(List<StudentActivity> activities) {
  final days =
      activities
          .map(
            (item) => DateTime(
              item.finishedAt.year,
              item.finishedAt.month,
              item.finishedAt.day,
            ),
          )
          .toSet()
          .toList()
        ..sort((a, b) => b.compareTo(a));
  if (days.isEmpty) return 0;
  var streak = 1;
  for (var i = 1; i < days.length; i++) {
    if (days[i - 1].difference(days[i]).inDays != 1) break;
    streak++;
  }
  return streak;
}

class _StreakBanner extends StatelessWidget {
  const _StreakBanner({required this.streak, required this.total});

  final int streak;
  final int total;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(AppTokens.space20),
    decoration: BoxDecoration(
      color: const Color(0xFFFFF0BD),
      borderRadius: ReferenceDesign.panelRadius,
    ),
    child: Row(
      children: [
        SizedBox(
          width: 104,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'RANGKAIAN BELAJAR',
                style: TextStyle(
                  fontSize: 8.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: .7,
                ),
              ),
              Text(
                '$streak',
                style: const TextStyle(
                  fontSize: 56,
                  height: 1.1,
                  fontWeight: FontWeight.w800,
                  color: AppTokens.warning,
                ),
              ),
              SizedBox(
                width: MediaQuery.sizeOf(context).width < 410 ? 70 : 100,
                child: const Text(
                  'hari berturut-turut',
                  style: TextStyle(fontSize: 14),
                ),
              ),
            ],
          ),
        ),
        Container(height: 116, width: 1, color: AppTokens.accent),
        const SizedBox(width: AppTokens.space16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(
                width: 160,
                child: Text(
                  'Terus bertumbuh!',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: AppTokens.text,
                  ),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Kamu sudah membaca $total kali.',
                style: const TextStyle(
                  fontSize: 14,
                  color: AppTokens.mutedText,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _LevelCard extends StatelessWidget {
  const _LevelCard({required this.mastery, required this.aspect});

  final MasteryRecord? mastery;
  final String aspect;

  String get _status => switch (mastery?.status) {
    'dikuasai' => 'Dikuasai',
    'sedang_berlatih' => 'Sedang berlatih',
    _ => 'Belum dikuasai',
  };

  @override
  Widget build(BuildContext context) {
    final level = (mastery?.level ?? 1).clamp(1, 4);
    final score = mastery?.score ?? 0;
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  aspectLabel(aspect),
                  style: const TextStyle(
                    fontSize: 27,
                    fontWeight: FontWeight.w600,
                    color: AppTokens.text,
                  ),
                ),
              ),
              Text(
                '$score%',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppTokens.text,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppTokens.space20),
          Row(
            children: [
              for (var step = 1; step <= 4; step++) ...[
                if (step > 1)
                  Expanded(
                    child: Container(
                      height: 2,
                      color: step <= level
                          ? AppTokens.primary.withValues(alpha: .35)
                          : AppTokens.outline,
                    ),
                  ),
                _StepDot(step: step, level: level),
              ],
            ],
          ),
          const SizedBox(height: 8),
          const Wrap(
            alignment: WrapAlignment.spaceBetween,
            runSpacing: 8,
            children: [
              Text(
                'Dasar',
                style: TextStyle(fontSize: 12, color: AppTokens.mutedText),
              ),
              Text(
                'Lancar',
                style: TextStyle(fontSize: 12, color: AppTokens.mutedText),
              ),
              Text(
                'Mantap',
                style: TextStyle(fontSize: 12, color: AppTokens.mutedText),
              ),
              Text(
                'Mahir',
                style: TextStyle(fontSize: 12, color: AppTokens.mutedText),
              ),
            ],
          ),
          const SizedBox(height: AppTokens.space16),
          Text(
            _status,
            style: const TextStyle(fontSize: 12, color: AppTokens.mutedText),
          ),
          Center(
            child: Text(
              level >= 4
                  ? 'Kamu sudah di tingkat tertinggi!'
                  : 'Tinggal sedikit lagi untuk naik tingkat!',
              style: const TextStyle(fontSize: 12, color: AppTokens.mutedText),
            ),
          ),
        ],
      ),
    );
  }
}

class _StepDot extends StatelessWidget {
  const _StepDot({required this.step, required this.level});

  final int step;
  final int level;

  @override
  Widget build(BuildContext context) {
    final done = step < level;
    final current = step == level;
    return Container(
      width: 40,
      height: 40,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: done
            ? AppTokens.primary
            : current
            ? AppTokens.accent
            : AppTokens.surface,
        border: Border.all(
          color: done
              ? AppTokens.primary
              : current
              ? AppTokens.accent
              : AppTokens.outline,
        ),
      ),
      child: done
          ? const Icon(Icons.check_rounded, size: 15, color: Colors.white)
          : Text(
              '$step',
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
                color: current ? AppTokens.text : AppTokens.mutedText,
              ),
            ),
    );
  }
}

class _WeeklyChartCard extends StatelessWidget {
  const _WeeklyChartCard({required this.records, required this.aspect});

  final List<MasteryRecord> records;
  final String aspect;

  @override
  Widget build(BuildContext context) {
    final weekly = _weeklyScores(records);
    if (weekly.isEmpty) {
      return StudentPanel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              '4 minggu terakhir',
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: AppTokens.text,
              ),
            ),
            const SizedBox(height: AppTokens.space12),
            const StudentEmptyState(
              message: 'Belum ada data kemajuan untuk aspek ini.',
              icon: Icons.show_chart_outlined,
            ),
          ],
        ),
      );
    }
    return StudentPanel(
      padding: const EdgeInsets.all(AppTokens.space16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '4 minggu terakhir',
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              color: AppTokens.text,
            ),
          ),
          const SizedBox(height: AppTokens.space16),
          SizedBox(
            key: const ValueKey('student-progress-chart'),
            height: 120,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (var i = 0; i < weekly.length; i++)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          if (i == weekly.length - 1)
                            Text(
                              '${weekly[i].score}',
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: AppTokens.text,
                              ),
                            ),
                          const SizedBox(height: 2),
                          Container(
                            height: 90 * weekly[i].score / 100,
                            decoration: BoxDecoration(
                              color: i == weekly.length - 1
                                  ? AppTokens.primary
                                  : const Color(0xFFDCE8EC),
                              borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(4),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppTokens.space8),
          Row(
            children: [
              Text(
                _shortDate(weekly.first.date),
                style: const TextStyle(
                  fontSize: 10.5,
                  color: AppTokens.mutedText,
                ),
              ),
              const Spacer(),
              Text(
                _shortDate(weekly.last.date),
                style: const TextStyle(
                  fontSize: 10.5,
                  color: AppTokens.mutedText,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

List<({DateTime date, int score})> _weeklyScores(List<MasteryRecord> records) {
  if (records.isEmpty) return const [];
  final latest = records.last.recordedAt;
  final buckets = <int, List<int>>{};
  for (final record in records) {
    final weeksAgo = latest.difference(record.recordedAt).inDays ~/ 7;
    if (weeksAgo > 4) continue;
    buckets.putIfAbsent(4 - weeksAgo, () => []).add(record.score);
  }
  return [
    for (final entry in buckets.entries)
      (
        date: latest.subtract(Duration(days: (4 - entry.key) * 7)),
        score: (entry.value.reduce((a, b) => a + b) / entry.value.length)
            .round(),
      ),
  ];
}

const _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'Mei',
  'Jun',
  'Jul',
  'Agu',
  'Sep',
  'Okt',
  'Nov',
  'Des',
];

String _shortDate(DateTime date) => '${date.day} ${_months[date.month - 1]}';

class _DiagnosticScoresPanel extends StatelessWidget {
  const _DiagnosticScoresPanel({
    required this.scores,
    required this.aspects,
    required this.selectedAspect,
  });

  final Map<String, int> scores;
  final List<String> aspects;
  final String selectedAspect;

  @override
  Widget build(BuildContext context) => StudentPanel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const StudentSectionLabel('Hasil tes diagnostik'),
        const SizedBox(height: AppTokens.space8),
        if (scores.isEmpty)
          const Text(
            'Belum ada hasil diagnostik. Selesaikan tes membaca bersama Gurumu.',
            style: TextStyle(fontSize: 12.5, color: AppTokens.mutedText),
          )
        else
          for (final aspect in aspects)
            if (scores.containsKey(aspect))
              StudentProgressBar(
                label: aspectLabel(aspect),
                value: scores[aspect]!,
              ),
        const SizedBox(height: AppTokens.space8),
        Text(
          '${aspectLabel(selectedAspect)}: ${scores[selectedAspect] ?? 0}%',
          style: const TextStyle(fontSize: 11.5, color: AppTokens.mutedText),
        ),
      ],
    ),
  );
}

class _HistoryPanel extends StatelessWidget {
  const _HistoryPanel({required this.records});

  final List<MasteryRecord> records;

  @override
  Widget build(BuildContext context) => StudentPanel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const StudentSectionLabel('Riwayat penguasaan'),
        const SizedBox(height: AppTokens.space8),
        if (records.isEmpty)
          const Text(
            'Belum ada perubahan penguasaan untuk aspek ini.',
            style: TextStyle(fontSize: 12.5, color: AppTokens.mutedText),
          )
        else
          for (final record in records.take(6))
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppTokens.space8),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${record.score}% · ${_statusLabel(record.status)}',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppTokens.text,
                          ),
                        ),
                        Text(
                          '${record.source == 'diagnostik' ? 'Tes diagnostik' : 'Latihan'} · ${_shortDate(record.recordedAt)}',
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: AppTokens.mutedText,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    'Tingkat ${record.level}',
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: AppTokens.mutedText,
                    ),
                  ),
                ],
              ),
            ),
      ],
    ),
  );
}

class _JournalRecord {
  const _JournalRecord({
    required this.key,
    required this.kind,
    required this.title,
    required this.aspect,
    required this.status,
    required this.score,
    required this.date,
    required this.icon,
  });
  final String key;
  final String kind;
  final String title;
  final String aspect;
  final String status;
  final int? score;
  final DateTime? date;
  final IconData icon;
}

class _ActivityHistoryPanel extends StatefulWidget {
  const _ActivityHistoryPanel({required this.records});
  final List<_JournalRecord> records;

  @override
  State<_ActivityHistoryPanel> createState() => _ActivityHistoryPanelState();
}

class _ActivityHistoryPanelState extends State<_ActivityHistoryPanel> {
  String _filter = 'Semua';
  String? _selected;

  @override
  Widget build(BuildContext context) {
    final visible = widget.records
        .where((item) => _filter == 'Semua' || item.kind == _filter)
        .toList(growable: false);
    final matching = visible.where((item) => item.key == _selected);
    final selected = matching.isNotEmpty
        ? matching.first
        : (visible.isEmpty ? null : visible.first);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.fromLTRB(22, 23, 22, 25),
          decoration: const BoxDecoration(
            color: AppTokens.primary,
            borderRadius: BorderRadius.only(
              bottomLeft: Radius.circular(36),
              bottomRight: Radius.circular(8),
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const ReferenceEyebrow(
                      'Jurnal belajar',
                      color: AppTokens.accent,
                      fontSize: 10,
                    ),
                    const SizedBox(height: 5),
                    const Text(
                      'Perjalanan Belajarku',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 27,
                        height: 1.12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 7),
                    Text(
                      'Lihat kembali latihan dan perkembangan membacamu.',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: .88),
                        fontSize: 12,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Container(
                width: 86,
                height: 102,
                decoration: BoxDecoration(
                  color: AppTokens.surface,
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(38),
                    topRight: Radius.circular(38),
                    bottomRight: Radius.circular(8),
                  ),
                  border: Border.all(color: AppTokens.mint, width: 2),
                ),
                child: const Icon(
                  Icons.menu_book_outlined,
                  size: 34,
                  color: AppTokens.primary,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppTokens.space16),
        StudentPanel(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 10),
          child: Wrap(
            spacing: 4,
            runSpacing: 4,
            children: [
              for (final filter in const [
                'Semua',
                'Latihan',
                'Tes Diagnostik',
                'Baca dengan Suara',
              ])
                ChoiceChip(
                  label: Text(filter),
                  selected: _filter == filter,
                  showCheckmark: false,
                  onSelected: (_) => setState(() {
                    _filter = filter;
                    _selected = null;
                  }),
                ),
            ],
          ),
        ),
        const SizedBox(height: AppTokens.space12),
        if (visible.isEmpty)
          const StudentEmptyState(
            message: 'Mulai berlatih untuk melihat perjalanan belajarmu.',
          )
        else ...[
          const ReferenceEyebrow('Aktivitas terbaru', fontSize: 9),
          const SizedBox(height: AppTokens.space8),
          for (final item in visible)
            Material(
              color: selected?.key == item.key
                  ? const Color(0xFFEDF7F1)
                  : Colors.transparent,
              borderRadius: const BorderRadius.only(
                topRight: Radius.circular(22),
                bottomRight: Radius.circular(8),
              ),
              child: InkWell(
                borderRadius: const BorderRadius.only(
                  topRight: Radius.circular(22),
                  bottomRight: Radius.circular(8),
                ),
                onTap: () => setState(() => _selected = item.key),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 13,
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: item.kind == 'Baca dengan Suara'
                              ? AppTokens.coral
                              : item.kind == 'Tes Diagnostik'
                              ? AppTokens.secondary
                              : AppTokens.primary,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(item.icon, color: Colors.white, size: 19),
                      ),
                      const SizedBox(width: 11),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${item.kind} · ${item.date == null ? item.status : _shortDate(item.date!)}',
                              style: const TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.w800,
                                color: AppTokens.primary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              item.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: AppTokens.text,
                              ),
                            ),
                            Text(
                              item.score == null
                                  ? item.status
                                  : '${aspectLabel(item.aspect)} · Skor ${item.score}',
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppTokens.mutedText,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(
                        Icons.chevron_right,
                        color: AppTokens.mutedText,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          if (selected != null) ...[
            const SizedBox(height: AppTokens.space12),
            ReferencePanel(
              padding: EdgeInsets.zero,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(AppTokens.space16),
                    decoration: const BoxDecoration(
                      color: AppTokens.mint,
                      borderRadius: BorderRadius.only(
                        topRight: Radius.circular(27),
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.auto_stories_outlined,
                          color: AppTokens.primary,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const ReferenceEyebrow(
                                'Aktivitas dipilih',
                                fontSize: 8,
                              ),
                              Text(
                                selected.kind,
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                  color: AppTokens.text,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (selected.score != null)
                          Text(
                            '${selected.score}',
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              color: AppTokens.primary,
                            ),
                          ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(AppTokens.space16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const ReferenceEyebrow('Materi', fontSize: 8),
                        const SizedBox(height: 5),
                        Text(
                          selected.title,
                          style: const TextStyle(
                            fontSize: 19,
                            height: 1.25,
                            fontWeight: FontWeight.w700,
                            color: AppTokens.text,
                          ),
                        ),
                        const SizedBox(height: 7),
                        Text(
                          '${selected.date == null ? selected.status : _shortDate(selected.date!)} · ${selected.score == null ? 'Nilai belum tersedia' : 'Skor ${selected.score}'}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppTokens.mutedText,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ],
    );
  }
}

String _statusLabel(String status) => switch (status) {
  'dikuasai' => 'Dikuasai',
  'sedang_berlatih' => 'Sedang berlatih',
  _ => 'Belum dikuasai',
};
