import '../../../core/theme/theme_palette.dart';
import '../../../core/api/admin_api.dart';
import '../../../core/components/api_action.dart';

import 'package:flutter/material.dart';

import '../../../core/theme/app_tokens.dart';
import '../teacher_demo_store.dart';
import '../teacher_widgets.dart';
import '../../../core/components/reference_design.dart';
import '../../../core/components/reference_teacher_rows.dart';

class ClassesPage extends StatefulWidget {
  const ClassesPage({super.key});

  @override
  State<ClassesPage> createState() => _ClassesPageState();
}

class _ClassesPageState extends State<ClassesPage> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = TeacherDemoStore.instance;
    final query = _searchController.text.trim().toLowerCase();
    final classes = store.accessibleClasses
        .where((item) => item.name.toLowerCase().contains(query))
        .toList();
    final years = store.accessibleClasses
        .map((item) => item.year)
        .where((year) => year.isNotEmpty)
        .toSet()
        .toList();
    return ListView(
      padding: ReferenceDesign.pagePadding,
      children: [
        const ReferenceEyebrow('Ruang belajar', teacher: true),
        const SizedBox(height: 7),
        const Text(
          'Kelas yang Anda dampingi',
          style: TextStyle(fontSize: 30, height: 1.2, letterSpacing: -1.1),
        ),
        const SizedBox(height: 7),
        Text(
          '${years.isEmpty ? 'Tahun ajaran berjalan' : 'Tahun ajaran ${years.join(', ')}'}'
          ' · ${store.accessibleClasses.length} kelas aktif',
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
            key: const ValueKey('add-class'),
            onPressed: () => Navigator.pushNamed(context, '/guru/kelas/form'),
            icon: const Icon(Icons.add_rounded, size: 18),
            label: const Text('Buat kelas'),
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
          key: const ValueKey('reference-class-search'),
          controller: _searchController,
          decoration: const InputDecoration(
            hintText: 'Cari nama kelas',
            prefixIcon: Icon(Icons.search, size: 20),
          ),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 14),
        if (classes.isEmpty)
          const EmptyState(
            message: 'Belum ada kelas yang cocok.',
            icon: Icons.bookmark_border,
          ),
        for (final item in classes)
          ReferenceClassRow(
            name: item.name,
            year: item.year,
            count: store.accessibleStudents
                .where((s) => s.classId == item.id && s.active)
                .length,
            onTap: () => Navigator.pushNamed(context, '/guru/siswa'),
            onEdit: () => Navigator.pushNamed(
              context,
              '/guru/kelas/form',
              arguments: item.id,
            ),
            onDelete: () {
              if (store.accessibleStudents.any((s) => s.classId == item.id)) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Kelas berisi siswa dan belum dapat dihapus.',
                    ),
                  ),
                );
              } else {
                apiAction(context, () => AdminApi.deleteClass(item.id));
              }
            },
          ),
        const SizedBox(height: 20),
        ExpansionTile(
          tilePadding: EdgeInsets.zero,
          title: const Text(
            'Tahun ajaran dan pengelolaan kelas',
            style: TextStyle(fontSize: 14),
          ),
          children: [
            for (final item in store.accessibleClasses)
              Padding(
                padding: const EdgeInsets.only(bottom: AppTokens.space12),
                child: _ClassCard(
                  id: item.id,
                  name: item.name,
                  grade: item.grade,
                  count: store.accessibleStudents
                      .where(
                        (student) =>
                            student.classId == item.id && student.active,
                      )
                      .length,
                  year: item.year,
                  onEdit: () => Navigator.pushNamed(
                    context,
                    '/guru/kelas/form',
                    arguments: item.id,
                  ),
                ),
              ),
            Container(
              margin: const EdgeInsets.only(top: AppTokens.space4),
              padding: const EdgeInsets.all(AppTokens.space12),
              decoration: BoxDecoration(
                color: ThemePalette.of(context)
                    .fill(ThemePalette.of(context).sunshine),
                borderRadius: BorderRadius.circular(AppTokens.radiusLarge),
                border: Border.all(
                  color: ThemePalette.of(context).strokeTone(0xFFEBD78D),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.warning_amber_rounded,
                    size: 18,
                    color: ThemePalette.of(context).warning,
                  ),
                  SizedBox(width: AppTokens.space10),
                  Expanded(
                    child: Text(
                      'Kelas hanya dapat dihapus jika tidak memiliki siswa. Pindahkan siswa terlebih dahulu.',
                      style: TextStyle(
                        fontSize: 12,
                        height: 1.4,
                        color: ThemePalette.of(context).warning,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class ClassFormPage extends StatefulWidget {
  const ClassFormPage({this.classId, super.key});

  final int? classId;

  @override
  State<ClassFormPage> createState() => _ClassFormPageState();
}

class _ClassFormPageState extends State<ClassFormPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late int _grade;

  @override
  void initState() {
    super.initState();
    final current = widget.classId == null
        ? null
        : TeacherDemoStore.instance.classById(widget.classId!);
    _name = TextEditingController(text: current?.name ?? '');
    _grade = current?.grade ?? 1;
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.classId != null;
    final year =
        TeacherDemoStore.instance.classById(widget.classId ?? -1)?.year ??
        '${DateTime.now().year}/${DateTime.now().year + 1}';
    return ListView(
      padding: ReferenceDesign.pagePadding,
      children: [
        TeacherPageHeading(
          section: editing ? 'Pengaturan kelas' : 'Ruang belajar baru',
          title: editing
              ? 'Ubah ${_name.text.isEmpty ? 'kelas' : _name.text}'
              : 'Buat kelas',
          subtitle: 'Identitas kelas membantu mengelompokkan siswa dan laporan belajar.',
          titleSize: 26,
          onBack: () => Navigator.maybePop(context),
        ),
        const TeacherInfoCard(
          eyebrow: 'Yang perlu disiapkan',
          title: 'Gunakan nama yang mudah dikenal.',
          body: 'Tingkat kelas menentukan rekomendasi awal. Tahun ajaran memakai format YYYY/YYYY.',
        ),
        const SizedBox(height: 14),
        TeacherFormSheet(
          footer: TeacherFormFooter(
            onCancel: () => Navigator.maybePop(context),
            onSave: _save,
            saveLabel: editing ? 'Simpan perubahan' : 'Buat kelas',
            saveKey: const ValueKey('save-class'),
          ),
          children: [
            Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const ReferenceFieldLabel('Nama kelas', compact: true),
                  TextFormField(
                    controller: _name,
                    decoration: const InputDecoration(hintText: 'Contoh: 1A'),
                    onChanged: (_) => setState(() {}),
                    validator: (value) => value == null || value.trim().isEmpty
                        ? 'Nama kelas wajib diisi.'
                        : null,
                  ),
                  const SizedBox(height: 18),
                  const ReferenceFieldLabel('Tingkat', compact: true),
                  DropdownButtonFormField<int>(
                    isExpanded: true,
                    initialValue: _grade,
                    items: [
                      for (var grade = 1; grade <= 3; grade++)
                        DropdownMenuItem(
                          value: grade,
                          child: Text('Kelas $grade'),
                        ),
                    ],
                    onChanged: (value) =>
                        setState(() => _grade = value ?? _grade),
                  ),
                  const SizedBox(height: 18),
                  const ReferenceFieldLabel('Tahun ajaran', compact: true),
                  TextFormField(
                    initialValue: year,
                    readOnly: true,
                    decoration: const InputDecoration(),
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final store = TeacherDemoStore.instance;
    final name = _name.text.trim();
    final duplicate = store.accessibleClasses.any(
      (item) =>
          item.name.toLowerCase() == name.toLowerCase() &&
          item.id != widget.classId,
    );
    if (duplicate) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nama kelas sudah digunakan.')),
      );
      return;
    }
    final saved = await apiAction(
      context,
      () => AdminApi.saveClass(id: widget.classId, name: name, grade: _grade),
    );
    if (!saved || !mounted) return;
    Navigator.maybePop(context);
  }
}

class _ClassCard extends StatelessWidget {
  const _ClassCard({
    required this.id,
    required this.name,
    required this.grade,
    required this.count,
    required this.year,
    required this.onEdit,
  });

  final int id;
  final String name;
  final int grade;
  final int count;
  final String year;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final store = TeacherDemoStore.instance;
    final tileColor = id.isEven
        ? ThemePalette.of(context).sky
        : ThemePalette.of(context).resolve(ReferenceDesign.teacherTint);
    return Container(
      decoration: BoxDecoration(
        color: ThemePalette.of(context).fill(ThemePalette.of(context).surface),
        borderRadius: BorderRadius.circular(AppTokens.radiusLarge),
        border: Border.all(
          color: ThemePalette.of(context)
              .stroke(ReferenceDesign.teacherHairline),
        ),
        boxShadow: AppTokens.cardShadow,
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(AppTokens.space14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 56,
                  height: 56,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: tileColor,
                    borderRadius: BorderRadius.circular(AppTokens.radiusMedium),
                  ),
                  child: Text(
                    name
                        .replaceAll('Kelas ', '')
                        .split(' ')
                        .map((w) => w[0])
                        .take(2)
                        .join(),
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: ThemePalette.of(context).text,
                    ),
                  ),
                ),
                const SizedBox(width: AppTokens.space12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: ThemePalette.of(context)
                              .fill(ThemePalette.of(context).sky),
                          borderRadius: BorderRadius.circular(
                            AppTokens.radiusRound,
                          ),
                        ),
                        child: Text(
                          'TINGKAT $grade',
                          style: TextStyle(
                            fontSize: 9,
                            letterSpacing: 0.6,
                            fontWeight: FontWeight.w800,
                            color: ThemePalette.of(context).secondary,
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        name,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                          color: ThemePalette.of(context).text,
                        ),
                      ),
                      Text(
                        '$year · ${store.teacherName}',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: ThemePalette.of(context)
                              .resolve(ReferenceDesign.teacherBody),
                        ),
                      ),
                    ],
                  ),
                ),
                PopupMenuButton<String>(
                  tooltip: 'Aksi kelas',
                  padding: EdgeInsets.zero,
                  iconSize: 18,
                  onSelected: (value) {
                    if (value == 'delete') {
                      if (store.accessibleStudents.any(
                        (item) => item.classId == id,
                      )) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Kelas berisi siswa dan belum dapat dihapus.',
                            ),
                          ),
                        );
                      } else {
                        apiAction(context, () => AdminApi.deleteClass(id));
                      }
                    } else {
                      onEdit();
                    }
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 'edit', child: Text('Ubah kelas')),
                    PopupMenuItem(value: 'delete', child: Text('Hapus kelas')),
                  ],
                ),
              ],
            ),
          ),
          Divider(
            height: 1,
            color: ThemePalette.of(context)
                .resolve(ReferenceDesign.teacherHairline),
          ),
          InkWell(
            onTap: onEdit,
            borderRadius: const BorderRadius.vertical(
              bottom: Radius.circular(AppTokens.radiusLarge),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppTokens.space14,
                vertical: AppTokens.space10,
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.people_outline_rounded,
                    size: 17,
                    color: ThemePalette.of(context).text,
                  ),
                  const SizedBox(width: AppTokens.space8),
                  Expanded(
                    child: Text(
                      '$count siswa',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: ThemePalette.of(context).text,
                      ),
                    ),
                  ),
                  Text(
                    'Kelola kelas',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: ThemePalette.of(context).text,
                    ),
                  ),
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 18,
                    color: ThemePalette.of(context).text,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
