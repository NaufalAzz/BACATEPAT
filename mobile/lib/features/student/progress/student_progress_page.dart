import '../../../core/theme/theme_palette.dart';

import 'package:flutter/material.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../core/components/reference_design.dart';
import '../../teacher/teacher_demo_store.dart';
import '../mastery_history_chart.dart';
import '../student_demo_store.dart';
import '../student_widgets.dart';
import '../adaptive_learning_card.dart';
import 'student_progress_chart.dart';

String _progressAspectLabel(String code) =>
    const {
      'huruf': 'Huruf',
      'suku_kata': 'Suku kata',
      'kata': 'Kata',
      'kalimat': 'Kalimat',
    }[code] ??
    code;

class StudentProgressPage extends StatefulWidget {
  const StudentProgressPage({super.key});

  @override
  State<StudentProgressPage> createState() => _StudentProgressPageState();
}

class _StudentProgressPageState extends State<StudentProgressPage> {
  String _aspect = 'huruf';

  static const _aspects = ['huruf', 'suku_kata', 'kata', 'kalimat'];

  @override
  void initState() {
    super.initState();
    final history = StudentDemoStore.instance.masteryHistory.toList()
      ..sort((a, b) => a.recordedAt.compareTo(b.recordedAt));
    if (history.isNotEmpty && _aspects.contains(history.last.aspect)) {
      _aspect = history.last.aspect;
    }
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
    final pendingRecordings = TeacherDemoStore.instance.recordings
        .where(
          (item) =>
              item.studentId == store.currentStudentId &&
              item.status != 'dievaluasi',
        )
        .length;
    final latestMastery = store.latestMasteryByAspect;
    final diagnosticScores = store.diagnosticScores;
    final masteryHistory =
        store.masteryHistory.where((item) => item.aspect == _aspect).toList()
          ..sort((a, b) {
            final time = a.recordedAt.compareTo(b.recordedAt);
            return time == 0 ? a.id.compareTo(b.id) : time;
          });
    final journalRecords =
        <_JournalRecord>[
          ...store.practiceHistory.map(
            (item) => _JournalRecord(
              key: 'latihan-${item.id}',
              kind: 'Latihan',
              title: item.title,
              aspect: item.aspect,
              status: item.status == 'selesai' ? 'Selesai' : item.status,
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
              status: item.status == 'selesai' ? 'Selesai' : item.status,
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
                  score: item.accuracyScore == null || item.fluencyScore == null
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
        });
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 26, 20, 32),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1080),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const ReferenceEyebrow('JEJAK BELAJARMU'),
              const SizedBox(height: 8),
              const Text(
                'Kemajuan membacaku',
                style: TextStyle(
                  fontSize: 28,
                  height: 1.2,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Lihat hasil belajarmu, satu langkah setiap hari.',
                style: TextStyle(
                  color: ThemePalette.of(context).mutedText,
                  height: 1.5,
                ),
              ),
              AdaptiveLearningCard(key: ValueKey('adaptive-progress-${store.masteryHistory.length}'), compact: true, showMistakes: true),
              if (pendingRecordings > 0) ...[
                const SizedBox(height: 12),
                Semantics(
                  liveRegion: true,
                  child: Text(
                    '$pendingRecordings rekaman menunggu penilaian guru. Belum ada nilai untuk ditampilkan pada grafik.',
                    style: TextStyle(
                      color: ThemePalette.of(context).mutedText,
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 24),
              LayoutBuilder(
                builder: (context, bounds) {
                  final history = _ProgressHistoryPanel(
                    records: masteryHistory,
                    aspect: _aspect,
                    onAspectChanged: (value) => setState(() => _aspect = value),
                  );
                  final overview = _LatestScoresPanel(mastery: latestMastery);
                  return bounds.maxWidth >= 760
                      ? Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(flex: 3, child: history),
                            const SizedBox(width: 24),
                            Expanded(flex: 2, child: overview),
                          ],
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            history,
                            const SizedBox(height: 18),
                            overview,
                          ],
                        );
                },
              ),
              const SizedBox(height: 24),
              _StreakBanner(
                streak: _streakDays(store.activities),
                total: store.activities.length,
              ),
              const SizedBox(height: 24),
              _DiagnosticScoresPanel(
                scores: diagnosticScores,
                aspects: _aspects,
                selectedAspect: _aspect,
              ),
              const SizedBox(height: 16),
              _HistoryPanel(records: masteryHistory.reversed.toList()),
              const SizedBox(height: 24),
              _ActivityHistoryPanel(records: journalRecords),
            ],
          ),
        ),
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
      color: ThemePalette.of(context).fillTone(0xFFFFF0BD),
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
                style: TextStyle(
                  fontSize: 56,
                  height: 1.1,
                  fontWeight: FontWeight.w800,
                  color: ThemePalette.of(context).warning,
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
        Container(
          height: 116,
          width: 1,
          color: ThemePalette.of(context).fill(ThemePalette.of(context).accent),
        ),
        const SizedBox(width: AppTokens.space16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 160,
                child: Text(
                  'Terus bertumbuh!',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: ThemePalette.of(context).text,
                  ),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Kamu sudah membaca $total kali.',
                style: TextStyle(
                  fontSize: 14,
                  color: ThemePalette.of(context).mutedText,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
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
          Text(
            'Belum ada hasil diagnostik. Selesaikan tes membaca bersama Gurumu.',
            style: TextStyle(
              fontSize: 12.5,
              color: ThemePalette.of(context).mutedText,
            ),
          )
        else
          for (final aspect in aspects)
            if (scores.containsKey(aspect))
              StudentProgressBar(
                label: _progressAspectLabel(aspect),
                value: scores[aspect]!,
              ),
        const SizedBox(height: AppTokens.space8),
        Text(
          '${_progressAspectLabel(selectedAspect)}: ${scores.containsKey(selectedAspect) ? '${scores[selectedAspect]}%' : 'Belum ada hasil'}',
          style: TextStyle(
            fontSize: 11.5,
            color: ThemePalette.of(context).mutedText,
          ),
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
          Text(
            'Belum ada perubahan penguasaan untuk aspek ini.',
            style: TextStyle(
              fontSize: 12.5,
              color: ThemePalette.of(context).mutedText,
            ),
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
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: ThemePalette.of(context).text,
                          ),
                        ),
                        Text(
                          '${record.source == 'diagnostik' ? 'Tes diagnostik' : 'Latihan'} · ${_shortDate(record.recordedAt)}',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: ThemePalette.of(context).mutedText,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    'Tingkat ${record.level}',
                    style: TextStyle(
                      fontSize: 11.5,
                      color: ThemePalette.of(context).mutedText,
                    ),
                  ),
                ],
              ),
            ),
      ],
    ),
  );
}

class _ProgressHistoryPanel extends StatelessWidget {
  const _ProgressHistoryPanel({
    required this.records,
    required this.aspect,
    required this.onAspectChanged,
  });
  final List<MasteryRecord> records;
  final String aspect;
  final ValueChanged<String> onAspectChanged;

  @override
  Widget build(BuildContext context) {
    final valid = records
        .where((row) => row.score >= 0 && row.score <= 100)
        .toList();
    final latest = valid.lastOrNull;
    final color = ThemePalette.of(context)
        .resolve(studentAspectColors[aspect]!);
    return StudentPanel(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            label: 'Pilih aspek membaca',
            child: LayoutBuilder(
              builder: (context, bounds) => Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final code in _StudentProgressPageState._aspects)
                    SizedBox(
                      width:
                          (bounds.maxWidth -
                              (bounds.maxWidth >= 460 ? 18 : 6)) /
                          (bounds.maxWidth >= 460 ? 4 : 2),
                      child: Semantics(
                        selected: aspect == code,
                        child: TextButton(
                          key: ValueKey('progress-aspect-$code'),
                          onPressed: () => onAspectChanged(code),
                          style: TextButton.styleFrom(
                            minimumSize: const Size(0, 44),
                            foregroundColor: aspect == code
                                ? color
                                : ThemePalette.of(context).mutedText,
                            backgroundColor: aspect == code
                                ? color.withValues(alpha: .09)
                                : Colors.transparent,
                            side: BorderSide(
                              color: aspect == code
                                  ? color
                                  : Colors.transparent,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          child: Text(
                            _progressAspectLabel(code),
                            style: TextStyle(
                              fontSize: 13,
                              decoration: aspect == code
                                  ? TextDecoration.underline
                                  : TextDecoration.none,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          Divider(height: 1, color: ThemePalette.of(context).outline),
          const SizedBox(height: 20),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ReferenceEyebrow(
                      'HASIL ${_progressAspectLabel(aspect).toUpperCase()}',
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Jejak belajarku',
                      style: TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.w600,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    latest == null ? '—' : '${latest.score}%',
                    style: TextStyle(
                      fontSize: 30,
                      height: 1.2,
                      fontWeight: FontWeight.w600,
                      color: color,
                    ),
                  ),
                  Text(
                    latest == null ? 'belum ada nilai' : 'hasil terakhir',
                    style: TextStyle(
                      fontSize: 11,
                      color: ThemePalette.of(context).mutedText,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Container(
                width: 9,
                height: 9,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Nilai ${_progressAspectLabel(aspect)} · skala 0–100%',
                  style: TextStyle(
                    fontSize: 12,
                    color: ThemePalette.of(context).mutedText,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          StudentProgressChart(
            points: [
              for (final row in valid)
                MasteryPoint(recordedAt: row.recordedAt, score: row.score),
            ],
            aspectLabel: _progressAspectLabel(aspect),
            color: color,
          ),
        ],
      ),
    );
  }
}

class _LatestScoresPanel extends StatelessWidget {
  const _LatestScoresPanel({required this.mastery});
  final Map<String, MasteryRecord> mastery;

  @override
  Widget build(BuildContext context) => StudentPanel(
    padding: const EdgeInsets.all(22),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const ReferenceEyebrow('HASIL TERAKHIR'),
        const SizedBox(height: 8),
        const Text(
          'Empat langkah membaca',
          style: TextStyle(
            fontSize: 20,
            height: 1.3,
            fontWeight: FontWeight.w600,
          ),
        ),
        for (final entry in _StudentProgressPageState._aspects.indexed) ...[
          const SizedBox(height: 22),
          Builder(
            builder: (context) {
              final row = mastery[entry.$2];
              final valid = row != null && row.score >= 0 && row.score <= 100;
              final color = ThemePalette.of(context)
                  .resolve(studentAspectColors[entry.$2]!);
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 30,
                    height: 30,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: .1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '${entry.$1 + 1}',
                      style: TextStyle(
                        color: color,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                _progressAspectLabel(entry.$2),
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              valid ? '${row.score}%' : '—',
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 9),
                        ExcludeSemantics(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: valid ? row.score / 100 : 0,
                              color: color,
                              backgroundColor: ThemePalette.of(context).outline
                                  .withValues(alpha: .5),
                              minHeight: 6,
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          valid
                              ? studentChartDate(row.recordedAt)
                              : 'Belum ada hasil',
                          style: TextStyle(
                            fontSize: 11,
                            color: ThemePalette.of(context).mutedText,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ],
        const SizedBox(height: 20),
        Text(
          'Nilai 0% tetap hasil belajar. Tanda — berarti nilai belum tersedia.',
          style: TextStyle(
            fontSize: 12,
            height: 1.6,
            color: ThemePalette.of(context).mutedText,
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
          decoration: BoxDecoration(
            color: ThemePalette.of(context).dark
                ? ThemePalette.of(context).featuredSurface
                : ThemePalette.of(context)
                      .fill(ThemePalette.of(context).primary),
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
                    ReferenceEyebrow(
                      'Jurnal belajar',
                      color: ThemePalette.of(context).accent,
                      fontSize: 10,
                    ),
                    const SizedBox(height: 5),
                    Text(
                      'Perjalanan Belajarku',
                      style: TextStyle(
                        color: ThemePalette.of(context).tone(0xFFFFFFFF),
                        fontSize: 27,
                        height: 1.12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 7),
                    Text(
                      'Lihat kembali latihan dan perkembangan membacamu.',
                      style: TextStyle(
                        color: ThemePalette.of(context)
                            .tone(0xFFFFFFFF)
                            .withValues(alpha: .88),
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
                  color: ThemePalette.of(context)
                      .fill(ThemePalette.of(context).surface),
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(38),
                    topRight: Radius.circular(38),
                    bottomRight: Radius.circular(8),
                  ),
                  border: Border.all(
                    color: ThemePalette.of(context).mint,
                    width: 2,
                  ),
                ),
                child: Icon(
                  Icons.menu_book_outlined,
                  size: 34,
                  color: ThemePalette.of(context).primary,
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
                  ? ThemePalette.of(context).fillTone(0xFFEDF7F1)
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
                              ? ThemePalette.of(context)
                                    .fill(ThemePalette.of(context).coral)
                              : item.kind == 'Tes Diagnostik'
                              ? ThemePalette.of(context)
                                    .fill(ThemePalette.of(context).secondary)
                              : ThemePalette.of(context)
                                    .fill(ThemePalette.of(context).primary),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          item.icon,
                          color: ThemePalette.of(context).tone(0xFFFFFFFF),
                          size: 19,
                        ),
                      ),
                      const SizedBox(width: 11),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${item.kind} · ${item.date == null ? item.status : _shortDate(item.date!)}',
                              style: TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.w800,
                                color: ThemePalette.of(context).primary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              item.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: ThemePalette.of(context).text,
                              ),
                            ),
                            Text(
                              item.score == null
                                  ? item.status
                                  : '${_progressAspectLabel(item.aspect)} · Skor ${item.score}',
                              style: TextStyle(
                                fontSize: 11,
                                color: ThemePalette.of(context).mutedText,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        Icons.chevron_right,
                        color: ThemePalette.of(context).mutedText,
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
                    decoration: BoxDecoration(
                      color: ThemePalette.of(context)
                          .fill(ThemePalette.of(context).mint),
                      borderRadius: BorderRadius.only(
                        topRight: Radius.circular(27),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.auto_stories_outlined,
                          color: ThemePalette.of(context).primary,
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
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                  color: ThemePalette.of(context).text,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (selected.score != null)
                          Text(
                            '${selected.score}',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              color: ThemePalette.of(context).primary,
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
                          style: TextStyle(
                            fontSize: 19,
                            height: 1.25,
                            fontWeight: FontWeight.w700,
                            color: ThemePalette.of(context).text,
                          ),
                        ),
                        const SizedBox(height: 7),
                        Text(
                          '${selected.date == null ? selected.status : _shortDate(selected.date!)} · ${selected.score == null ? 'Nilai belum tersedia' : 'Skor ${selected.score}'}',
                          style: TextStyle(
                            fontSize: 12,
                            color: ThemePalette.of(context).mutedText,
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
