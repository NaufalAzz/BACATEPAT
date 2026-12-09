import '../../../core/theme/theme_palette.dart';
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
        Text(
          'Susun, aktifkan, dan pantau tes per kelas',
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
            key: const ValueKey('create-diagnostic'),
            onPressed: () =>
                Navigator.pushNamed(context, '/guru/diagnostik/tambah'),
            icon: const Icon(Icons.add_rounded, size: 18),
            label: const Text('Buat tes'),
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
                          ? ThemePalette.of(context)
                                .resolve(ReferenceDesign.teacher)
                          : ThemePalette.of(context)
                                .resolve(ReferenceDesign.teacherBody),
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
                    style: TextStyle(
                      fontSize: 12,
                      color: ThemePalette.of(context)
                          .resolve(ReferenceDesign.teacherBody),
                    ),
                  ),
                ],
              ),
            ),
            if (onActivate != null)
              TextButton(
                onPressed: onActivate,
                style: TextButton.styleFrom(
                  foregroundColor: ThemePalette.of(context)
                      .resolve(ReferenceDesign.teacher),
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
              color: ThemePalette.of(context).resolve(ReferenceDesign.teacher),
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
  final _search = TextEditingController();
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
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = TeacherDemoStore.instance;
    final grade = _classId == null ? null : store.classById(_classId!)?.grade;
    final query = _search.text.trim().toLowerCase();
    final bank = store.questions
        .where(
          (item) =>
              item.canBeUsedFor('diagnostik', materials: store.materials) &&
              (grade == null || item.level <= grade),
        )
        .toList();
    final questions = bank.where((item) {
      if (query.isEmpty) return true;
      return item.prompt.toLowerCase().contains(query) ||
          aspectLabel(item.aspect).toLowerCase().contains(query);
    }).toList();
    final picked = store.questions
        .where((item) => _selectedQuestions.contains(item.id))
        .toList();
    return Form(
      key: _formKey,
      child: ListView(
        padding: ReferenceDesign.pagePadding,
        children: [
          TeacherPageHeading(
            section: 'Penyusunan tes',
            title: 'Tes diagnostik baru',
            subtitle:
                'Tes aktif harus memiliki soal disetujui untuk keempat aspek.',
            titleSize: 26,
            onBack: () => Navigator.maybePop(context),
          ),
          Container(
            decoration: BoxDecoration(
              color: ThemePalette.of(context)
                  .fill(ThemePalette.of(context).surface),
              borderRadius: ReferenceDesign.tileRadius,
              border: Border.all(
                color: ThemePalette.of(context)
                    .stroke(ReferenceDesign.teacherHairline),
              ),
            ),
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const ReferenceFieldLabel('Judul tes', compact: true),
                TextFormField(
                  controller: _title,
                  decoration: const InputDecoration(
                    hintText: 'Contoh: Diagnostik awal 1A',
                  ),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Nama tes wajib diisi.'
                      : null,
                ),
                const SizedBox(height: 14),
                const ReferenceFieldLabel('Kelas', compact: true),
                DropdownButtonFormField<int>(
                  isExpanded: true,
                  initialValue: _classId,
                  items: [
                    for (final item in store.accessibleClasses)
                      DropdownMenuItem(value: item.id, child: Text(item.name)),
                  ],
                  onChanged: (value) => setState(() {
                    _classId = value;
                    _selectedQuestions.clear();
                  }),
                ),
                const SizedBox(height: 16),
                Container(
                  height: 1,
                  color: ThemePalette.of(context)
                      .fill(ReferenceDesign.teacherHairline),
                ),
                const SizedBox(height: 14),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    SizedBox(
                      width: 58,
                      child: Text(
                        'Bank\nsoal\ndisetujui',
                        style: TextStyle(
                          fontSize: 13,
                          height: 1.35,
                          fontWeight: FontWeight.w700,
                          color: ThemePalette.of(context)
                              .resolve(ReferenceDesign.teacherDeep),
                        ),
                      ),
                    ),
                    Expanded(
                      child: TextField(
                        key: const ValueKey('diagnostic-question-search'),
                        controller: _search,
                        decoration: const InputDecoration(
                          hintText: 'Cari soal',
                          prefixIcon: Icon(Icons.search, size: 20),
                          isDense: true,
                        ),
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                if (bank.isEmpty)
                  Padding(
                    padding: EdgeInsets.symmetric(vertical: 18),
                    child: Text(
                      'Setujui soal di bank soal terlebih dahulu.',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: ThemePalette.of(context)
                            .resolve(ReferenceDesign.teacherBody),
                      ),
                    ),
                  ),
                for (final question in questions)
                  _BankRow(
                    question: question,
                    selected: _selectedQuestions.contains(question.id),
                    onToggle: () => setState(() {
                      if (!_selectedQuestions.remove(question.id)) {
                        _selectedQuestions.add(question.id);
                      }
                    }),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Container(
            decoration: BoxDecoration(
              color: ThemePalette.of(context).fill(ReferenceDesign.teacherTint),
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(8),
                topRight: Radius.circular(30),
                bottomLeft: Radius.circular(8),
                bottomRight: Radius.circular(8),
              ),
            ),
            padding: const EdgeInsets.fromLTRB(18, 20, 18, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'SUSUNAN TES',
                  style: TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1,
                    color: ThemePalette.of(context)
                        .resolve(ReferenceDesign.teacherBody),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '${picked.length} soal dipilih',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                    color: ThemePalette.of(context)
                        .resolve(ReferenceDesign.teacherDeep),
                  ),
                ),
                const SizedBox(height: 10),
                if (picked.isEmpty)
                  Padding(
                    padding: EdgeInsets.only(bottom: 6),
                    child: Text(
                      'Pilih soal dari bank untuk menyusun tes.',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: ThemePalette.of(context)
                            .resolve(ReferenceDesign.teacherBody),
                      ),
                    ),
                  ),
                for (final (index, entry) in _groupByAspect(
                  picked,
                ).entries.indexed)
                  Container(
                    padding: const EdgeInsets.symmetric(vertical: 10),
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
                          width: 24,
                          height: 24,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: ThemePalette.of(context)
                                .fill(ReferenceDesign.teacher),
                            shape: BoxShape.circle,
                          ),
                          child: Text(
                            '${index + 1}',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: ThemePalette.of(context).tone(0xFFFFFFFF),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            '${aspectLabel(entry.key)} · ${entry.value} soal',
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              color: ThemePalette.of(context)
                                  .resolve(ReferenceDesign.teacherDeep),
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Hapus aspek ini',
                          visualDensity: VisualDensity.compact,
                          onPressed: () => setState(() {
                            _selectedQuestions.removeWhere(
                              (id) => store.questions.any(
                                (item) =>
                                    item.id == id && item.aspect == entry.key,
                              ),
                            );
                          }),
                          icon: const Icon(Icons.more_horiz_rounded, size: 18),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    key: const ValueKey('save-diagnostic'),
                    onPressed: _save,
                    icon: const Icon(Icons.check_rounded, size: 18),
                    label: const Text(
                      'Simpan tes',
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    style: FilledButton.styleFrom(
                      foregroundColor: ThemePalette.of(context).dark
                          ? ThemePalette.of(context).background
                          : null,
                      minimumSize: const Size(0, 48),
                      backgroundColor: ThemePalette.of(context)
                          .actionFill(ReferenceDesign.teacher),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Map<String, int> _groupByAspect(List<DemoQuestion> picked) {
    final result = <String, int>{};
    for (final question in picked) {
      result.update(question.aspect, (value) => value + 1, ifAbsent: () => 1);
    }
    return result;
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

class _BankRow extends StatelessWidget {
  const _BankRow({
    required this.question,
    required this.selected,
    required this.onToggle,
  });

  final DemoQuestion question;
  final bool selected;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final oral = question.type != 'Pilihan ganda';
    return InkWell(
      onTap: onToggle,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 11),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: ThemePalette.of(context)
                  .stroke(ReferenceDesign.teacherHairline),
            ),
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 34,
              height: 34,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: oral
                    ? ThemePalette.of(context).fillTone(0xFFF9E4DF)
                    : ThemePalette.of(context)
                          .fill(ReferenceDesign.teacherTile),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                oral ? 'BL' : 'PG',
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  color: oral
                      ? ThemePalette.of(context).tone(0xFFA86614)
                      : ThemePalette.of(context)
                            .resolve(ReferenceDesign.teacherDeep),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    question.prompt,
                    style: TextStyle(
                      fontSize: 14,
                      height: 1.35,
                      fontWeight: FontWeight.w700,
                      color: ThemePalette.of(context)
                          .resolve(ReferenceDesign.teacherDeep),
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${oral ? 'Baca lisan' : 'Pilihan ganda'} · ${aspectLabel(question.aspect)}',
                    style: TextStyle(
                      fontSize: 11.5,
                      color: ThemePalette.of(context)
                          .resolve(ReferenceDesign.teacherBody),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(
              selected ? Icons.check_circle_rounded : Icons.add_rounded,
              size: selected ? 22 : 20,
              color: selected
                  ? ThemePalette.of(context).resolve(ReferenceDesign.teacher)
                  : ThemePalette.of(context)
                        .resolve(ReferenceDesign.teacherBody),
            ),
          ],
        ),
      ),
    );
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
              color: ThemePalette.of(context).fillTone(0xFFFFFFFF),
              border: Border.all(
                color: ThemePalette.of(context)
                    .stroke(ReferenceDesign.teacherHairline),
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                Container(
                  color: ThemePalette.of(context)
                      .fill(ReferenceDesign.teacherTint),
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
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    color: ThemePalette.of(context).text,
                                  ),
                                ),
                                Text(
                                  store.className(rows[index].student.classId),
                                  style: TextStyle(
                                    fontSize: 9,
                                    color: ThemePalette.of(context)
                                        .resolve(ReferenceDesign.teacherBody),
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
                                      ? ThemePalette.of(context).coral
                                      : ThemePalette.of(context).text,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  if (index < rows.length - 1)
                    Divider(
                      height: 1,
                      color: ThemePalette.of(context)
                          .resolve(ReferenceDesign.teacherHairline),
                    ),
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
  color: ReferenceDesign.teacherBody,
);
