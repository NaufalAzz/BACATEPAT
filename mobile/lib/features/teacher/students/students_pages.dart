import '../../../core/api/learning_session.dart';
import '../../../core/api/admin_api.dart';
import '../../../core/components/api_action.dart';

import 'package:flutter/material.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../app/app_session.dart';
import '../../student/student_demo_store.dart';
import '../teacher_demo_store.dart';
import '../teacher_widgets.dart';
import '../../../core/components/reference_design.dart';
import '../../../core/components/reference_teacher_rows.dart';

class StudentsPage extends StatefulWidget {
  const StudentsPage({super.key});

  @override
  State<StudentsPage> createState() => _StudentsPageState();
}

class _StudentsPageState extends State<StudentsPage> {
  final _searchController = TextEditingController();
  int? _classFilter;
  bool _showInactive = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }


  int? _scoreFor(int studentId) {
    final latest = <String, MasteryRecord>{};
    for (final record in StudentDemoStore.instance
        .masteryHistoryForTeacher(AppSession.teacherId ?? -1)
        .where((item) => item.studentId == studentId)) {
      final current = latest[record.aspect];
      if (current == null || current.recordedAt.isBefore(record.recordedAt)) {
        latest[record.aspect] = record;
      }
    }
    if (latest.isEmpty) return null;
    return (latest.values.map((item) => item.score).reduce((a, b) => a + b) /
            latest.length)
        .round();
  }

  @override
  Widget build(BuildContext context) {
    final store = TeacherDemoStore.instance;
    final query = _searchController.text.trim().toLowerCase();
    final filtered = store.accessibleStudents.where((student) {
      final matchesQuery =
          student.name.toLowerCase().contains(query) ||
          student.username.toLowerCase().contains(query);
      return matchesQuery &&
          (_classFilter == null || student.classId == _classFilter) &&
          (_showInactive || student.active);
    }).toList();
    final scores = {
      for (final student in store.accessibleStudents)
        student.id: _scoreFor(student.id),
    };
    final activeCount = store.accessibleStudents.where((s) => s.active).length;
    return ListView(
      padding: ReferenceDesign.pagePadding,
      children: [
        const ReferenceEyebrow('Data kelas', teacher: true),
        const SizedBox(height: 7),
        const Text(
          'Semua siswa',
          style: TextStyle(fontSize: 30, height: 1.2, letterSpacing: -1.1),
        ),
        const SizedBox(height: 7),
        Text(
          '$activeCount siswa aktif di ${store.accessibleClasses.length} kelas',
          style: const TextStyle(
            fontSize: 13,
            color: ReferenceDesign.teacherBody,
          ),
        ),
        const SizedBox(height: 18),
        Align(
          alignment: Alignment.centerLeft,
          child: FilledButton.icon(
            key: const ValueKey('add-student'),
            onPressed: () => Navigator.pushNamed(context, '/guru/siswa/form'),
            icon: const Icon(Icons.add_rounded, size: 18),
            label: const Text('Tambah siswa'),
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
          key: const ValueKey('reference-student-search'),
          controller: _searchController,
          decoration: const InputDecoration(
            hintText: 'Cari nama atau NIS siswa',
            prefixIcon: Icon(Icons.search, size: 20),
          ),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            for (final item in [null, ...store.accessibleClasses])
              Expanded(
                child: InkWell(
                  onTap: () => setState(() => _classFilter = item?.id),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      border: Border(
                        bottom: BorderSide(
                          color: _classFilter == item?.id
                              ? ReferenceDesign.teacher
                              : ReferenceDesign.teacherHairline,
                          width: _classFilter == item?.id ? 2.5 : 1,
                        ),
                      ),
                    ),
                    child: Text(
                      item?.name ?? 'Semua kelas',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13.5,
                        color: _classFilter == item?.id
                            ? ReferenceDesign.teacher
                            : ReferenceDesign.teacherBody,
                        fontWeight: _classFilter == item?.id
                            ? FontWeight.w700
                            : FontWeight.w400,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 14),
        if (filtered.isEmpty)
          const EmptyState(
            message: 'Belum ada siswa yang cocok dengan pencarian ini.',
            icon: Icons.search_off_rounded,
          )
        else
          for (final item in filtered)
            ReferencePersonRow(
              key: ValueKey('reference-student-${item.id}'),
              name: item.name,
              subtitle: 'Kelas · ${store.className(item.classId)}',
              score: scores[item.id],
              active: item.active,
              support: StudentDemoStore.instance.needsSupportForStudent(
                item.id,
              ),
              onTap: () => Navigator.pushNamed(
                context,
                '/guru/siswa/detail',
                arguments: item.id,
              ),
              onEdit: () => Navigator.pushNamed(
                context,
                '/guru/siswa/form',
                arguments: item.id,
              ),
              onStatus: () {
                apiAction(context, () => AdminApi.toggleStudent(item.id));
                setState(() {});
              },
            ),
        const SizedBox(height: 18),
        ExpansionTile(
          title: const Text(
            'Filter dan pengelolaan siswa',
            style: TextStyle(fontSize: 12),
          ),
          children: [
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 40,
                    child: TextField(
                      key: const ValueKey('student-search'),
                      controller: _searchController,
                      style: const TextStyle(fontSize: 12.5),
                      decoration: const InputDecoration(
                        hintText: 'Cari nama atau username',
                        prefixIcon: Icon(Icons.search_rounded, size: 18),
                        contentPadding: EdgeInsets.zero,
                      ),
                      onChanged: (_) => setState(() {}),
                    ),
                  ),
                ),
                const SizedBox(width: AppTokens.space8),
                SizedBox(
                  height: 40,
                  width: 136,
                  child: DropdownButtonFormField<int?>(
                    isExpanded: true,
                    initialValue: _classFilter,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppTokens.text,
                    ),
                    decoration: const InputDecoration(
                      contentPadding: EdgeInsets.symmetric(horizontal: 10),
                    ),
                    items: [
                      const DropdownMenuItem<int?>(
                        value: null,
                        child: Text('Semua kelas'),
                      ),
                      for (final item in store.accessibleClasses)
                        DropdownMenuItem<int?>(
                          value: item.id,
                          child: Text(item.name),
                        ),
                    ],
                    onChanged: (value) => setState(() => _classFilter = value),
                  ),
                ),
                const SizedBox(width: AppTokens.space8),
                _StatusChip(
                  label: _showInactive ? 'Semua' : 'Aktif',
                  selected: !_showInactive,
                  onTap: () => setState(() => _showInactive = !_showInactive),
                ),
              ],
            ),
            const SizedBox(height: AppTokens.space12),
            if (filtered.isEmpty)
              const TeacherPanel(
                padding: EdgeInsets.all(AppTokens.space32),
                child: EmptyState(
                  message: 'Belum ada siswa yang cocok dengan pencarian ini.',
                  icon: Icons.search_off_rounded,
                ),
              )
            else
              TeacherPanel(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    const _TableHeader(),
                    for (var i = 0; i < filtered.length; i++) ...[
                      if (i > 0)
                        const Divider(height: 1, color: AppTokens.outline),
                      _StudentRow(
                        key: ValueKey('student-row-${filtered[i].id}'),
                        student: filtered[i],
                        store: store,
                        onTap: () => Navigator.pushNamed(
                          context,
                          '/guru/siswa/detail',
                          arguments: filtered[i].id,
                        ),
                        onEdit: () => Navigator.pushNamed(
                          context,
                          '/guru/siswa/form',
                          arguments: filtered[i].id,
                        ),
                        onStatusToggle: () {
                          apiAction(
                            context,
                            () => AdminApi.toggleStudent(filtered[i].id),
                          );
                          setState(() {});
                        },
                      ),
                    ],
                  ],
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(AppTokens.radiusSmall),
    child: Container(
      height: 40,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppTokens.surface,
        borderRadius: BorderRadius.circular(AppTokens.radiusSmall),
        border: Border.all(color: AppTokens.outline),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12.5,
          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          color: AppTokens.text,
        ),
      ),
    ),
  );
}

class _TableHeader extends StatelessWidget {
  const _TableHeader();

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(16, 10, 12, 10),
    decoration: const BoxDecoration(
      color: Color(0xFFF7F9F8),
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(AppTokens.radiusXLarge),
      ),
    ),
    child: Row(
      children: [
        const Expanded(flex: 4, child: _HeaderLabel('Siswa')),
        const Expanded(flex: 2, child: _HeaderLabel('Kelas')),
        Expanded(
          flex: 4,
          child: Align(
            alignment: Alignment.centerRight,
            child: _HeaderLabel('Status'),
          ),
        ),
      ],
    ),
  );
}

class _HeaderLabel extends StatelessWidget {
  const _HeaderLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) => Text(
    label.toUpperCase(),
    style: const TextStyle(
      fontSize: 9.5,
      letterSpacing: 0.7,
      fontWeight: FontWeight.w800,
      color: AppTokens.mutedText,
    ),
  );
}

class _StudentRow extends StatelessWidget {
  const _StudentRow({
    super.key,
    required this.student,
    required this.store,
    required this.onTap,
    required this.onEdit,
    required this.onStatusToggle,
  });

  final DemoStudent student;
  final TeacherDemoStore store;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onStatusToggle;

  @override
  Widget build(BuildContext context) {
    final needsSupport = StudentDemoStore.instance.needsSupportForStudent(
      student.id,
    );
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
        child: Row(
          children: [
            Expanded(
              flex: 4,
              child: Row(
                children: [
                  TeacherAvatar(
                    name: student.name,
                    radius: 16,
                    backgroundColor: const Color(0xFFDCEBE4),
                  ),
                  const SizedBox(width: AppTokens.space10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          student.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: AppTokens.text,
                          ),
                        ),
                        Text(
                          student.username,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 10.5,
                            color: AppTokens.mutedText,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              flex: 2,
              child: Text(
                store.className(student.classId),
                style: const TextStyle(fontSize: 11.5, color: AppTokens.text),
              ),
            ),
            Expanded(
              flex: 4,
              child: Wrap(
                alignment: WrapAlignment.end,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 2,
                children: [
                  if (!student.active)
                    const _StatusPill(label: 'Nonaktif', muted: true)
                  else if (needsSupport)
                    const Text(
                      'Perlu dampingan',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: AppTokens.coralDark,
                      ),
                    )
                  else
                    const _StatusPill(label: 'Aktif'),
                  PopupMenuButton<String>(
                    tooltip: 'Aksi siswa',
                    padding: EdgeInsets.zero,
                    iconSize: 16,
                    onSelected: (value) =>
                        value == 'edit' ? onEdit() : onStatusToggle(),
                    itemBuilder: (_) => [
                      const PopupMenuItem(
                        value: 'edit',
                        child: Row(
                          children: [
                            Icon(Icons.edit_outlined, size: 18),
                            SizedBox(width: 8),
                            Text('Ubah data'),
                          ],
                        ),
                      ),
                      PopupMenuItem(
                        value: 'status',
                        child: Row(
                          children: [
                            Icon(
                              student.active
                                  ? Icons.person_off_outlined
                                  : Icons.person_add_rounded,
                              size: 18,
                            ),
                            const SizedBox(width: 8),
                            Text(student.active ? 'Nonaktifkan' : 'Aktifkan'),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.label, this.muted = false});

  final String label;
  final bool muted;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: muted ? const Color(0xFFF0F2F1) : AppTokens.mint,
      borderRadius: BorderRadius.circular(AppTokens.radiusRound),
    ),
    child: Text(
      label,
      style: TextStyle(
        fontSize: 9.5,
        fontWeight: FontWeight.w800,
        color: muted ? AppTokens.mutedText : AppTokens.primary,
      ),
    ),
  );
}

class StudentFormPage extends StatefulWidget {
  const StudentFormPage({this.studentId, super.key});

  final int? studentId;

  @override
  State<StudentFormPage> createState() => _StudentFormPageState();
}

class _StudentFormPageState extends State<StudentFormPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _username;
  late final TextEditingController _password;
  late final TextEditingController _guardian;
  late int _classId;
  late bool _parentConsent;
  late bool _aiConsent;

  DemoStudent? get _student => widget.studentId == null
      ? null
      : (TeacherDemoStore.instance.canTeacherAccessStudent(
              AppSession.teacherId ?? -1,
              widget.studentId!,
            )
            ? TeacherDemoStore.instance.studentById(widget.studentId!)
            : null);

  @override
  void initState() {
    super.initState();
    final student = _student;
    _name = TextEditingController(text: student?.name ?? '');
    _username = TextEditingController(text: student?.username ?? '');
    _password = TextEditingController();
    _guardian = TextEditingController(text: student?.guardianName ?? '');
    _classId =
        student?.classId ??
        TeacherDemoStore.instance.accessibleClasses.firstOrNull?.id ??
        -1;
    _parentConsent = student?.parentConsent ?? false;
    _aiConsent = student?.aiConsent ?? false;
  }

  @override
  void dispose() {
    _name.dispose();
    _username.dispose();
    _password.dispose();
    _guardian.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = _student != null;
    final store = TeacherDemoStore.instance;
    return Form(
      key: _formKey,
      child: ListView(
        padding: ReferenceDesign.pagePadding,
        children: [
          TeacherPageHeading(
            section: 'Data siswa',
            title: isEditing ? 'Ubah profil siswa' : 'Tambahkan siswa',
            subtitle:
                'Buat identitas belajar yang aman dan mudah dikenal.',
            titleSize: 26,
            onBack: () => Navigator.maybePop(context),
          ),
          const TeacherInfoCard(
            eyebrow: 'Akun siswa',
            title: 'Guru membuat dan mengelola akun.',
            body:
                'Siswa tidak mendaftar sendiri. Persetujuan wali dapat dicatat setelah akun dibuat.',
          ),
          const SizedBox(height: 14),
          TeacherFormSheet(
            footer: TeacherFormFooter(
              onCancel: () => Navigator.maybePop(context),
              onSave: _save,
              saveLabel: isEditing ? 'Simpan perubahan' : 'Buat akun siswa',
              saveKey: const ValueKey('save-student'),
            ),
            children: [
              const ReferenceFieldLabel('Nama lengkap', compact: true),
              TextFormField(
                key: const ValueKey('form-student-name'),
                controller: _name,
                decoration: const InputDecoration(
                  hintText: 'Masukkan nama',
                ),
                validator: (value) => value == null || value.trim().length < 2
                    ? 'Nama minimal 2 karakter.'
                    : null,
              ),
              const ReferenceFieldLabel('Kelas', compact: true),
              Semantics(
                label: 'Kelas',
                child: DropdownButtonFormField<int>(
                  isExpanded: true,
                  initialValue: _classId,
                  items: [
                    for (final item in store.accessibleClasses)
                      DropdownMenuItem(
                        value: item.id,
                        child: Text('${item.name} • kelas ${item.grade}'),
                      ),
                  ],
                  onChanged: (value) =>
                      setState(() => _classId = value ?? _classId),
                ),
              ),
              const ReferenceFieldLabel('Nama pengguna', compact: true),
              TextFormField(
                key: const ValueKey('form-student-username'),
                controller: _username,
                decoration: const InputDecoration(
                  hintText: 'Masukkan username',
                ),
                validator: (value) =>
                    value == null ||
                        !RegExp(r'^[a-zA-Z0-9._]+$').hasMatch(value.trim())
                    ? 'Gunakan huruf, angka, titik, atau garis bawah.'
                    : null,
              ),
              if (!isEditing) ...[
                const ReferenceFieldLabel('Kata sandi awal', compact: true),
                TextFormField(
                  key: const ValueKey('form-student-password'),
                  controller: _password,
                  obscureText: true,
                  decoration: const InputDecoration(
                    hintText: 'Minimal 8 karakter',
                  ),
                  validator: _validatePassword,
                ),
              ],
              const ReferenceFieldLabel('Nama wali', compact: true),
              TextFormField(
                controller: _guardian,
                onChanged: (_) => setState(() {
                  _parentConsent = false;
                  _aiConsent = false;
                }),
                decoration: const InputDecoration(
                  hintText: 'Masukkan nama wali',
                ),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Nama wali perlu diisi.'
                    : null,
              ),
              const Divider(height: 1, color: ReferenceDesign.teacherHairline),
              Material(
                color: Colors.transparent,
                child: Column(
                  children: [
                    SwitchListTile.adaptive(
                      key: const ValueKey('parent-consent'),
                      contentPadding: EdgeInsets.zero,
                      title: const Text(
                        'Persetujuan wali untuk rekaman',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      subtitle: const Text(
                        'Rekaman tidak dapat dibuat tanpa persetujuan ini.',
                        style: TextStyle(fontSize: 12),
                      ),
                      value: _parentConsent,
                      activeThumbColor: ReferenceDesign.teacher,
                      onChanged: (value) => setState(() {
                        _parentConsent = value;
                        if (!value) _aiConsent = false;
                      }),
                    ),
                    SwitchListTile.adaptive(
                      key: const ValueKey('ai-consent'),
                      contentPadding: EdgeInsets.zero,
                      title: const Text(
                        'Persetujuan analisis AI',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      subtitle: const Text(
                        'Hanya indikasi untuk rekaman kata atau kalimat.',
                        style: TextStyle(fontSize: 12),
                      ),
                      value: _aiConsent,
                      activeThumbColor: ReferenceDesign.teacher,
                      onChanged: _parentConsent
                          ? (value) => setState(() => _aiConsent = value)
                          : null,
                    ),
                  ],
                ),
              ),
              if (isEditing)
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: _resetPassword,
                    icon: const Icon(Icons.lock_reset_rounded, size: 18),
                    label: const Text('Reset kata sandi'),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _resetPassword() async {
    final controller = TextEditingController();
    final resetForm = GlobalKey<FormState>();
    final value = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reset kata sandi'),
        content: Form(
          key: resetForm,
          child: TextFormField(
            controller: controller,
            obscureText: true,
            decoration: const InputDecoration(
              labelText: 'Kata sandi baru (minimal 8 karakter)',
            ),
            validator: (value) => value == null || value.length < 8
                ? 'Kata sandi minimal 8 karakter.'
                : null,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () {
              if (resetForm.currentState!.validate()) {
                Navigator.pop(ctx, controller.text);
              }
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (value == null || !mounted) return;
    final saved = await apiAction(
      context,
      () => AdminApi.resetPassword(widget.studentId!, value),
    );
    if (saved && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Kata sandi direset. Sesi siswa sebelumnya dihentikan.',
          ),
        ),
      );
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final store = TeacherDemoStore.instance;
    final duplicate = store.students.any(
      (item) =>
          item.username.toLowerCase() == _username.text.trim().toLowerCase() &&
          item.id != widget.studentId,
    );
    if (duplicate) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Username sudah digunakan.')),
      );
      return;
    }
    final saved = await apiAction(
      context,
      () => AdminApi.saveStudent(
        id: widget.studentId,
        name: _name.text.trim(),
        username: _username.text.trim(),
        password: widget.studentId == null ? _password.text : null,
        classId: _classId,
        guardianName: _guardian.text.trim(),
        parentConsent: _parentConsent,
        aiConsent: _aiConsent,
      ),
    );
    if (!saved || !mounted) return;
    Navigator.pop(context);
  }
}

String? _validatePassword(String? value) => value == null || value.length < 8
    ? 'Kata sandi awal minimal 8 karakter.'
    : null;

class StudentDetailPage extends StatelessWidget {
  const StudentDetailPage({this.studentId, super.key});

  final int? studentId;

  @override
  Widget build(BuildContext context) {
    final store = TeacherDemoStore.instance;
    final learningStore = StudentDemoStore.instance;
    final teacherId = AppSession.teacherId;
    final student =
        studentId == null ||
            teacherId == null ||
            !store.canTeacherAccessStudent(teacherId, studentId!)
        ? null
        : store.studentById(studentId!);
    if (student == null) {
      return Scaffold(
        body: Center(child: EmptyState(message: 'Data siswa tidak ditemukan.')),
      );
    }
    final authorizedTeacherId = teacherId!;
    return AnimatedBuilder(
      animation: learningStore,
      builder: (context, _) {
        final latestMastery = learningStore.latestMasteryForTeacher(
          authorizedTeacherId,
          student.id,
        );
        final recommendation = learningStore.activeRecommendationForTeacher(
          authorizedTeacherId,
          student.id,
        );
        final materialGaps = learningStore.materialGapsForStudentTeacher(
          authorizedTeacherId,
          student.id,
        );
        return ListView(
          padding: ReferenceDesign.pagePadding,
          children: [
            TeacherPageHeading(
              section: 'Profil belajar siswa',
              title: student.name,
              subtitle:
                  'Kelas ${store.className(student.classId)} · @${student.username}',
              titleSize: 26,
            ),
            Row(
              children: [
                OutlinedButton(
                  key: const ValueKey('edit-student'),
                  onPressed: () => Navigator.pushNamed(
                    context,
                    '/guru/siswa/form',
                    arguments: student.id,
                  ),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 44),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    foregroundColor: ReferenceDesign.teacherDeep,
                    side: const BorderSide(
                      color: ReferenceDesign.teacherHairline,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: const Text('Ubah profil'),
                ),
                const SizedBox(width: 10),
                Container(
                  decoration: BoxDecoration(
                    border: Border.all(color: ReferenceDesign.teacherHairline),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: PopupMenuButton<String>(
                    key: const ValueKey('student-more'),
                    tooltip: 'Tindakan lain',
                    icon: const Icon(Icons.more_horiz_rounded, size: 20),
                    onSelected: (value) {
                      if (value == 'progress') {
                        Navigator.pushNamed(context, '/guru/perkembangan');
                      } else if (value == 'recordings') {
                        Navigator.pushNamed(context, '/guru/rekaman');
                      }
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(
                        value: 'progress',
                        child: Text('Lihat perkembangan'),
                      ),
                      PopupMenuItem(
                        value: 'recordings',
                        child: Text('Evaluasi rekaman'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _StudentBanner(
              student: student,
              latestMastery: latestMastery,
            ),
            const SizedBox(height: 18),
            _MasteryCard(
              latestMastery: latestMastery,
              store: store,
              studentName: student.name,
            ),
            const SizedBox(height: 18),
            _RecommendationCard(
              student: student,
              recommendation: recommendation,
              materialGaps: materialGaps,
              latestMastery: latestMastery,
              store: store,
              learningStore: learningStore,
              onChangeRecommendation: () =>
                  _chooseRecommendation(context, student.id),
            ),
            const SizedBox(height: 18),
            _DiagnosticResultsCard(
              teacherId: teacherId,
              student: student,
              store: store,
              learningStore: learningStore,
            ),
            const SizedBox(height: 18),
            _RecordingsCard(student: student, store: store),
            const SizedBox(height: 18),
            _StudentInfoCard(student: student),
          ],
        );
      },
    );
  }

  Future<void> _chooseRecommendation(
    BuildContext context,
    int studentId,
  ) async {
    final store = TeacherDemoStore.instance;
    final pageContext = context;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => Container(
        decoration: BoxDecoration(
          color: AppTokens.surface,
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(AppTokens.radiusXLarge),
          ),
        ),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(AppTokens.space16),
                child: Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Pilih Materi Rekomendasi',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(sheetContext),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  padding: const EdgeInsets.all(AppTokens.space16),
                  children: [
                    for (final item in store.materials.where(
                      (item) =>
                          item.status == 'aktif' &&
                          (LearningSession.enabled
                              ? store.questions.any(
                                  (q) =>
                                      q.materialId == item.id &&
                                      q.status == 'disetujui' &&
                                      q.usage != 'diagnostik' &&
                                      q.aspect == item.aspect &&
                                      q.level == item.level,
                                )
                              : store
                                    .practiceQuestionsForMaterial(item.id)
                                    .isNotEmpty),
                    ))
                      _RecommendationMaterialTile(
                        item: item,
                        onTap: () async {
                          Navigator.pop(sheetContext);
                          final controller = TextEditingController();
                          try {
                            final reason = await showDialog<String>(
                              context: pageContext,
                              builder: (dialogContext) => AlertDialog(
                                title: const Text('Alasan perubahan'),
                                content: TextField(
                                  controller: controller,
                                  autofocus: true,
                                  maxLines: 2,
                                  decoration: const InputDecoration(
                                    labelText: 'Alasan rekomendasi',
                                  ),
                                ),
                                actions: [
                                  TextButton(
                                    onPressed: () =>
                                        Navigator.pop(dialogContext),
                                    child: const Text('Batal'),
                                  ),
                                  FilledButton(
                                    onPressed: () => Navigator.pop(
                                      dialogContext,
                                      controller.text.trim(),
                                    ),
                                    child: const Text('Simpan'),
                                  ),
                                ],
                              ),
                            );
                            if (reason == null || !pageContext.mounted) return;
                            final saved = await apiAction(
                              pageContext,
                              () => AdminApi.recommend(
                                studentId,
                                item.id,
                                reason,
                              ),
                            );
                            if (!pageContext.mounted) return;
                            ScaffoldMessenger.of(pageContext).showSnackBar(
                              SnackBar(
                                content: Text(
                                  saved
                                      ? 'Rekomendasi diperbarui: ${item.title}'
                                      : 'Isi alasan dan pastikan materi dapat digunakan.',
                                ),
                              ),
                            );
                          } finally {
                            controller.dispose();
                          }
                        },
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ).whenComplete(() {});
  }
}

class _RecommendationMaterialTile extends StatelessWidget {
  const _RecommendationMaterialTile({required this.item, required this.onTap});

  final DemoMaterial item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Card(
    margin: const EdgeInsets.only(bottom: AppTokens.space8),
    child: ListTile(
      onTap: onTap,
      leading: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: _aspectColor(item.aspect).withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(AppTokens.radiusMedium),
        ),
        child: Icon(
          _aspectIcon(item.aspect),
          color: _aspectColor(item.aspect),
          size: 22,
        ),
      ),
      title: Text(
        item.title,
        style: Theme.of(context).textTheme.titleSmall
            ?.copyWith(fontWeight: FontWeight.w700),
      ),
      subtitle: Text(
        '${aspectLabel(item.aspect)} • tingkat ${item.level}',
        style: Theme.of(context).textTheme.bodySmall
            ?.copyWith(color: AppTokens.mutedText),
      ),
      trailing: const Icon(Icons.chevron_right_rounded),
    ),
  );
}

Color _aspectColor(String aspect) => switch (aspect) {
  'huruf' => const Color(0xFFFFB74D),
  'suku_kata' => const Color(0xFF81C784),
  'kata' => const Color(0xFF64B5F6),
  'kalimat' => const Color(0xFFE57373),
  _ => AppTokens.primary,
};

IconData _aspectIcon(String aspect) => switch (aspect) {
  'huruf' => Icons.text_fields_rounded,
  'suku_kata' => Icons.format_list_bulleted_rounded,
  'kata' => Icons.auto_stories_rounded,
  'kalimat' => Icons.menu_book_rounded,
  _ => Icons.auto_stories_rounded,
};

class _StudentBanner extends StatelessWidget {
  const _StudentBanner({required this.student, required this.latestMastery});

  final DemoStudent student;
  final Map<String, MasteryRecord?> latestMastery;

  @override
  Widget build(BuildContext context) {
    final records = latestMastery.values.whereType<MasteryRecord>().toList();
    final mastered = records.where((record) => record.score >= 60).toList()
      ..sort((a, b) => b.score.compareTo(a.score));
    final stage = mastered.isEmpty ? null : mastered.first;
    final average = records.isEmpty
        ? null
        : (records.fold<int>(0, (sum, item) => sum + item.score) /
                  records.length)
              .round();
    final lastSeen = records.isEmpty
        ? null
        : (records.map((item) => item.recordedAt).reduce(
            (a, b) => a.isAfter(b) ? a : b,
          ));
    final initials = student.name
        .trim()
        .split(RegExp(r'\s+'))
        .take(2)
        .map((word) => word[0].toUpperCase())
        .join();
    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFFEAF1ED),
        border: Border(
          left: BorderSide(color: ReferenceDesign.teacher, width: 4),
        ),
      ),
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: 66,
                    height: 76,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(
                      color: Color(0xFFF7DCC0),
                      borderRadius: BorderRadius.only(
                        topLeft: Radius.circular(33),
                        topRight: Radius.circular(33),
                        bottomLeft: Radius.circular(12),
                        bottomRight: Radius.circular(12),
                      ),
                    ),
                    child: Text(
                      initials,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF3B2A1A),
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: 8,
                    left: 26,
                    child: Container(
                      width: 9,
                      height: 9,
                      decoration: const BoxDecoration(
                        color: ReferenceDesign.orange,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'TAHAP MEMBACA SAAT INI',
                      style: TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.9,
                        color: ReferenceDesign.teacherBody,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      stage == null
                          ? 'Belum ada pengamatan'
                          : '${aspectLabel(stage.aspect)} · Tingkat ${stage.level}',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF173F38),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      lastSeen == null
                          ? 'Belum ada catatan belajar'
                          : 'Terakhir belajar ${_shortDate(lastSeen)}',
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: ReferenceDesign.teacherBody,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(height: 1, color: const Color(0xFFCDDCD4)),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              const Text(
                'Penguasaan',
                style: TextStyle(
                  fontSize: 12.5,
                  color: ReferenceDesign.teacherBody,
                ),
              ),
              const SizedBox(width: 10),
              Text(
                average == null ? '—' : '$average%',
                style: const TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w600,
                  height: 1,
                  color: Color(0xFF173F38),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

String _shortDate(DateTime value) {
  final now = DateTime.now();
  final sameDay =
      value.year == now.year &&
      value.month == now.month &&
      value.day == now.day;
  final time =
      '${value.hour.toString().padLeft(2, '0')}.${value.minute.toString().padLeft(2, '0')}';
  if (sameDay) return 'hari ini, $time';
  return '${value.day.toString().padLeft(2, '0')}/${value.month.toString().padLeft(2, '0')}/${value.year}';
}

class _StudentInfoCard extends StatelessWidget {
  const _StudentInfoCard({required this.student});

  final DemoStudent student;

  @override
  Widget build(BuildContext context) => Container(
    decoration: const BoxDecoration(
      border: Border(top: BorderSide(color: ReferenceDesign.orange, width: 2)),
    ),
    padding: const EdgeInsets.only(top: 16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Informasi siswa',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w600,
            color: Color(0xFF173F38),
          ),
        ),
        const SizedBox(height: 4),
        _InfoRow(
          label: 'Nama wali',
          value: student.guardianName.isEmpty ? '—' : student.guardianName,
        ),
        _InfoRow(
          label: 'Persetujuan rekaman',
          value: student.parentConsent ? 'Tersedia' : 'Belum diberikan',
        ),
        _InfoRow(
          label: 'Persetujuan AI',
          value: student.aiConsent ? 'Tersedia' : 'Belum diberikan',
        ),
        _InfoRow(
          label: 'Status akun',
          value: student.active ? 'Aktif' : 'Nonaktif',
        ),
      ],
    ),
  );
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(vertical: 12),
    decoration: const BoxDecoration(
      border: Border(
        bottom: BorderSide(color: ReferenceDesign.teacherHairline),
      ),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 11.5,
            color: ReferenceDesign.teacherBody,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          value,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: Color(0xFF173F38),
          ),
        ),
      ],
    ),
  );
}

class _MasteryCard extends StatelessWidget {
  const _MasteryCard({
    required this.latestMastery,
    required this.store,
    this.studentName = '',
  });

  final Map<String, MasteryRecord?> latestMastery;
  final TeacherDemoStore store;
  final String studentName;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        studentName.isEmpty
            ? 'Langkah belajar'
            : 'Langkah belajar ${studentName.split(' ').first}',
        style: const TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: Color(0xFF173F38),
        ),
      ),
      const SizedBox(height: 10),
      if (latestMastery.isEmpty)
        EmptyState(
          message: 'Belum ada catatan penguasaan dari diagnostik lengkap.',
          icon: Icons.assignment_outlined,
        )
      else
        for (final aspect in const ['huruf', 'suku_kata', 'kata', 'kalimat'])
          if (latestMastery[aspect] case final record?)
            _MasteryRow(record: record),
    ],
  );
}

class _MasteryRow extends StatelessWidget {
  const _MasteryRow({required this.record});

  final MasteryRecord record;

  @override
  Widget build(BuildContext context) {
    final isMastered = record.score >= 60;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(
        children: [
          SizedBox(
            width: 74,
            child: Text(
              aspectLabel(record.aspect),
              style: TextStyle(
                fontSize: 15,
                fontWeight: isMastered ? FontWeight.w600 : FontWeight.w400,
                color: isMastered
                    ? const Color(0xFF173F38)
                    : ReferenceDesign.teacherBody,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: record.score / 100,
                minHeight: 6,
                backgroundColor: const Color(0xFFDFE8E3),
                color: ReferenceDesign.teacher,
              ),
            ),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 42,
            child: Text(
              '${record.score}%',
              textAlign: TextAlign.right,
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: Color(0xFF173F38),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DiagnosticResultsCard extends StatelessWidget {
  const _DiagnosticResultsCard({
    required this.teacherId,
    required this.student,
    required this.store,
    required this.learningStore,
  });

  final int teacherId;
  final DemoStudent student;
  final TeacherDemoStore store;
  final StudentDemoStore learningStore;

  @override
  Widget build(BuildContext context) {
    final diagnostic = learningStore.latestDiagnosticForTeacher(
      teacherId,
      student.id,
    );
    return TeacherPanel(
      title: 'Hasil diagnostik',
      padding: const EdgeInsets.all(AppTokens.space20),
      child: diagnostic == null
          ? EmptyState(
              message: 'Belum ada hasil diagnostik untuk siswa ini.',
              icon: Icons.assignment_outlined,
            )
          : Column(
              children: [
                for (final entry in diagnostic.aspectScores.entries)
                  _DiagnosticScoreRow(aspect: entry.key, score: entry.value),
              ],
            ),
    );
  }
}

class _DiagnosticScoreRow extends StatelessWidget {
  const _DiagnosticScoreRow({required this.aspect, required this.score});

  final String aspect;
  final int score;

  Color get _progressColor {
    if (score < 60) return AppTokens.warning;
    if (score < 80) return AppTokens.accent;
    return AppTokens.success;
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: AppTokens.space8),
    child: Row(
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: _aspectColor(aspect).withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(AppTokens.radiusMedium),
          ),
          child: Icon(
            _aspectIcon(aspect),
            color: _aspectColor(aspect),
            size: 22,
          ),
        ),
        const SizedBox(width: AppTokens.space12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                aspectLabel(aspect),
                style: Theme.of(context).textTheme.titleSmall
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: AppTokens.space4),
              ClipRRect(
                borderRadius: BorderRadius.circular(AppTokens.radiusRound),
                child: LinearProgressIndicator(
                  value: score / 100,
                  minHeight: 8,
                  backgroundColor: AppTokens.outline,
                  color: _progressColor,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: AppTokens.space12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              '$score%',
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w800,
                color: _progressColor,
              ),
            ),
            Text(
              _masteryLabel(score),
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: _progressColor,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ],
    ),
  );

  String _masteryLabel(int score) => score < 60
      ? 'Belum dikuasai'
      : score < 80
      ? 'Sedang berlatih'
      : 'Dikuasai';
}

class _RecommendationCard extends StatelessWidget {
  const _RecommendationCard({
    required this.student,
    required this.recommendation,
    required this.materialGaps,
    required this.latestMastery,
    required this.store,
    required this.learningStore,
    required this.onChangeRecommendation,
  });

  final DemoStudent student;
  final LearningRecommendation? recommendation;
  final List<MaterialGapRecord> materialGaps;
  final Map<String, MasteryRecord> latestMastery;
  final TeacherDemoStore store;
  final StudentDemoStore learningStore;
  final VoidCallback onChangeRecommendation;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Container(
        decoration: const BoxDecoration(
          color: ReferenceDesign.teacherDeep,
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(8),
            topRight: Radius.circular(26),
            bottomLeft: Radius.circular(8),
            bottomRight: Radius.circular(8),
          ),
        ),
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'REKOMENDASI AKTIF',
              style: TextStyle(
                fontSize: 9.5,
                fontWeight: FontWeight.w800,
                letterSpacing: 1,
                color: ReferenceDesign.orange,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              recommendation == null
                  ? 'Belum ada rekomendasi'
                  : store.materialById(recommendation!.materialId)?.title ??
                        'Materi tidak tersedia',
              style: const TextStyle(
                fontSize: 19,
                height: 1.3,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              recommendation == null
                  ? 'Lengkapi diagnostik agar sistem dapat menyarankan materi.'
                  : 'Diberikan oleh ${recommendation!.source == 'guru' ? 'guru' : 'sistem'} berdasarkan hasil diagnostik terakhir.',
              style: const TextStyle(
                fontSize: 12.5,
                height: 1.5,
                color: Color(0xFFD7ECE5),
              ),
            ),
            const SizedBox(height: 14),
            InkWell(
              key: const ValueKey('change-recommendation'),
              onTap: onChangeRecommendation,
              child: const Padding(
                padding: EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Text(
                      'Ubah rekomendasi',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                    SizedBox(width: 8),
                    Icon(
                      Icons.arrow_forward_rounded,
                      size: 17,
                      color: Colors.white,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      if (materialGaps.isNotEmpty) ...[
        const SizedBox(height: 14),
        for (final gap in materialGaps)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.library_add_rounded,
                  size: 17,
                  color: AppTokens.warning,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Materi perlu disiapkan: ${aspectLabel(gap.aspect)} tingkat ${gap.level}. ${gap.reason}',
                    style: const TextStyle(
                      fontSize: 12,
                      height: 1.45,
                      fontWeight: FontWeight.w600,
                      color: AppTokens.warning,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
      const SizedBox(height: 10),
      SwitchListTile.adaptive(
        contentPadding: EdgeInsets.zero,
        title: const Text(
          'Perlu pendampingan',
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
        ),
        subtitle: const Text(
          'Tandai jika siswa ini memerlukan perhatian khusus',
          style: TextStyle(fontSize: 12),
        ),
        value: learningStore.needsSupportForStudent(student.id),
        activeThumbColor: ReferenceDesign.teacher,
        onChanged: (value) =>
            apiAction(context, () => AdminApi.support(student.id, value)),
      ),
    ],
  );
}

class _RecordingsCard extends StatelessWidget {
  const _RecordingsCard({required this.student, required this.store});

  final DemoStudent student;
  final TeacherDemoStore store;

  @override
  Widget build(BuildContext context) => TeacherPanel(
    title: 'Rekaman dan evaluasi',
    padding: const EdgeInsets.all(AppTokens.space20),
    child: Column(
      children: [
        for (final recording in store.recordings.where(
          (item) => item.studentId == student.id,
        ))
          _RecordingTile(recording: recording),
        if (!store.recordings.any((item) => item.studentId == student.id))
          EmptyState(
            message: 'Belum ada aktivitas rekaman.',
            icon: Icons.mic_none_rounded,
          ),
      ],
    ),
  );
}

class _RecordingTile extends StatelessWidget {
  const _RecordingTile({required this.recording});

  final DemoRecording recording;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: AppTokens.space8),
    child: Row(
      children: [
        CircleAvatar(
          backgroundColor: AppTokens.secondary.withValues(alpha: 0.12),
          child: Icon(
            Icons.graphic_eq_rounded,
            color: AppTokens.secondary,
            size: 20,
          ),
        ),
        const SizedBox(width: AppTokens.space12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${aspectLabel(recording.aspect)} • ${recording.targetText}',
                style: Theme.of(context).textTheme.titleSmall
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              Text(
                recording.status == 'dievaluasi'
                    ? 'Ketepatan ${recording.accuracyScore}% • Kelancaran ${recording.fluencyScore}%'
                    : 'Menunggu evaluasi',
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: AppTokens.mutedText),
              ),
            ],
          ),
        ),
        StatusBadge(
          label: recording.status == 'dievaluasi' ? 'Selesai' : 'Menunggu',
          variant: recording.status == 'dievaluasi'
              ? StatusVariant.success
              : StatusVariant.pending,
        ),
      ],
    ),
  );
}
