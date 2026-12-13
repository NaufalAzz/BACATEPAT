import '../../../core/theme/theme_palette.dart';
import '../../../core/api/learning_session.dart';
import '../../../core/api/admin_api.dart';
import '../../../core/components/api_action.dart';

import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';

import '../../../core/audio/recording_service.dart' show RecordingService;

import '../../../core/theme/app_tokens.dart';
import '../../../app/app_session.dart';
import '../../student/student_demo_store.dart';
import '../../student/adaptive_learning_card.dart';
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
    for (final record
        in StudentDemoStore.instance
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
            key: const ValueKey('add-student'),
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
                              ? ThemePalette.of(context)
                                    .resolve(ReferenceDesign.teacher)
                              : ThemePalette.of(context)
                                    .resolve(ReferenceDesign.teacherHairline),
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
                            ? ThemePalette.of(context)
                                  .resolve(ReferenceDesign.teacher)
                            : ThemePalette.of(context)
                                  .resolve(ReferenceDesign.teacherBody),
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
                    style: TextStyle(
                      fontSize: 12.5,
                      color: ThemePalette.of(context).text,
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
                        Divider(
                          height: 1,
                          color: ThemePalette.of(context)
                              .resolve(ReferenceDesign.teacherHairline),
                        ),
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
        color: ThemePalette.of(context).fill(ThemePalette.of(context).surface),
        borderRadius: BorderRadius.circular(AppTokens.radiusSmall),
        border: Border.all(
          color: ThemePalette.of(context)
              .stroke(ReferenceDesign.teacherHairline),
        ),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12.5,
          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          color: ThemePalette.of(context).text,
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
    decoration: BoxDecoration(
      color: ThemePalette.of(context).fill(ReferenceDesign.teacherCanvas),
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
    style: TextStyle(
      fontSize: 9.5,
      letterSpacing: 0.7,
      fontWeight: FontWeight.w800,
      color: ThemePalette.of(context).resolve(ReferenceDesign.teacherBody),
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
                    backgroundColor: ThemePalette.of(context)
                        .fill(ReferenceDesign.teacherTile),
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
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: ThemePalette.of(context).text,
                          ),
                        ),
                        Text(
                          student.username,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 10.5,
                            color: ThemePalette.of(context)
                                .resolve(ReferenceDesign.teacherBody),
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
                style: TextStyle(
                  fontSize: 11.5,
                  color: ThemePalette.of(context).text,
                ),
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
                    Text(
                      'Perlu dampingan',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: ThemePalette.of(context).coralDark,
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
      color: muted
          ? ThemePalette.of(context).fillTone(0xFFF0F2F1)
          : ThemePalette.of(context).fill(ReferenceDesign.teacherTint),
      borderRadius: BorderRadius.circular(AppTokens.radiusRound),
    ),
    child: Text(
      label,
      style: TextStyle(
        fontSize: 9.5,
        fontWeight: FontWeight.w800,
        color: muted
            ? ThemePalette.of(context).resolve(ReferenceDesign.teacherBody)
            : ThemePalette.of(context).resolve(ReferenceDesign.teacher),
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
            subtitle: 'Buat identitas belajar yang aman dan mudah dikenal.',
            titleSize: 26,
            onBack: () => Navigator.maybePop(context),
          ),
          const TeacherInfoCard(
            eyebrow: 'Akun siswa',
            title: 'Guru membuat dan mengelola akun.',
            body: 'Siswa tidak mendaftar sendiri. Persetujuan wali dapat dicatat setelah akun dibuat.',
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
                decoration: const InputDecoration(hintText: 'Masukkan nama'),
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
              Divider(
                height: 1,
                color: ThemePalette.of(context)
                    .resolve(ReferenceDesign.teacherHairline),
              ),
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
                      activeThumbColor: ThemePalette.of(context)
                          .resolve(ReferenceDesign.teacher),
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
                      activeThumbColor: ThemePalette.of(context)
                          .resolve(ReferenceDesign.teacher),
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
                    foregroundColor: ThemePalette.of(context)
                        .resolve(ReferenceDesign.teacherDeep),
                    side: BorderSide(
                      color: ThemePalette.of(context)
                          .stroke(ReferenceDesign.teacherHairline),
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
                    border: Border.all(
                      color: ThemePalette.of(context)
                          .stroke(ReferenceDesign.teacherHairline),
                    ),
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
            _StudentBanner(student: student, latestMastery: latestMastery),
            const SizedBox(height: 16),
            _StudentActionSection(student: student),
            AdaptiveLearningCard(key: ValueKey('adaptive-${student.id}-${recommendation?.id ?? 0}'), studentId: student.id),
            const SizedBox(height: 18),
            _StudentDetailTabs(
              student: student,
              teacherId: teacherId,
              store: store,
              learningStore: learningStore,
              latestMastery: latestMastery,
              recommendation: recommendation,
              materialGaps: materialGaps,
              onChangeRecommendation: () =>
                  _chooseRecommendation(context, student.id),
            ),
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
          color: ThemePalette.of(context)
              .fill(ThemePalette.of(context).surface),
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
          color: _aspectColor(context, item.aspect).withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(AppTokens.radiusMedium),
        ),
        child: Icon(
          _aspectIcon(item.aspect),
          color: _aspectColor(context, item.aspect),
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
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
          color: ThemePalette.of(context).resolve(ReferenceDesign.teacherBody),
        ),
      ),
      trailing: const Icon(Icons.chevron_right_rounded),
    ),
  );
}

Color _aspectColor(BuildContext context, String aspect) => switch (aspect) {
  'huruf' => ThemePalette.of(context).tone(0xFFFFB74D),
  'suku_kata' => ThemePalette.of(context).tone(0xFF81C784),
  'kata' => ThemePalette.of(context).tone(0xFF64B5F6),
  'kalimat' => ThemePalette.of(context).tone(0xFFE57373),
  _ => ThemePalette.of(context).resolve(ReferenceDesign.teacher),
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
        : (records
              .map((item) => item.recordedAt)
              .reduce((a, b) => a.isAfter(b) ? a : b));
    final initials = student.name
        .trim()
        .split(RegExp(r'\s+'))
        .take(2)
        .map((word) => word[0].toUpperCase())
        .join();
    return Container(
      decoration: BoxDecoration(
        color: ThemePalette.of(context).fill(ReferenceDesign.teacherTint),
        border: Border(
          left: BorderSide(
            color: ThemePalette.of(context).stroke(ReferenceDesign.teacher),
            width: 4,
          ),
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
                    decoration: BoxDecoration(
                      color: ThemePalette.of(context).fillTone(0xFFF7DCC0),
                      borderRadius: BorderRadius.only(
                        topLeft: Radius.circular(33),
                        topRight: Radius.circular(33),
                        bottomLeft: Radius.circular(12),
                        bottomRight: Radius.circular(12),
                      ),
                    ),
                    child: Text(
                      initials,
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: ThemePalette.of(context).tone(0xFF3B2A1A),
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: 8,
                    left: 26,
                    child: Container(
                      width: 9,
                      height: 9,
                      decoration: BoxDecoration(
                        color: ThemePalette.of(context)
                            .fill(ReferenceDesign.orange),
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
                    Text(
                      'TAHAP MEMBACA SAAT INI',
                      style: TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.9,
                        color: ThemePalette.of(context)
                            .resolve(ReferenceDesign.teacherBody),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      stage == null
                          ? 'Belum ada pengamatan'
                          : '${aspectLabel(stage.aspect)} · Tingkat ${stage.level}',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: ThemePalette.of(context)
                            .resolve(ReferenceDesign.teacherDeep),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      lastSeen == null
                          ? 'Belum ada catatan belajar'
                          : 'Terakhir belajar ${_shortDate(lastSeen)}',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: ThemePalette.of(context)
                            .resolve(ReferenceDesign.teacherBody),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            height: 1,
            color: ThemePalette.of(context)
                .fill(ReferenceDesign.teacherHairline),
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                'Penguasaan',
                style: TextStyle(
                  fontSize: 12.5,
                  color: ThemePalette.of(context)
                      .resolve(ReferenceDesign.teacherBody),
                ),
              ),
              const SizedBox(width: 10),
              Text(
                average == null ? '—' : '$average%',
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w600,
                  height: 1,
                  color: ThemePalette.of(context)
                      .resolve(ReferenceDesign.teacherDeep),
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

class _StudentActionSection extends StatelessWidget {
  const _StudentActionSection({required this.student});

  final DemoStudent student;

  Widget _action({
    required BuildContext context,
    required String label,
    required IconData icon,
    required VoidCallback onTap,
    bool highlighted = false,
    bool destructive = false,
  }) => Semantics(
    button: true,
    label: label,
    child: Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(8),
          topRight: Radius.circular(16),
          bottomLeft: Radius.circular(8),
          bottomRight: Radius.circular(8),
        ),
        child: Container(
          constraints: const BoxConstraints(minHeight: 48),
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
          decoration: BoxDecoration(
            color: highlighted
                ? ThemePalette.of(context).fillTone(0xFFE7EEF5)
                : Colors.transparent,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(8),
              topRight: Radius.circular(16),
              bottomLeft: Radius.circular(8),
              bottomRight: Radius.circular(8),
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: destructive
                      ? ThemePalette.of(context).fillTone(0xFFF7E4E0)
                      : ThemePalette.of(context)
                            .fill(ReferenceDesign.teacherTile),
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(9),
                    topRight: Radius.circular(13),
                    bottomLeft: Radius.circular(9),
                    bottomRight: Radius.circular(9),
                  ),
                ),
                child: Icon(
                  icon,
                  size: 16,
                  color: destructive
                      ? ThemePalette.of(context).tone(0xFFB74439)
                      : ThemePalette.of(context)
                            .resolve(ReferenceDesign.teacher),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.2,
                    fontWeight: FontWeight.w700,
                    color: destructive
                        ? ThemePalette.of(context).tone(0xFFB74439)
                        : ThemePalette.of(context)
                              .resolve(ReferenceDesign.teacherDeep),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  Future<void> _toggleStatus(BuildContext context) async {
    final deactivate = student.active;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(deactivate ? 'Nonaktifkan akun?' : 'Aktifkan akun?'),
        content: Text(
          deactivate
              ? 'Siswa tidak dapat masuk selama akunnya nonaktif.'
              : 'Siswa dapat masuk kembali setelah akun diaktifkan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: deactivate
                ? FilledButton.styleFrom(
                    foregroundColor: ThemePalette.of(context).dark
                        ? ThemePalette.of(context).background
                        : null,
                    backgroundColor: ThemePalette.of(context)
                        .actionFillTone(0xFFB74439),
                  )
                : null,
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(deactivate ? 'Nonaktifkan' : 'Aktifkan'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    final saved = await apiAction(
      context,
      () => AdminApi.toggleStudent(student.id),
    );
    if (saved && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            deactivate ? 'Akun siswa dinonaktifkan.' : 'Akun siswa diaktifkan.',
          ),
        ),
      );
    }
  }

  Future<void> _toggleSupport(BuildContext context) async {
    final needsSupport = student.needsSupport;
    final saved = await apiAction(
      context,
      () => AdminApi.support(student.id, !needsSupport),
    );
    if (saved && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            needsSupport
                ? 'Pendampingan siswa diselesaikan.'
                : 'Siswa ditandai perlu pendampingan.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final wide = constraints.maxWidth >= 900;
      final learning = [
        _action(
          context: context,
          label: 'Riwayat belajar',
          icon: Icons.north_east_rounded,
          highlighted: !wide,
          onTap: () => Navigator.pushNamed(context, '/guru/perkembangan'),
        ),
        _action(
          context: context,
          label: 'Penilaian guru',
          icon: Icons.check_circle_outline_rounded,
          onTap: () => Navigator.pushNamed(context, '/guru/rekaman'),
        ),
        _action(
          context: context,
          label: student.needsSupport
              ? 'Selesaikan pendampingan'
              : 'Tandai perlu pendampingan',
          icon: Icons.diamond_outlined,
          onTap: () => _toggleSupport(context),
        ),
      ];
      final account = [
        _action(
          context: context,
          label: 'Reset kata sandi',
          icon: Icons.lock_reset_outlined,
          onTap: () => Navigator.pushNamed(
            context,
            '/guru/siswa/form',
            arguments: student.id,
          ),
        ),
        _action(
          context: context,
          label: 'Persetujuan wali',
          icon: Icons.verified_user_outlined,
          onTap: () => Navigator.pushNamed(
            context,
            '/guru/siswa/form',
            arguments: student.id,
          ),
        ),
      ];
      final documents = [
        _action(
          context: context,
          label: 'Unduh laporan PDF',
          icon: Icons.file_download_outlined,
          highlighted: true,
          onTap: () => Navigator.pushNamed(context, '/guru/laporan'),
        ),
      ];
      final sensitive = [
        _action(
          context: context,
          label: student.active ? 'Nonaktifkan akun' : 'Aktifkan akun',
          icon: Icons.priority_high_rounded,
          destructive: student.active,
          onTap: () => _toggleStatus(context),
        ),
      ];

      Widget group(
        String title,
        List<Widget> actions, {
        bool learningGroup = false,
      }) => Padding(
        padding: EdgeInsets.fromLTRB(wide ? 11 : 12, 10, wide ? 9 : 12, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.2,
                color: ThemePalette.of(context)
                    .resolve(ReferenceDesign.teacherBody),
              ),
            ),
            const SizedBox(height: 5),
            if (!wide && learningGroup) ...[
              actions.first,
              const SizedBox(height: 2),
              Row(
                children: [
                  Expanded(child: actions[1]),
                  const SizedBox(width: 3),
                  Expanded(child: actions[2]),
                ],
              ),
            ] else if (wide)
              Row(
                children: [
                  for (var i = 0; i < actions.length; i++) ...[
                    if (i > 0) const SizedBox(width: 2),
                    Expanded(child: actions[i]),
                  ],
                ],
              )
            else
              Column(
                children: [
                  for (var i = 0; i < actions.length; i++) ...[
                    if (i > 0) const SizedBox(height: 2),
                    actions[i],
                  ],
                ],
              ),
          ],
        ),
      );

      final groupDivider = Container(
        width: 1,
        color: ThemePalette.of(context).fill(ReferenceDesign.teacherHairline),
      );
      final groups = [
        group('PEMBELAJARAN', learning, learningGroup: true),
        group('AKUN', account),
        group('DOKUMEN', documents),
        group('SENSITIF', sensitive),
      ];

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'KONTEKS SISWA',
            style: TextStyle(
              fontSize: 9,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.4,
              color: ThemePalette.of(context).resolve(ReferenceDesign.teacher),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            'Tindakan',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w500,
              color: ThemePalette.of(context)
                  .resolve(ReferenceDesign.teacherDeep),
            ),
          ),
          const SizedBox(height: 8),
          Container(
            decoration: BoxDecoration(
              color: ThemePalette.of(context)
                  .fill(ThemePalette.of(context).surface),
              border: Border.all(
                color: ThemePalette.of(context)
                    .stroke(ReferenceDesign.teacherHairline),
              ),
            ),
            child: wide
                ? IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(flex: 22, child: groups[0]),
                        groupDivider,
                        Expanded(flex: 14, child: groups[1]),
                        groupDivider,
                        Expanded(flex: 12, child: groups[2]),
                        groupDivider,
                        Expanded(flex: 10, child: groups[3]),
                      ],
                    ),
                  )
                : Column(
                    children: [
                      groups[0],
                      Divider(
                        height: 1,
                        color: ThemePalette.of(context)
                            .resolve(ReferenceDesign.teacherHairline),
                      ),
                      groups[1],
                      Divider(
                        height: 1,
                        color: ThemePalette.of(context)
                            .resolve(ReferenceDesign.teacherHairline),
                      ),
                      groups[2],
                      Divider(
                        height: 1,
                        color: ThemePalette.of(context)
                            .resolve(ReferenceDesign.teacherHairline),
                      ),
                      groups[3],
                    ],
                  ),
          ),
        ],
      );
    },
  );
}

class _StudentInfoCard extends StatelessWidget {
  const _StudentInfoCard({required this.student});

  final DemoStudent student;

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      border: Border(
        top: BorderSide(
          color: ThemePalette.of(context).stroke(ReferenceDesign.orange),
          width: 2,
        ),
      ),
    ),
    padding: const EdgeInsets.only(top: 16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Informasi siswa',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w600,
            color: ThemePalette.of(context)
                .resolve(ReferenceDesign.teacherDeep),
          ),
        ),
        const SizedBox(height: 4),
        _InfoRow(label: 'Nama pengguna', value: '@${student.username}'),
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
    decoration: BoxDecoration(
      border: Border(
        bottom: BorderSide(
          color: ThemePalette.of(context)
              .stroke(ReferenceDesign.teacherHairline),
        ),
      ),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            color: ThemePalette.of(context)
                .resolve(ReferenceDesign.teacherBody),
          ),
        ),
        const SizedBox(height: 3),
        Text(
          value,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: ThemePalette.of(context)
                .resolve(ReferenceDesign.teacherDeep),
          ),
        ),
      ],
    ),
  );
}

class _StudentDetailTabs extends StatefulWidget {
  const _StudentDetailTabs({
    required this.student,
    required this.teacherId,
    required this.store,
    required this.learningStore,
    required this.latestMastery,
    required this.recommendation,
    required this.materialGaps,
    required this.onChangeRecommendation,
  });

  final DemoStudent student;
  final int teacherId;
  final TeacherDemoStore store;
  final StudentDemoStore learningStore;
  final Map<String, MasteryRecord> latestMastery;
  final LearningRecommendation? recommendation;
  final List<MaterialGapRecord> materialGaps;
  final VoidCallback onChangeRecommendation;

  @override
  State<_StudentDetailTabs> createState() => _StudentDetailTabsState();
}

class _StudentDetailTabsState extends State<_StudentDetailTabs> {
  static const _tabNames = [
    'Ringkasan',
    'Perkembangan',
    'Riwayat Belajar',
    'Penilaian Guru',
  ];
  int _tab = 0;
  int _periodDays = 30;
  String _aspect = 'semua';
  String _activity = 'semua';

  List<PracticeAttempt> get _practice => widget.learningStore.allPracticeHistory
      .where(
        (item) =>
            item.studentId == widget.student.id &&
            widget.store.canTeacherAccessClass(widget.teacherId, item.classId),
      )
      .toList();
  List<DiagnosticAttempt> get _diagnostics => widget.learningStore
      .diagnosticHistoryForTeacher(widget.teacherId)
      .where((item) => item.studentId == widget.student.id)
      .toList();
  List<DemoRecording> get _recordings => widget.store.accessibleRecordings
      .where(
        (item) =>
            item.studentId == widget.student.id &&
            item.parentConsent &&
            widget.student.parentConsent,
      )
      .toList();

  List<_DetailActivity> get _activities {
    final items = <_DetailActivity>[
      for (final attempt in _practice)
        _DetailActivity(
          type: 'Latihan',
          title: attempt.title,
          score: attempt.score,
          date: attempt.finishedAt,
          status: attempt.status,
        ),
      for (final attempt in _diagnostics)
        _DetailActivity(
          type: 'Diagnostik',
          title: attempt.title,
          score: attempt.score,
          date: attempt.finishedAt,
          status: attempt.status,
        ),
      for (final recording in _recordings)
        if (recording.status == 'dievaluasi')
          _DetailActivity(
            type: 'Baca lisan',
            title: recording.targetText,
            score: recording.accuracyScore,
            status: recording.status,
          ),
    ]..sort((a, b) => (b.date ?? DateTime(0)).compareTo(a.date ?? DateTime(0)));
    return items;
  }

  @override
  Widget build(BuildContext context) {
    final tiles = List.generate(_tabNames.length, (index) {
      final selected = index == _tab;
      return Semantics(
        button: true,
        selected: selected,
        child: InkWell(
          key: ValueKey('student-detail-tab-$index'),
          onTap: () => setState(() => _tab = index),
          child: Container(
            constraints: const BoxConstraints(minHeight: 50),
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(
                  color: selected
                      ? ThemePalette.of(context)
                            .resolve(ReferenceDesign.teacher)
                      : ThemePalette.of(context)
                            .resolve(ReferenceDesign.teacherHairline),
                  width: selected ? 3 : 1,
                ),
              ),
            ),
            alignment: Alignment.centerLeft,
            padding: const EdgeInsets.symmetric(horizontal: 9),
            child: Text(
              _tabNames[index],
              style: TextStyle(
                fontSize: 12,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                color: selected
                    ? ThemePalette.of(context).resolve(ReferenceDesign.teacher)
                    : ThemePalette.of(context)
                          .resolve(ReferenceDesign.teacherBody),
              ),
            ),
          ),
        ),
      );
    });
    return AnimatedBuilder(
      animation: widget.learningStore,
      builder: (context, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          GridView.count(
            crossAxisCount: 2,
            childAspectRatio: 3.15,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            padding: EdgeInsets.zero,
            children: tiles,
          ),
          const SizedBox(height: 18),
          AnimatedSwitcher(
            duration: Duration.zero,
            child: KeyedSubtree(
              key: ValueKey(_tab),
              child: switch (_tab) {
                0 => _overview(),
                1 => _progress(),
                2 => _history(),
                _ => _evaluations(),
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _overview() {
    final now = DateTime.now();
    final monthly = _activities
        .where(
          (item) =>
              item.date?.year == now.year && item.date?.month == now.month,
        )
        .length;
    final durations = [
      for (final item in _practice)
        item.finishedAt.difference(item.startedAt).inSeconds,
      for (final item in _diagnostics)
        item.finishedAt.difference(item.startedAt).inSeconds,
    ].where((value) => value >= 0).toList();
    final duration = durations.isEmpty
        ? null
        : durations.fold<int>(0, (sum, value) => sum + value);
    final scored = _activities.where((item) => item.score != null).toList()
      ..sort(
        (a, b) => (b.date ?? DateTime(0)).compareTo(a.date ?? DateTime(0)),
      );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _detailMetricGrid([
          (
            'Aktivitas bulan ini',
            '$monthly',
            'latihan, tes, dan evaluasi bertanggal',
          ),
          (
            'Durasi belajar',
            duration == null ? '—' : _durationLabel(duration),
            duration == null
                ? 'Durasi belum tercatat'
                : 'berdasarkan waktu mulai dan selesai',
          ),
          (
            'Akurasi terbaru',
            scored.isEmpty ? '—' : '${scored.first.score}%',
            scored.isEmpty ? 'Belum ada hasil berskor' : scored.first.title,
          ),
          (
            'Perhatian',
            widget.student.needsSupport ? 'Perlu' : '—',
            widget.student.needsSupport
                ? 'Pendampingan ditandai guru'
                : widget.materialGaps.isEmpty
                ? 'Tidak ada indikator aktif'
                : '${widget.materialGaps.length} kebutuhan materi terbuka',
          ),
        ]),
        const SizedBox(height: 16),
        LayoutBuilder(
          builder: (context, constraints) {
            final mastery = Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: ThemePalette.of(context).fillTone(0xFFFFFFFF),
                border: Border.all(
                  color: ThemePalette.of(context)
                      .stroke(ReferenceDesign.teacherHairline),
                ),
                borderRadius: ReferenceDesign.panelRadius,
              ),
              child: _MasteryCard(
                latestMastery: widget.latestMastery.map(
                  (key, value) => MapEntry(key, value as MasteryRecord?),
                ),
                store: widget.store,
                studentName: widget.student.name,
              ),
            );
            final side = Column(
              children: [
                _RecommendationCard(
                  student: widget.student,
                  recommendation: widget.recommendation,
                  materialGaps: widget.materialGaps,
                  latestMastery: widget.latestMastery,
                  store: widget.store,
                  learningStore: widget.learningStore,
                  onChangeRecommendation: widget.onChangeRecommendation,
                ),
                const SizedBox(height: 14),
                _StudentInfoCard(student: widget.student),
              ],
            );
            if (constraints.maxWidth < 680) {
              return Column(
                children: [mastery, const SizedBox(height: 14), side],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 6, child: mastery),
                const SizedBox(width: 16),
                Expanded(flex: 4, child: side),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _progress() {
    final all =
        widget.learningStore
            .masteryHistoryForTeacher(widget.teacherId)
            .where((item) => item.studentId == widget.student.id)
            .where((item) => _aspect == 'semua' || item.aspect == _aspect)
            .where(
              (item) =>
                  _periodDays == 0 ||
                  item.recordedAt.isAfter(
                    DateTime.now().subtract(Duration(days: _periodDays)),
                  ),
            )
            .toList()
          ..sort((a, b) => a.recordedAt.compareTo(b.recordedAt));
    final history =
        widget.learningStore
            .masteryHistoryForTeacher(widget.teacherId)
            .where((item) => item.studentId == widget.student.id)
            .toList()
          ..sort((a, b) => a.recordedAt.compareTo(b.recordedAt));
    final current = widget.latestMastery.values.toList();
    current.sort((a, b) => a.score.compareTo(b.score));
    final target = current.isEmpty ? null : current.first;
    final nextAspect =
        target?.recommendedAspect ??
        (widget.materialGaps.isEmpty ? null : widget.materialGaps.first.aspect);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            _filterChip(
              '7 Hari',
              _periodDays == 7,
              () => setState(() => _periodDays = 7),
            ),
            _filterChip(
              '30 Hari',
              _periodDays == 30,
              () => setState(() => _periodDays = 30),
            ),
            _filterChip(
              'Semua periode',
              _periodDays == 0,
              () => setState(() => _periodDays = 0),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 7,
          runSpacing: 6,
          children: [
            _filterChip(
              'Semua aspek',
              _aspect == 'semua',
              () => setState(() => _aspect = 'semua'),
            ),
            for (final aspect in const [
              'huruf',
              'suku_kata',
              'kata',
              'kalimat',
            ])
              _filterChip(
                aspectLabel(aspect),
                _aspect == aspect,
                () => setState(() => _aspect = aspect),
              ),
          ],
        ),
        const SizedBox(height: 12),
        TeacherPanel(
          eyebrow: 'PERUBAHAN PENGUASAAN',
          title: 'Riwayat skor per aspek',
          trailing: all.length > 1
              ? Text(
                  '${all.last.score - all.first.score > 0 ? '+' : ''}${all.last.score - all.first.score} poin',
                  style: TextStyle(
                    color: ThemePalette.of(context)
                        .resolve(ReferenceDesign.teacher),
                    fontWeight: FontWeight.w800,
                  ),
                )
              : null,
          child: all.isEmpty
              ? const EmptyState(
                  message: 'Belum ada penguasaan tercatat pada periode ini.',
                  icon: Icons.show_chart_rounded,
                )
              : SizedBox(
                  height: 190,
                  child: CustomPaint(
                    painter: _MasteryProgressPainter(
                      all,
                      ThemePalette.of(context),
                    ),
                    child: const SizedBox.expand(),
                  ),
                ),
        ),
        const SizedBox(height: 14),
        LayoutBuilder(
          builder: (context, constraints) {
            final aspects = TeacherPanel(
              eyebrow: 'PER ASPEK',
              title: 'Perubahan skor',
              child: Column(
                children: [
                  for (final aspect in const [
                    'huruf',
                    'suku_kata',
                    'kata',
                    'kalimat',
                  ])
                    _aspectProgress(aspect, history),
                ],
              ),
            );
            final next = TeacherPanel(
              title: 'Target belajar berikutnya',
              color: ThemePalette.of(context)
                  .resolve(ReferenceDesign.teacherDeep),
              child: nextAspect == null
                  ? Text(
                      'Target berikutnya belum tersedia.',
                      style: TextStyle(
                        color: ThemePalette.of(context).tone(0xFFFFFFFF),
                      ),
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          aspectLabel(nextAspect),
                          style: TextStyle(
                            color: ThemePalette.of(context).tone(0xFFFFFFFF),
                            fontSize: 19,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          target?.reason.isNotEmpty == true
                              ? target!.reason
                              : widget.materialGaps.isNotEmpty
                              ? widget.materialGaps.first.reason
                              : 'Target ini tercatat dari hasil belajar terakhir.',
                          style: TextStyle(
                            color: ThemePalette.of(context)
                                .resolve(ReferenceDesign.teacherTint),
                            height: 1.45,
                          ),
                        ),
                        if (target?.recommendedLevel != null) ...[
                          const SizedBox(height: 8),
                          Text(
                            'Tingkat ${target!.recommendedLevel}',
                            style: TextStyle(
                              color: ThemePalette.of(context)
                                  .resolve(Colors.white70),
                            ),
                          ),
                        ],
                      ],
                    ),
            );
            if (constraints.maxWidth < 680) {
              return Column(
                children: [aspects, const SizedBox(height: 14), next],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 6, child: aspects),
                const SizedBox(width: 14),
                Expanded(flex: 4, child: next),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _history() {
    final items = _activities.where((item) {
      final typeOk = _activity == 'semua' || item.type == _activity;
      final periodOk =
          _periodDays == 0 ||
          (item.date != null &&
              item.date!.isAfter(
                DateTime.now().subtract(Duration(days: _periodDays)),
              ));
      return typeOk && periodOk;
    }).toList();
    final days = items
        .where((item) => item.date != null)
        .map((item) => DateUtils.dateOnly(item.date!))
        .toSet()
        .length;
    final durations = [
      for (final item in _practice)
        item.finishedAt.difference(item.startedAt).inSeconds,
      for (final item in _diagnostics)
        item.finishedAt.difference(item.startedAt).inSeconds,
    ].where((value) => value >= 0).toList();
    final averageDuration = durations.isEmpty
        ? null
        : durations.reduce((a, b) => a + b) ~/ durations.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 7,
          runSpacing: 7,
          children: [
            for (final type in const [
              'semua',
              'Latihan',
              'Diagnostik',
              'Baca lisan',
            ])
              _filterChip(
                type == 'semua' ? 'Semua aktivitas' : type,
                _activity == type,
                () => setState(() => _activity = type),
              ),
          ],
        ),
        const SizedBox(height: 7),
        Wrap(
          spacing: 7,
          children: [
            _filterChip(
              '7 Hari',
              _periodDays == 7,
              () => setState(() => _periodDays = 7),
            ),
            _filterChip(
              '30 Hari',
              _periodDays == 30,
              () => setState(() => _periodDays = 30),
            ),
            _filterChip(
              'Semua periode',
              _periodDays == 0,
              () => setState(() => _periodDays = 0),
            ),
          ],
        ),
        const SizedBox(height: 14),
        LayoutBuilder(
          builder: (context, constraints) {
            final timeline = Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const _DetailEyebrow('LINIMASA BELAJAR'),
                if (items.isEmpty)
                  const EmptyState(
                    message: 'Belum ada aktivitas pada filter ini.',
                    icon: Icons.history_rounded,
                  )
                else
                  for (final item in items) _historyRow(item),
              ],
            );
            final habits = TeacherPanel(
              eyebrow: 'KEBIASAAN BELAJAR',
              title: 'Ringkasan kebiasaan',
              child: Column(
                children: [
                  _DetailStat(
                    value: '${items.length}',
                    label: 'aktivitas pada filter ini',
                  ),
                  _DetailStat(
                    value: days == 0 ? '—' : '$days',
                    label: days == 0
                        ? 'hari aktif belum tersedia'
                        : 'hari aktif bertanggal',
                  ),
                  _DetailStat(
                    value: averageDuration == null
                        ? '—'
                        : _durationLabel(averageDuration),
                    label: averageDuration == null
                        ? 'rata-rata durasi belum tersedia'
                        : 'rata-rata durasi latihan dan tes',
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Ringkasan hanya memakai aktivitas yang tercatat.',
                    style: TextStyle(
                      color: ThemePalette.of(context)
                          .resolve(ReferenceDesign.teacherBody),
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            );
            if (constraints.maxWidth < 680) {
              return Column(
                children: [timeline, const SizedBox(height: 14), habits],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 6, child: timeline),
                const SizedBox(width: 14),
                Expanded(flex: 4, child: habits),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _evaluations() {
    final recordings = _recordings
        .where((item) => item.status == 'dievaluasi')
        .toList();
    final pendingCount = _recordings
        .where((item) => item.status == 'terkirim')
        .length;
    final scores = [
      for (final item in recordings)
        if (item.accuracyScore != null) item.accuracyScore!,
      for (final item in recordings)
        if (item.fluencyScore != null) item.fluencyScore!,
    ];
    final average = scores.isEmpty
        ? null
        : (scores.reduce((a, b) => a + b) / scores.length).round();
    final latest = widget.latestMastery.values.toList()
      ..sort((a, b) => a.score.compareTo(b.score));
    final priority = latest.isEmpty
        ? widget.student.needsSupport
              ? 'Pendampingan'
              : 'Belum tersedia'
        : aspectLabel(latest.first.aspect);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _detailMetricGrid([
          ('Rekaman dinilai', '${recordings.length}', 'evaluasi guru tersedia'),
          (
            'Rata-rata skor',
            average == null ? '—' : '$average%',
            average == null
                ? 'Nilai belum tersedia'
                : 'dari skor ketepatan dan kelancaran',
          ),
          (
            'Prioritas dukungan',
            priority,
            latest.isEmpty
                ? 'belum ada prioritas belajar tercatat'
                : 'aspek dengan penguasaan terbaru terendah',
          ),
        ]),
        const SizedBox(height: 14),
        if (pendingCount > 0)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              '$pendingCount rekaman masih menunggu penilaian guru.',
              style: TextStyle(
                fontSize: 12,
                color: ThemePalette.of(context)
                    .resolve(ReferenceDesign.teacherBody),
              ),
            ),
          ),
        if (recordings.isEmpty)
          EmptyState(
            message: widget.student.parentConsent
                ? 'Belum ada penilaian guru untuk siswa ini.'
                : 'Persetujuan wali belum tersedia; rekaman tidak dapat ditampilkan.',
            icon: Icons.rate_review_outlined,
          )
        else
          for (final recording in recordings) ...[
            TeacherPanel(
              eyebrow: 'PENILAIAN GURU',
              title: recording.targetText,
              trailing: const StatusBadge(
                label: 'Selesai',
                variant: StatusVariant.success,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Tanggal evaluasi tidak tersedia pada data halaman ini.',
                    style: TextStyle(
                      fontSize: 10.5,
                      color: ThemePalette.of(context)
                          .resolve(ReferenceDesign.teacherBody),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        child: _DetailScore(
                          label: 'Ketepatan',
                          score: recording.accuracyScore,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _DetailScore(
                          label: 'Kelancaran',
                          score: recording.fluencyScore,
                        ),
                      ),
                    ],
                  ),
                  if (recording.comment.isNotEmpty) ...[
                    const SizedBox(height: 13),
                    _teacherFeedback('Catatan guru', recording.comment),
                  ],
                  if (recording.advice.isNotEmpty) ...[
                    const SizedBox(height: 9),
                    _teacherFeedback('Saran belajar', recording.advice),
                  ],
                  const SizedBox(height: 12),
                  _StudentRecordingPlayback(recordingId: recording.id),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      key: ValueKey('student-evaluation-${recording.id}'),
                      onPressed: () => Navigator.pushNamed(
                        context,
                        '/guru/rekaman',
                        arguments: recording.id,
                      ),
                      icon: const Icon(Icons.rate_review_outlined, size: 18),
                      label: const Text('Ubah Penilaian'),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
          ],
      ],
    );
  }

  Widget _filterChip(String label, bool selected, VoidCallback onTap) =>
      Semantics(
        button: true,
        selected: selected,
        child: InkWell(
          onTap: onTap,
          borderRadius: const BorderRadius.only(topRight: Radius.circular(12)),
          child: Container(
            constraints: const BoxConstraints(minHeight: 38),
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: BoxDecoration(
              color: selected
                  ? ThemePalette.of(context).fill(ReferenceDesign.teacherTint)
                  : Colors.transparent,
              border: Border.all(
                color: selected
                    ? ThemePalette.of(context).resolve(ReferenceDesign.teacher)
                    : ThemePalette.of(context)
                          .resolve(ReferenceDesign.teacherHairline),
              ),
              borderRadius: const BorderRadius.only(
                topRight: Radius.circular(12),
              ),
            ),
            child: Text(
              label,
              style: TextStyle(
                color: selected
                    ? ThemePalette.of(context)
                          .resolve(ReferenceDesign.teacherDeep)
                    : ThemePalette.of(context)
                          .resolve(ReferenceDesign.teacherBody),
                fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                fontSize: 11,
              ),
            ),
          ),
        ),
      );

  Widget _detailMetricGrid(List<(String, String, String)> metrics) =>
      LayoutBuilder(
        builder: (context, constraints) {
          final itemWidth = (constraints.maxWidth - 12) / 2;
          return Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              for (final item in metrics)
                SizedBox(
                  width: itemWidth,
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 100),
                    padding: const EdgeInsets.fromLTRB(14, 13, 12, 12),
                    decoration: BoxDecoration(
                      color: ThemePalette.of(context).fillTone(0xFFFFFFFF),
                      border: Border(
                        top: BorderSide(
                          color: ThemePalette.of(context)
                              .stroke(ReferenceDesign.teacherHairline),
                        ),
                        bottom: BorderSide(
                          color: ThemePalette.of(context)
                              .stroke(ReferenceDesign.teacherHairline),
                        ),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.$1.toUpperCase(),
                          style: TextStyle(
                            fontSize: 9,
                            letterSpacing: .6,
                            fontWeight: FontWeight.w800,
                            color: ThemePalette.of(context)
                                .resolve(ReferenceDesign.teacherBody),
                          ),
                        ),
                        const SizedBox(height: 7),
                        Text(
                          item.$2,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 21,
                            height: 1.1,
                            fontWeight: FontWeight.w700,
                            color: ThemePalette.of(context)
                                .resolve(ReferenceDesign.teacherDeep),
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          item.$3,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 10.5,
                            height: 1.35,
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
        },
      );

  Widget _aspectProgress(String aspect, List<MasteryRecord> history) {
    final values = history.where((item) => item.aspect == aspect).toList()
      ..sort((a, b) => a.recordedAt.compareTo(b.recordedAt));
    final score = widget.latestMastery[aspect]?.score;
    final change = values.length < 2
        ? null
        : values.last.score - values[values.length - 2].score;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  aspectLabel(aspect),
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: ThemePalette.of(context)
                        .resolve(ReferenceDesign.teacherDeep),
                  ),
                ),
              ),
              Text(
                score == null ? '—' : '$score%',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: ThemePalette.of(context)
                      .resolve(ReferenceDesign.teacherDeep),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(5),
            child: LinearProgressIndicator(
              value: score == null ? 0 : score / 100,
              minHeight: 6,
              backgroundColor: ThemePalette.of(context)
                  .fill(ReferenceDesign.teacherTile),
              color: ThemePalette.of(context).resolve(ReferenceDesign.teacher),
            ),
          ),
          const SizedBox(height: 4),
          Align(
            alignment: Alignment.centerRight,
            child: Text(
              change == null
                  ? 'Perubahan belum tersedia'
                  : '${change > 0 ? '+' : ''}$change poin',
              style: TextStyle(
                fontSize: 10,
                color: ThemePalette.of(context)
                    .resolve(ReferenceDesign.teacherBody),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _historyRow(_DetailActivity item) => Container(
    padding: const EdgeInsets.symmetric(vertical: 13),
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
        CircleAvatar(
          radius: 18,
          backgroundColor: item.type == 'Baca lisan'
              ? ThemePalette.of(context).fillTone(0xFFF5E8D6)
              : ThemePalette.of(context).fill(ReferenceDesign.teacherTint),
          child: Text(
            item.type.substring(0, 1),
            style: TextStyle(
              color: ThemePalette.of(context).resolve(ReferenceDesign.teacher),
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${item.type} · ${item.date == null ? 'Tanggal tidak tersedia' : _studentDate(item.date!)}',
                style: TextStyle(
                  fontSize: 10,
                  color: ThemePalette.of(context)
                      .resolve(ReferenceDesign.teacherBody),
                ),
              ),
              const SizedBox(height: 3),
              Text(
                item.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: ThemePalette.of(context)
                      .resolve(ReferenceDesign.teacherDeep),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 7),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              item.score == null ? '—' : '${item.score}%',
              style: TextStyle(
                fontWeight: FontWeight.w800,
                color: ThemePalette.of(context)
                    .resolve(ReferenceDesign.teacherDeep),
              ),
            ),
            Text(
              item.status,
              style: TextStyle(
                fontSize: 9.5,
                color: ThemePalette.of(context)
                    .resolve(ReferenceDesign.teacherBody),
              ),
            ),
          ],
        ),
      ],
    ),
  );

  Widget _teacherFeedback(String label, String value) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: ThemePalette.of(context).fill(ReferenceDesign.teacherTint),
      borderRadius: BorderRadius.only(topRight: Radius.circular(14)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label.toUpperCase(),
          style: TextStyle(
            fontSize: 9,
            letterSpacing: .7,
            fontWeight: FontWeight.w800,
            color: ThemePalette.of(context)
                .resolve(ReferenceDesign.teacherBody),
          ),
        ),
        const SizedBox(height: 5),
        Text(
          value,
          style: TextStyle(
            fontSize: 12.5,
            height: 1.45,
            color: ThemePalette.of(context)
                .resolve(ReferenceDesign.teacherDeep),
          ),
        ),
      ],
    ),
  );

  String _durationLabel(int seconds) {
    final hours = seconds ~/ 3600;
    final minutes = seconds % 3600 ~/ 60;
    return hours > 0 ? '${hours}j ${minutes}m' : '${minutes}m';
  }

  String _studentDate(DateTime value) =>
      '${value.day} ${const ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'][value.month - 1]} ${value.year}';
}

class _DetailActivity {
  const _DetailActivity({
    required this.type,
    required this.title,
    required this.status,
    this.score,
    this.date,
  });
  final String type;
  final String title;
  final String status;
  final int? score;
  final DateTime? date;
}

class _DetailEyebrow extends StatelessWidget {
  const _DetailEyebrow(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(
      text,
      style: TextStyle(
        fontSize: 9.5,
        letterSpacing: 1,
        fontWeight: FontWeight.w800,
        color: ThemePalette.of(context).resolve(ReferenceDesign.teacherBody),
      ),
    ),
  );
}

class _DetailStat extends StatelessWidget {
  const _DetailStat({required this.value, required this.label});
  final String value;
  final String label;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 9),
    child: Row(
      children: [
        SizedBox(
          width: 52,
          child: Text(
            value,
            style: TextStyle(
              fontSize: 23,
              fontWeight: FontWeight.w800,
              color: ThemePalette.of(context).resolve(ReferenceDesign.teacher),
            ),
          ),
        ),
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              color: ThemePalette.of(context)
                  .resolve(ReferenceDesign.teacherDeep),
            ),
          ),
        ),
      ],
    ),
  );
}

class _DetailScore extends StatelessWidget {
  const _DetailScore({required this.label, required this.score});
  final String label;
  final int? score;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(vertical: 10),
    decoration: BoxDecoration(
      border: Border(
        bottom: BorderSide(
          color: ThemePalette.of(context)
              .stroke(ReferenceDesign.teacherHairline),
        ),
      ),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            color: ThemePalette.of(context)
                .resolve(ReferenceDesign.teacherBody),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          score == null ? '—' : '$score%',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            color: ThemePalette.of(context)
                .resolve(ReferenceDesign.teacherDeep),
          ),
        ),
      ],
    ),
  );
}

class _MasteryProgressPainter extends CustomPainter {
  const _MasteryProgressPainter(this.records, this.palette);
  final List<MasteryRecord> records;
  static const _aspects = ['huruf', 'suku_kata', 'kata', 'kalimat'];
  static const _colors = [
    ReferenceDesign.teacher,
    Color(0xFF6F94B7),
    Color(0xFFC38A42),
    Color(0xFF738D78),
  ];
  final ThemePalette palette;
  @override
  void paint(Canvas canvas, Size size) {
    const left = 35.0, right = 10.0, top = 12.0, bottom = 38.0;
    final chart = Rect.fromLTRB(
      left,
      top,
      size.width - right,
      size.height - bottom,
    );
    final gridPaint = Paint()
      ..color = palette.resolve(ReferenceDesign.teacherHairline)
      ..strokeWidth = 1;
    final label = TextPainter(textDirection: TextDirection.ltr);
    for (final value in [0, 25, 50, 75, 100]) {
      final y = chart.bottom - value / 100 * chart.height;
      canvas.drawLine(Offset(chart.left, y), Offset(chart.right, y), gridPaint);
      label.text = TextSpan(
        text: '$value%',
        style: TextStyle(
          fontSize: 9,
          color: palette.resolve(ReferenceDesign.teacherBody),
        ),
      );
      label.layout();
      label.paint(canvas, Offset(0, y - label.height / 2));
    }
    if (records.isEmpty) return;
    final earliest = records.first.recordedAt;
    final latest = records.last.recordedAt;
    final span = latest.difference(earliest).inMilliseconds;
    final series = _aspects
        .map(
          (aspect) => records.where((item) => item.aspect == aspect).toList(),
        )
        .where((items) => items.isNotEmpty)
        .toList();
    for (var seriesIndex = 0; seriesIndex < series.length; seriesIndex++) {
      final items = series[seriesIndex];
      final color = palette.resolve(
        _colors[_aspects.indexOf(items.first.aspect)],
      );
      final points = items.map((item) {
        final x = span == 0
            ? chart.center.dx
            : chart.left +
                  item.recordedAt.difference(earliest).inMilliseconds /
                      span *
                      chart.width;
        final y = chart.bottom - item.score.clamp(0, 100) / 100 * chart.height;
        return Offset(x, y);
      }).toList();
      final path = Path();
      for (var index = 0; index < points.length; index++) {
        final point = points[index];
        if (index == 0) {
          path.moveTo(point.dx, point.dy);
        } else {
          final previous = points[index - 1];
          final midpoint = (previous.dx + point.dx) / 2;
          path.cubicTo(
            midpoint,
            previous.dy,
            midpoint,
            point.dy,
            point.dx,
            point.dy,
          );
        }
      }
      if (points.length > 1) {
        final area = Path.from(path)
          ..lineTo(points.last.dx, chart.bottom)
          ..lineTo(points.first.dx, chart.bottom)
          ..close();
        canvas.drawPath(area, Paint()..color = color.withValues(alpha: .08));
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
      for (final point in points) {
        canvas.drawCircle(
          point,
          4.8,
          Paint()..color = palette.tone(0xFFFFFFFF),
        );
        canvas.drawCircle(point, 3.8, Paint()..color = color);
      }
      final legendText = TextPainter(
        text: TextSpan(
          text: aspectLabel(items.first.aspect),
          style: TextStyle(
            fontSize: 9,
            color: palette.resolve(ReferenceDesign.teacherBody),
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final legendX = chart.left + seriesIndex * (chart.width / series.length);
      canvas.drawCircle(
        Offset(legendX + 4, size.height - 8),
        3,
        Paint()..color = color,
      );
      legendText.paint(
        canvas,
        Offset(legendX + 10, size.height - legendText.height - 3),
      );
    }
    final dateTextStyle = TextStyle(
      fontSize: 8,
      color: palette.resolve(ReferenceDesign.teacherBody),
    );
    final firstDate = TextPainter(
      text: TextSpan(text: _shortDate(earliest), style: dateTextStyle),
      textDirection: TextDirection.ltr,
    )..layout();
    final lastDate = TextPainter(
      text: TextSpan(text: _shortDate(latest), style: dateTextStyle),
      textDirection: TextDirection.ltr,
    )..layout();
    firstDate.paint(canvas, Offset(chart.left, chart.bottom + 3));
    lastDate.paint(
      canvas,
      Offset(chart.right - lastDate.width, chart.bottom + 3),
    );
  }

  String _shortDate(DateTime date) => '${date.day}/${date.month}';

  @override
  bool shouldRepaint(covariant _MasteryProgressPainter oldDelegate) =>
      oldDelegate.palette.surface != palette.surface ||
      oldDelegate.palette.primary != palette.primary ||
      oldDelegate.records != records;
}

class _StudentRecordingPlayback extends StatefulWidget {
  const _StudentRecordingPlayback({required this.recordingId});
  final int recordingId;
  @override
  State<_StudentRecordingPlayback> createState() =>
      _StudentRecordingPlaybackState();
}

class _StudentRecordingPlaybackState extends State<_StudentRecordingPlayback> {
  RecordingService? _audio;
  StreamSubscription<PlayerState>? _states;
  bool _loading = false;
  bool _playing = false;
  String? _error;

  @override
  void dispose() {
    _states?.cancel();
    unawaited(_audio?.dispose() ?? Future<void>.value());
    super.dispose();
  }

  Future<void> _toggle() async {
    if (!LearningSession.enabled) {
      setState(
        () => _error = 'Audio hanya tersedia saat terhubung ke backend.',
      );
      return;
    }
    if (_loading) return;
    if (_playing) {
      await _audio?.stopPlayback();
      if (mounted) setState(() => _playing = false);
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final bytes = await LearningSession.api.download(
        'guru/rekaman/${widget.recordingId}/audio',
      );
      if (!mounted) return;
      _audio ??= RecordingService();
      _states ??= _audio!.playback.onPlayerStateChanged.listen((state) {
        if (mounted) setState(() => _playing = state == PlayerState.playing);
      });
      await _audio!.play(
        bytes,
        mimeType: bytes.length > 12 && bytes[0] == 82 && bytes[1] == 73
            ? 'audio/wav'
            : 'audio/mp4',
      );
    } catch (error) {
      if (mounted) {
        setState(() => _error = 'Rekaman tidak dapat diputar. $error');
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      OutlinedButton.icon(
        onPressed: _loading ? null : _toggle,
        icon: _loading
            ? const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : Icon(_playing ? Icons.stop_rounded : Icons.play_arrow_rounded),
        label: Text(
          _loading
              ? 'Memuat rekaman\u2026'
              : _playing
              ? 'Hentikan rekaman'
              : 'Dengarkan rekaman',
        ),
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 44),
          foregroundColor: ThemePalette.of(context)
              .resolve(ReferenceDesign.teacher),
          side: BorderSide(
            color: ThemePalette.of(context)
                .stroke(ReferenceDesign.teacherHairline),
          ),
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.only(topRight: Radius.circular(14)),
          ),
        ),
      ),
      if (_error != null) ...[
        const SizedBox(height: 7),
        Text(
          _error!,
          style: TextStyle(fontSize: 11, color: ThemePalette.of(context).error),
        ),
      ],
    ],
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
        style: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: ThemePalette.of(context).resolve(ReferenceDesign.teacherDeep),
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
                    ? ThemePalette.of(context)
                          .resolve(ReferenceDesign.teacherDeep)
                    : ThemePalette.of(context)
                          .resolve(ReferenceDesign.teacherBody),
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
                backgroundColor: ThemePalette.of(context)
                    .fill(ReferenceDesign.teacherTile),
                color: ThemePalette.of(context)
                    .resolve(ReferenceDesign.teacher),
              ),
            ),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 42,
            child: Text(
              '${record.score}%',
              textAlign: TextAlign.right,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: ThemePalette.of(context)
                    .resolve(ReferenceDesign.teacherDeep),
              ),
            ),
          ),
        ],
      ),
    );
  }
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
        decoration: BoxDecoration(
          color: ThemePalette.of(context).fill(ReferenceDesign.teacherDeep),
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
            Text(
              'REKOMENDASI AKTIF',
              style: TextStyle(
                fontSize: 9.5,
                fontWeight: FontWeight.w800,
                letterSpacing: 1,
                color: ThemePalette.of(context).resolve(ReferenceDesign.orange),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              recommendation == null
                  ? 'Belum ada rekomendasi'
                  : store.materialById(recommendation!.materialId)?.title ??
                        'Materi tidak tersedia',
              style: TextStyle(
                fontSize: 19,
                height: 1.3,
                fontWeight: FontWeight.w600,
                color: ThemePalette.of(context).tone(0xFFFFFFFF),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              recommendation == null
                  ? 'Lengkapi diagnostik agar sistem dapat menyarankan materi.'
                  : 'Diberikan oleh ${recommendation!.source == 'guru' ? 'guru' : 'sistem'} berdasarkan hasil diagnostik terakhir.',
              style: TextStyle(
                fontSize: 12.5,
                height: 1.5,
                color: ThemePalette.of(context)
                    .resolve(ReferenceDesign.teacherTint),
              ),
            ),
            const SizedBox(height: 14),
            InkWell(
              key: const ValueKey('change-recommendation'),
              onTap: onChangeRecommendation,
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Text(
                      'Ubah rekomendasi',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: ThemePalette.of(context).tone(0xFFFFFFFF),
                      ),
                    ),
                    SizedBox(width: 8),
                    Icon(
                      Icons.arrow_forward_rounded,
                      size: 17,
                      color: ThemePalette.of(context).tone(0xFFFFFFFF),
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
                Icon(
                  Icons.library_add_rounded,
                  size: 17,
                  color: ThemePalette.of(context).warning,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Materi perlu disiapkan: ${aspectLabel(gap.aspect)} tingkat ${gap.level}. ${gap.reason}',
                    style: TextStyle(
                      fontSize: 12,
                      height: 1.45,
                      fontWeight: FontWeight.w600,
                      color: ThemePalette.of(context).warning,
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
        activeThumbColor: ThemePalette.of(context)
            .resolve(ReferenceDesign.teacher),
        onChanged: (value) =>
            apiAction(context, () => AdminApi.support(student.id, value)),
      ),
    ],
  );
}
