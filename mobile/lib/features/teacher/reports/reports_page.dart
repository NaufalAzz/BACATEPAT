import '../../../core/theme/theme_palette.dart';
import '../../../core/api/learning_session.dart';
import '../../../core/api/bacatepat_api.dart';
import '../../../core/components/api_action.dart';
import '../../../core/files/export_file.dart';

import 'package:flutter/material.dart';

import '../../../app/app_session.dart';
import '../../../core/components/reference_design.dart';
import '../../../core/theme/app_tokens.dart';
import '../../student/student_demo_store.dart';
import '../teacher_demo_store.dart';
import '../teacher_widgets.dart';

class ReportsPage extends StatefulWidget {
  const ReportsPage({super.key});

  @override
  State<ReportsPage> createState() => _ReportsPageState();
}

class _ReportsPageState extends State<ReportsPage> {
  String _type = 'Siswa';
  int? _studentId = 1;
  int? _classId = 1;
  DateTimeRange _period = DateTimeRange(
    start: DateTime.now().subtract(const Duration(days: 30)),
    end: DateTime.now(),
  );

  @override
  Widget build(BuildContext context) {
    final store = TeacherDemoStore.instance;
    if (!store.activeStudents.any((item) => item.id == _studentId)) {
      _studentId = store.activeStudents.firstOrNull?.id;
    }
    if (!store.accessibleClasses.any((item) => item.id == _classId)) {
      _classId = store.accessibleClasses.firstOrNull?.id;
    }
    final selectedStudents = store.accessibleStudents
        .where((item) => item.id == _studentId)
        .toList();
    final selectedClasses = store.accessibleClasses
        .where((item) => item.id == _classId)
        .toList();
    final selectedLabel = _type == 'Siswa'
        ? (selectedStudents.isEmpty
              ? 'Pilih siswa'
              : selectedStudents.first.name)
        : (selectedClasses.isEmpty
              ? 'Pilih kelas'
              : selectedClasses.first.name);
    final studentRows = _type == 'Siswa'
        ? store.accessibleStudents
              .where((item) => item.id == _studentId)
              .toList()
        : store.accessibleStudents
              .where((item) => item.classId == _classId && item.active)
              .toList();
    return ListView(
      padding: ReferenceDesign.pagePadding,
      children: [
        TeacherPageHeading(
          section: 'Laporan pembelajaran',
          title: _type == 'Siswa' ? 'Laporan siswa' : 'Laporan kelas',
          subtitle: 'Susun PDF dari data aktual pada periode yang dipilih.',
        ),
        Container(
          padding: const EdgeInsets.fromLTRB(18, 20, 18, 20),
          decoration: BoxDecoration(
            color: ThemePalette.of(context)
                .fill(ThemePalette.of(context).surface),
            borderRadius: ReferenceDesign.panelRadius,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _fieldLabel(context, 'Jenis laporan'),
              DropdownButtonFormField<String>(
                isExpanded: true,
                initialValue: _type,
                decoration: const InputDecoration(isDense: true),
                items: const [
                  DropdownMenuItem(
                    value: 'Siswa',
                    child: Text('Laporan siswa'),
                  ),
                  DropdownMenuItem(
                    value: 'Kelas',
                    child: Text('Laporan kelas'),
                  ),
                ],
                onChanged: (value) => setState(() => _type = value ?? _type),
              ),
              const SizedBox(height: 18),
              _fieldLabel(context, _type == 'Siswa' ? 'Siswa' : 'Kelas'),
              if (_type == 'Siswa')
                DropdownButtonFormField<int>(
                  isExpanded: true,
                  initialValue: _studentId,
                  decoration: const InputDecoration(isDense: true),
                  items: [
                    for (final student in store.activeStudents)
                      DropdownMenuItem(
                        value: student.id,
                        child: Text(
                          '${student.name} · ${store.className(student.classId)}',
                        ),
                      ),
                  ],
                  onChanged: (value) => setState(() => _studentId = value),
                )
              else
                DropdownButtonFormField<int>(
                  isExpanded: true,
                  initialValue: _classId,
                  decoration: const InputDecoration(isDense: true),
                  items: [
                    for (final item in store.accessibleClasses)
                      DropdownMenuItem(value: item.id, child: Text(item.name)),
                  ],
                  onChanged: (value) => setState(() => _classId = value),
                ),
              const SizedBox(height: 18),
              _fieldLabel(context, 'Periode laporan'),
              InkWell(
                key: const ValueKey('report-period'),
                borderRadius: BorderRadius.circular(10),
                onTap: _choosePeriod,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 15,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: ThemePalette.of(context)
                          .stroke(ReferenceDesign.teacherHairline),
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${_formatDate(_period.start)} – ${_formatDate(_period.end)}',
                          style: const TextStyle(fontSize: 14),
                        ),
                      ),
                      Icon(
                        Icons.calendar_today_outlined,
                        size: 18,
                        color: ThemePalette.of(context)
                            .resolve(ReferenceDesign.teacherBody),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Divider(
                height: 1,
                color: ThemePalette.of(context)
                    .resolve(ReferenceDesign.teacherHairline),
              ),
              const SizedBox(height: 16),
              Text(
                'LAPORAN MENCAKUP',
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
              for (final item in const [
                'Hasil diagnostik',
                'Riwayat latihan',
                'Perkembangan per aspek',
                'Evaluasi baca lisan',
              ])
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    children: [
                      Icon(
                        Icons.check_rounded,
                        size: 17,
                        color: ThemePalette.of(context)
                            .resolve(ReferenceDesign.teacher),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          item,
                          style: const TextStyle(fontSize: 13.5),
                        ),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 10),
              Divider(
                height: 1,
                color: ThemePalette.of(context)
                    .resolve(ReferenceDesign.teacherHairline),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  key: const ValueKey('preview-report'),
                  onPressed: studentRows.isEmpty
                      ? null
                      : () => _showPreview(
                          context,
                          selectedLabel,
                          studentRows,
                          store,
                        ),
                  icon: const Icon(Icons.picture_as_pdf_outlined),
                  label: const Text('Buat laporan PDF'),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Text(
          'Ekspor PDF memuat data pembelajaran yang tersimpan di server sesuai periode terpilih.',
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

  Future<void> _choosePeriod() async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(now.year - 2),
      lastDate: now,
      initialDateRange: _period,
      helpText: 'Pilih periode laporan',
    );
    if (picked != null) setState(() => _period = picked);
  }

  void _showPreview(
    BuildContext context,
    String label,
    List<DemoStudent> students,
    TeacherDemoStore store,
  ) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Pratinjau Laporan'),
        content: SizedBox(
          width: 680,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'BacaTepat • ${_type == 'Siswa' ? 'Laporan siswa' : 'Laporan kelas'}',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const Divider(height: AppTokens.space24),
                Text(
                  '$label • ${_formatDate(_period.start)} – ${_formatDate(_period.end)}',
                ),
                const SizedBox(height: AppTokens.space16),
                for (final student in students) ...[
                  Text(
                    student.name,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  Text('Kelas ${store.className(student.classId)}'),
                  if (StudentDemoStore.instance.latestDiagnosticForTeacher(
                        AppSession.teacherId ?? -1,
                        student.id,
                      ) ==
                      null)
                    const Text('Belum menyelesaikan diagnostik.')
                  else
                    for (final score
                        in StudentDemoStore.instance
                            .latestDiagnosticForTeacher(
                              AppSession.teacherId ?? -1,
                              student.id,
                            )!
                            .aspectScores
                            .entries)
                      _ReportLine(
                        icon: Icons.circle,
                        label: aspectLabel(score.key),
                        value: '${score.value}% • ${masteryLabel(score.value)}',
                      ),
                  ..._studentLearningReportLines(
                    store: store,
                    student: student,
                    teacherId: AppSession.teacherId ?? -1,
                    period: _period,
                  ),
                  const SizedBox(height: AppTokens.space12),
                ],
                const Text(
                  'Status kemampuan adalah ringkasan pembelajaran, bukan diagnosis medis.',
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Tutup'),
          ),
          FilledButton.icon(
            onPressed: () async {
              if (!LearningSession.enabled) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Ekspor memerlukan sesi API.')),
                );
                return;
              }
              final scope = _type == 'Siswa' ? 'siswa' : 'kelas';
              final id = _type == 'Siswa' ? _studentId : _classId;
              final saved = await apiAction(context, () async {
                final from = _period.start.toIso8601String().substring(0, 10);
                final to = _period.end.toIso8601String().substring(0, 10);
                final bytes = await LearningSession.api.download(
                  'guru/laporan/$scope/$id?dari=$from&sampai=$to',
                );
                if (bytes.length < 5 ||
                    String.fromCharCodes(bytes.take(5)) != '%PDF-') {
                  throw const ApiError('Berkas laporan tidak valid.', 0);
                }
                await exportPdf(bytes, 'laporan-$scope-$id.pdf');
              });
              if (saved && dialogContext.mounted) Navigator.pop(dialogContext);
            },
            icon: const Icon(Icons.download_outlined),
            label: const Text('Unduh PDF'),
          ),
        ],
      ),
    );
  }
}

List<Widget> _studentLearningReportLines({
  required TeacherDemoStore store,
  required DemoStudent student,
  required int teacherId,
  required DateTimeRange period,
}) {
  final learningStore = StudentDemoStore.instance;
  final mastery = learningStore.latestMasteryForTeacher(teacherId, student.id);
  final recommendations = learningStore.recommendationHistoryForTeacher(
    teacherId,
  );
  final activeRecommendations = recommendations
      .where((item) => item.studentId == student.id && item.status == 'aktif')
      .toList();
  final recommendation = activeRecommendations.isEmpty
      ? null
      : activeRecommendations.last;
  final practice = learningStore.allPracticeHistory
      .where(
        (attempt) =>
            attempt.studentId == student.id &&
            !attempt.finishedAt.isBefore(period.start) &&
            !attempt.finishedAt.isAfter(period.end),
      )
      .toList();
  final records = learningStore
      .masteryHistoryForTeacher(teacherId)
      .where(
        (record) =>
            record.studentId == student.id &&
            !record.recordedAt.isBefore(period.start) &&
            !record.recordedAt.isAfter(period.end),
      );
  return [
    for (final entry in mastery.entries)
      _ReportLine(
        icon: Icons.menu_book_outlined,
        label: 'Penguasaan ${aspectLabel(entry.key)}',
        value: '${entry.value.score}% · ${_reportStatus(entry.value.status)}',
      ),
    _ReportLine(
      icon: Icons.menu_book_outlined,
      label: 'Latihan pada periode',
      value: '${practice.length} percobaan selesai',
    ),
    _ReportLine(
      icon: Icons.show_chart_rounded,
      label: 'Perubahan penguasaan pada periode',
      value: '${records.length} catatan aktual',
    ),
    _ReportLine(
      icon: Icons.lightbulb_outline_rounded,
      label: 'Rekomendasi aktif',
      value: recommendation == null
          ? 'Belum ada'
          : '${store.materialById(recommendation.materialId)?.title ?? 'Materi tidak tersedia'} · ${recommendation.reason}',
    ),
  ];
}

String _reportStatus(String status) => switch (status) {
  'dikuasai' => 'Dikuasai',
  'sedang_berlatih' => 'Sedang berlatih',
  _ => 'Belum dikuasai',
};

Widget _fieldLabel(BuildContext context, String text) => Padding(
  padding: const EdgeInsets.only(bottom: 7),
  child: Text(
    text,
    style: TextStyle(
      fontSize: 12.5,
      fontWeight: FontWeight.w700,
      color: ThemePalette.of(context).resolve(ReferenceDesign.teacherDeep),
    ),
  ),
);

class _ReportLine extends StatelessWidget {
  const _ReportLine({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: AppTokens.space8),
    child: LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 280) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    icon,
                    size: 20,
                    color: ThemePalette.of(context)
                        .resolve(ReferenceDesign.teacher),
                  ),
                  const SizedBox(width: AppTokens.space8),
                  Expanded(child: Text(label)),
                ],
              ),
              Padding(
                padding: const EdgeInsets.only(left: 28, top: AppTokens.space4),
                child: Text(value),
              ),
            ],
          );
        }
        return Row(
          children: [
            Icon(
              icon,
              size: 20,
              color: ThemePalette.of(context).resolve(ReferenceDesign.teacher),
            ),
            const SizedBox(width: AppTokens.space8),
            SizedBox(width: 120, child: Text(label)),
            Expanded(child: Text(value)),
          ],
        );
      },
    ),
  );
}

String _formatDate(DateTime value) =>
    '${value.day.toString().padLeft(2, '0')}/${value.month.toString().padLeft(2, '0')}/${value.year}';
