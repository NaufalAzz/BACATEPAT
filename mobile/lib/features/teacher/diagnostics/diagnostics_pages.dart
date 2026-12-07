import '../../../core/api/admin_api.dart';
import '../../../core/components/api_action.dart';

import 'package:flutter/material.dart';

import '../../../core/components/reference_design.dart';
import '../../../core/theme/app_tokens.dart';
import '../../student/student_demo_store.dart';
import '../../../app/app_session.dart';
import '../teacher_demo_store.dart';
import '../teacher_widgets.dart';

class DiagnosticsPage extends StatefulWidget {
  const DiagnosticsPage({super.key});

  @override
  State<DiagnosticsPage> createState() => _DiagnosticsPageState();
}

class _DiagnosticsPageState extends State<DiagnosticsPage> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = TeacherDemoStore.instance;
    final teacherId = AppSession.teacherId;
    final query = _searchController.text.trim().toLowerCase();
    final tests = store.accessibleDiagnostics
        .where((test) => test.title.toLowerCase().contains(query))
        .toList();
    final attempts = teacherId == null
        ? const <DiagnosticAttempt>[]
        : StudentDemoStore.instance.diagnosticHistoryForTeacher(teacherId);
    return ListView(
      padding: ReferenceDesign.pagePadding,
      children: [
        const ReferenceEyebrow('Pemetaan awal', teacher: true),
        const SizedBox(height: 7),
        const Text(
          'Tes diagnostik',
          style: TextStyle(fontSize: 30, height: 1.2, letterSpacing: -1.1),
        ),
        const SizedBox(height: 7),
        const Text(
          'Susun, aktifkan, dan pantau tes per kelas',
          style: TextStyle(fontSize: 13, color: ReferenceDesign.teacherBody),
        ),
        const SizedBox(height: 18),
        Align(
          alignment: Alignment.centerLeft,
          child: FilledButton.icon(
            key: const ValueKey('create-diagnostic'),
            onPressed: () =>
                Navigator.pushNamed(context, '/guru/diagnostik/tambah'),
            icon: const Icon(Icons.add_rounded, size: 18),
            label: const Text('Buat tes'),
            style: FilledButton.styleFrom(
              minimumSize: const Size(0, 50),
              padding: const EdgeInsets.symmetric(horizontal: 18),
              backgroundColor: ReferenceDesign.teacher,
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
        const SizedBox(height: 18),
        TextField(
          controller: _searchController,
          decoration: const InputDecoration(
            hintText: 'Cari judul tes',
            prefixIcon: Icon(Icons.search, size: 20),
          ),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 14),
        if (tests.isEmpty)
          const EmptyState(
            message: 'Belum ada tes diagnostik.',
            icon: Icons.fact_check_outlined,
          ),
        for (final test in tests)
          _DiagnosticRow(
            key: ValueKey('diagnostic-${test.id}'),
            mark: _classMark(store.className(test.classId)),
            title: test.title,
            status: test.status,
            detail: () {
              final done = attempts
                  .where((item) => item.diagnosticId == test.id)
                  .map((item) => item.studentId)
                  .toSet()
                  .length;
              final total = store.accessibleStudents
                  .where(
                    (student) =>
                        student.classId == test.classId && student.active,
                  )
                  .length;
              return test.status == 'draf'
                  ? 'Belum dibagikan'
                  : '$done dari $total selesai';
            }(),
            onTap: () => Navigator.pushNamed(
              context,
              '/guru/diagnostik/hasil',
              arguments: test.id,
            ),
            onActivate: test.status == 'draf'
                ? () => apiAction(
                    context,
                    () => AdminApi.activateDiagnostic(test.id),
                  )
                : null,
          ),
      ],
    );
  }
}

String _classMark(String name) {
  final label = name
      .replaceFirst(RegExp(r'^kelas\s+', caseSensitive: false), '')
      .trim();
  if (label.length <= 4) return label.toUpperCase();
  final words = label.split(RegExp(r'\s+'));
  if (words.first.length <= 4) return words.first.toUpperCase();
  return words.take(3).map((word) => word[0]).join().toUpperCase();
}

class _DiagnosticRow extends StatelessWidget {
  const _DiagnosticRow({
    required this.mark,
    required this.title,
    required this.status,
    required this.detail,
    required this.onTap,
    this.onActivate,
    super.key,
  });

  final String mark, title, status, detail;
  final VoidCallback onTap;
  final VoidCallback? onActivate;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.transparent,
    child: InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: const BoxDecoration(
          border: Border(
            bottom: BorderSide(color: ReferenceDesign.teacherHairline),
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 58,
              height: 62,
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                color: ReferenceDesign.teacherTile,
                borderRadius: ReferenceDesign.tileRadius,
              ),
              child: Text(
                mark,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    status == 'aktif'
                        ? 'AKTIF'
                        : status == 'selesai'
                        ? 'SELESAI'
                        : 'DRAF',
                    style: TextStyle(
                      fontSize: 9.5,
                      letterSpacing: 0.9,
                      fontWeight: FontWeight.w800,
                      color: status == 'aktif'
                          ? ReferenceDesign.teacher
                          : ReferenceDesign.teacherBody,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      height: 1.35,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    detail,
                    style: const TextStyle(
                      fontSize: 12,
                      color: ReferenceDesign.teacherBody,
                    ),
                  ),
                ],
              ),
            ),
            if (onActivate != null)
              TextButton(
                onPressed: onActivate,
                style: TextButton.styleFrom(
                  foregroundColor: ReferenceDesign.teacher,
                  minimumSize: const Size(0, 44),
                ),
                child: const Text(
                  'Aktifkan',
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                ),
              ),
            Icon(
              onActivate != null ? Icons.chevron_right : Icons.arrow_forward,
              size: 19,
              color: ReferenceDesign.teacher,
            ),
          ],
        ),
      ),
    ),
  );
}

class DiagnosticBuilderPage extends StatefulWidget {
  const DiagnosticBuilderPage({super.key});

  @override
  State<DiagnosticBuilderPage> createState() => _DiagnosticBuilderPageState();
}

class _DiagnosticBuilderPageState extends State<DiagnosticBuilderPage> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final Set<int> _selectedQuestions = {};
  late int? _classId;

  @override
  void initState() {
    super.initState();
    final classes = TeacherDemoStore.instance.accessibleClasses;
    _classId = classes.isEmpty ? null : classes.first.id;
  }

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = TeacherDemoStore.instance;
    final grade = _classId == null ? null : store.classById(_classId!)?.grade;
    final questions = store.questions.where(
      (item) =>
          item.type == 'Pilihan ganda' &&
          item.canBeUsedFor('diagnostik', materials: store.materials) &&
          (grade == null || item.level <= grade),
    );
    return ListView(
      padding: const EdgeInsets.all(AppTokens.space16),
      children: [
        const TeacherPageHeading(
          title: 'Buat Tes Diagnostik',
          subtitle: 'Pilih kelas dan soal untuk tes membaca.',
        ),
        TeacherPanel(
          title: 'Informasi tes',
          child: Form(
            key: _formKey,
            child: Column(
              children: [
                TextFormField(
                  controller: _title,
                  decoration: const InputDecoration(labelText: 'Nama tes'),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Nama tes wajib diisi.'
                      : null,
                ),
                const SizedBox(height: AppTokens.space16),
                DropdownButtonFormField<int>(
                  isExpanded: true,
                  initialValue: _classId,
                  decoration: const InputDecoration(labelText: 'Kelas'),
                  items: [
                    for (final item in store.accessibleClasses)
                      DropdownMenuItem(value: item.id, child: Text(item.name)),
                  ],
                  onChanged: (value) => setState(() {
                    _classId = value;
                    _selectedQuestions.clear();
                  }),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppTokens.space16),
        TeacherPanel(
          title: 'Pilih soal',
          child: Column(
            children: [
              for (final question in questions)
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _selectedQuestions.contains(question.id),
                  title: Text(question.prompt),
                  subtitle: Text(aspectLabel(question.aspect)),
                  onChanged: (selected) => setState(() {
                    if (selected == true) {
                      _selectedQuestions.add(question.id);
                    } else {
                      _selectedQuestions.remove(question.id);
                    }
                  }),
                ),
            ],
          ),
        ),
        const SizedBox(height: AppTokens.space20),
        FilledButton(onPressed: _save, child: const Text('Simpan draf')),
      ],
    );
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_classId == null || _selectedQuestions.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pilih kelas dan minimal satu soal.')),
      );
      return;
    }
    final saved = await apiAction(
      context,
      () => AdminApi.addDiagnostic(
        title: _title.text.trim(),
        classId: _classId!,
        questionIds: _selectedQuestions.toList(),
      ),
    );
    if (!saved || !mounted) return;
    Navigator.maybePop(context);
  }
}

class DiagnosticResultsPage extends StatefulWidget {
  const DiagnosticResultsPage({this.diagnosticId, super.key});

  final int? diagnosticId;

  @override
  State<DiagnosticResultsPage> createState() => _DiagnosticResultsPageState();
}

class _DiagnosticResultsPageState extends State<DiagnosticResultsPage> {
  String _query = '';
  String _status = 'Semua status';

  @override
  Widget build(BuildContext context) {
    final store = TeacherDemoStore.instance;
    final diagnostic = widget.diagnosticId == null
        ? null
        : store.diagnostics
              .where((item) => item.id == widget.diagnosticId)
              .isEmpty
        ? null
        : store.diagnostics.firstWhere(
            (item) => item.id == widget.diagnosticId,
          );
    final teacherId = AppSession.teacherId;
    final permittedDiagnostic =
        diagnostic != null &&
        teacherId != null &&
        store.canTeacherAccessClass(teacherId, diagnostic.classId);
    if (!permittedDiagnostic) {
      return ListView(
        padding: const EdgeInsets.all(AppTokens.space16),
        children: const [
          TeacherPageHeading(
            title: 'Hasil Diagnostik',
            subtitle: 'Hasil tes tidak tersedia untuk akun Guru ini.',
          ),
          TeacherPanel(
            child: EmptyState(
              message: 'Akses ke kelas tes ini tidak tersedia.',
            ),
          ),
        ],
      );
    }
    final latestByStudent = <int, DiagnosticAttempt>{};
    for (final attempt
        in StudentDemoStore.instance
            .diagnosticHistoryForTeacher(teacherId)
            .where((item) => item.diagnosticId == diagnostic.id)) {
      final previous = latestByStudent[attempt.studentId];
      if (previous == null || attempt.finishedAt.isAfter(previous.finishedAt)) {
        latestByStudent[attempt.studentId] = attempt;
      }
    }
    final rows = <_DiagnosticStudentResult>[];
    for (final attempt in latestByStudent.values) {
      final student = store.studentById(attempt.studentId);
      if (student == null) continue;
      final status = _diagnosticStatus(attempt.score);
      if (student.name.toLowerCase().contains(_query) &&
          (_status == 'Semua status' || status == _status)) {
        rows.add(_DiagnosticStudentResult(student: student, attempt: attempt));
      }
    }
    rows.sort((a, b) => a.student.name.compareTo(b.student.name));
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        TeacherPageHeading(
          title: 'Hasil Diagnostik',
          subtitle: diagnostic.title,
        ),
        Row(
          children: [
            Expanded(
              child: TextField(
                key: const ValueKey('diagnostic-result-search'),
                onChanged: (value) =>
                    setState(() => _query = value.trim().toLowerCase()),
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.search_rounded, size: 19),
                  hintText: 'Cari siswa...',
                  isDense: true,
                  contentPadding: EdgeInsets.symmetric(vertical: 12),
                ),
              ),
            ),
            const SizedBox(width: 7),
            Expanded(
              child: DropdownButtonFormField<String>(
                key: const ValueKey('diagnostic-result-status'),
                initialValue: _status,
                isExpanded: true,
                decoration: const InputDecoration(
                  isDense: true,
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 12,
                  ),
                ),
                items:
                    const [
                          'Semua status',
                          'Belum dikuasai',
                          'Sedang berlatih',
                          'Dikuasai',
                        ]
                        .map(
                          (value) => DropdownMenuItem(
                            value: value,
                            child: Text(value, overflow: TextOverflow.ellipsis),
                          ),
                        )
                        .toList(),
                onChanged: (value) =>
                    setState(() => _status = value ?? _status),
              ),
            ),
            const SizedBox(width: 7),
            IconButton.filledTonal(
              tooltip: 'Ekspor hasil',
              onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Pratinjau ekspor tersedia sesuai laporan.'),
                ),
              ),
              icon: const Icon(Icons.description_outlined, size: 18),
            ),
          ],
        ),
        const SizedBox(height: AppTokens.space16),
        if (rows.isEmpty)
          const TeacherPanel(
            child: EmptyState(
              message: 'Tidak ada hasil yang cocok dengan pilihan ini.',
            ),
          )
        else
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(color: AppTokens.outline),
              borderRadius: BorderRadius.circular(12),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                Container(
                  color: const Color(0xFFF2F6F5),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 12,
                  ),
                  child: const Row(
                    children: [
                      Expanded(
                        flex: 4,
                        child: Text(
                          'SISWA',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: _resultHeaderStyle,
                        ),
                      ),
                      Expanded(
                        child: Text(
                          'HURUF',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: _resultHeaderStyle,
                        ),
                      ),
                      Expanded(
                        flex: 2,
                        child: Text(
                          'SUKU KATA',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: _resultHeaderStyle,
                        ),
                      ),
                      Expanded(
                        child: Text(
                          'KATA',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: _resultHeaderStyle,
                        ),
                      ),
                      Expanded(
                        flex: 2,
                        child: Text(
                          'KALIMAT',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: _resultHeaderStyle,
                        ),
                      ),
                    ],
                  ),
                ),
                for (var index = 0; index < rows.length; index++) ...[
                  InkWell(
                    onTap: () => Navigator.pushNamed(
                      context,
                      '/guru/siswa/detail',
                      arguments: rows[index].student.id,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 13,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            flex: 4,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  rows[index].student.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    color: AppTokens.text,
                                  ),
                                ),
                                Text(
                                  store.className(rows[index].student.classId),
                                  style: const TextStyle(
                                    fontSize: 9,
                                    color: AppTokens.mutedText,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          for (final aspect in const [
                            'huruf',
                            'suku_kata',
                            'kata',
                            'kalimat',
                          ])
                            Expanded(
                              flex: aspect == 'suku_kata' || aspect == 'kalimat'
                                  ? 2
                                  : 1,
                              child: Text(
                                '${rows[index].attempt.aspectScores[aspect] ?? 0}',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color:
                                      (rows[index]
                                                  .attempt
                                                  .aspectScores[aspect] ??
                                              0) <
                                          60
                                      ? AppTokens.coral
                                      : AppTokens.text,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  if (index < rows.length - 1)
                    const Divider(height: 1, color: AppTokens.outline),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

class _DiagnosticStudentResult {
  const _DiagnosticStudentResult({
    required this.student,
    required this.attempt,
  });

  final DemoStudent student;
  final DiagnosticAttempt attempt;
}

String _diagnosticStatus(int score) => score < 60
    ? 'Belum dikuasai'
    : score < 80
    ? 'Sedang berlatih'
    : 'Dikuasai';

const _resultHeaderStyle = TextStyle(
  fontSize: 8,
  fontWeight: FontWeight.w800,
  color: AppTokens.mutedText,
);
