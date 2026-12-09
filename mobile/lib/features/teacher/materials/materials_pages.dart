import '../../../core/theme/theme_palette.dart';
import '../../student/learning_narration_button.dart';
import '../../../core/api/learning_session.dart';
import '../../../core/api/admin_api.dart';
import '../../../core/components/api_action.dart';

import 'package:flutter/material.dart';

import '../../../core/components/baca_button.dart';
import '../../../core/theme/app_tokens.dart';
import '../teacher_demo_store.dart';
import '../teacher_widgets.dart';
import '../../../core/components/reference_design.dart';
import '../../../core/components/reference_learning.dart';

class MaterialsPage extends StatefulWidget {
  const MaterialsPage({super.key});

  @override
  State<MaterialsPage> createState() => _MaterialsPageState();
}

class _MaterialsPageState extends State<MaterialsPage> {
  String _aspect = 'Semua aspek';
  int? _level;
  String _status = 'Semua status';
  String _query = '';
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _showMaterial(DemoMaterial item) => showDialog<void>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, refresh) {
        final store = TeacherDemoStore.instance;
        final material = store.materials.firstWhere((m) => m.id == item.id);
        final questions = store.questions
            .where((q) => q.materialId == item.id && q.usage != 'diagnostik')
            .toList();
        bool matches(DemoQuestion q) =>
            q.aspect == material.aspect && q.level == material.level;
        final ready = questions
            .where((q) => matches(q) && q.status == 'disetujui')
            .length;
        return AlertDialog(
          title: Text(material.title),
          scrollable: true,
          content: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Bab ${aspectLabel(material.aspect)} · Tingkat ${material.level}',
              ),
              const SizedBox(height: 12),
              Text(material.content),
              LearningNarrationButton(
                path: 'learning-audio/material/${material.id}/content',
                label: 'Dengarkan materi',
              ),
              const SizedBox(height: 16),
              Text('$ready dari ${questions.length} soal siap untuk latihan.'),
              if (questions.isEmpty)
                const Text('Belum ada soal latihan terkait.'),
              for (final q in questions) ...[
                const Divider(),
                Text('${q.type} · ${q.status}'),
                Text(q.prompt),
                if (q.targetText case final target?)
                  Text('Target bacaan: $target'),
                for (final choice in q.choices)
                  Text(
                    choice == q.correctAnswer
                        ? '$choice (kunci jawaban)'
                        : choice,
                  ),
                if (q.status == 'draf' && matches(q))
                  OutlinedButton(
                    onPressed: () async {
                      await apiAction(
                        context,
                        () => AdminApi.questionStatus(q.id, 'disetujui'),
                      );
                      if (context.mounted) refresh(() {});
                    },
                    child: const Text('Setujui soal'),
                  ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Tutup'),
            ),
          ],
        );
      },
    ),
  );

  @override
  Widget build(BuildContext context) {
    final store = TeacherDemoStore.instance;
    final materials = store.materials
        .where(
          (item) =>
              item.title.toLowerCase().contains(_query) &&
              (_aspect == 'Semua aspek' ||
                  aspectLabel(item.aspect) == _aspect) &&
              (_level == null || item.level == _level) &&
              (_status == 'Semua status' || item.status == _status),
        )
        .toList();
    return ListView(
      padding: ReferenceDesign.pagePadding,
      children: [
        const ReferenceEyebrow('Bank materi', teacher: true),
        const SizedBox(height: 7),
        const Text(
          'Perpustakaan pembelajaran',
          style: TextStyle(fontSize: 30, height: 1.2, letterSpacing: -1.1),
        ),
        const SizedBox(height: 7),
        Text(
          'Materi terarah untuk empat aspek membaca',
          style: TextStyle(
            fontSize: 13,
            color: ThemePalette.of(context)
                .resolve(ReferenceDesign.teacherBody),
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () =>
                    Navigator.pushNamed(context, '/guru/materi/generator'),
                icon: const Icon(Icons.auto_awesome_outlined, size: 17),
                label: const Text('Buat dengan AI'),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 48),
                  foregroundColor: ThemePalette.of(context)
                      .resolve(ReferenceDesign.teacher),
                  side: BorderSide(
                    color: ThemePalette.of(context)
                        .stroke(ReferenceDesign.teacher),
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  textStyle: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: FilledButton.icon(
                onPressed: () =>
                    Navigator.pushNamed(context, '/guru/materi/tambah'),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('Materi baru'),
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
                  textStyle: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _searchController,
          decoration: const InputDecoration(
            hintText: 'Cari judul atau isi materi',
            prefixIcon: Icon(Icons.search, size: 20),
          ),
          onChanged: (value) =>
              setState(() => _query = value.trim().toLowerCase()),
        ),
        const SizedBox(height: 8),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final option in [
                ('Semua aspek', 'Semua'),
                ('Huruf', 'Huruf'),
                ('Suku kata', 'Suku kata'),
                ('Kata', 'Kata'),
                ('Kalimat sederhana', 'Kalimat'),
              ])
                Padding(
                  padding: const EdgeInsets.only(right: 22),
                  child: InkWell(
                    onTap: () => setState(() => _aspect = option.$1),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 11),
                      decoration: BoxDecoration(
                        border: Border(
                          bottom: BorderSide(
                            color: _aspect == option.$1
                                ? ThemePalette.of(context)
                                      .resolve(ReferenceDesign.teacher)
                                : Colors.transparent,
                            width: 2.5,
                          ),
                        ),
                      ),
                      child: Text(
                        option.$2,
                        style: TextStyle(
                          fontSize: 13.5,
                          color: _aspect == option.$1
                              ? ThemePalette.of(context)
                                    .resolve(ReferenceDesign.teacher)
                              : ThemePalette.of(context)
                                    .resolve(ReferenceDesign.teacherBody),
                          fontWeight: _aspect == option.$1
                              ? FontWeight.w700
                              : FontWeight.w400,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (materials.isEmpty)
          const EmptyState(
            message: 'Belum ada materi untuk filter ini.',
            icon: Icons.menu_book_outlined,
          )
        else
          Container(
            decoration: BoxDecoration(
              color: ThemePalette.of(context)
                  .fill(ThemePalette.of(context).surface),
              border: Border.all(
                color: ThemePalette.of(context)
                    .stroke(ReferenceDesign.teacherHairline),
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                for (final item in materials)
                  ReferenceLearningTile(
                    teacher: true,
                    title: item.title,
                    eyebrow:
                        '${aspectLabel(item.aspect)} · Tingkat ${item.level}',
                    subtitle:
                        '${store.questions.where((q) => q.materialId == item.id && q.usage != 'diagnostik').length} '
                        'soal terkait',
                    glyph: item.aspect == 'huruf' || item.aspect == 'kalimat'
                        ? 'Aa'
                        : item.aspect == 'kata'
                        ? 'tas'
                        : item.id == 2
                        ? 'ka'
                        : 'ba',
                    tint: item.aspect == 'huruf'
                        ? ThemePalette.of(context).sunshine
                        : ThemePalette.of(context)
                              .resolve(ReferenceDesign.teacherTile),
                    onTap: () => _showMaterial(item),
                    trailing: PopupMenuButton<String>(
                      tooltip: 'Aksi materi',
                      icon: Icon(
                        Icons.arrow_forward,
                        size: 19,
                        color: ThemePalette.of(context)
                            .resolve(ReferenceDesign.teacher),
                      ),
                      onSelected: (value) {
                        if (value == 'edit') {
                          Navigator.pushNamed(
                            context,
                            '/guru/materi/tambah',
                            arguments: item.id,
                          );
                        } else {
                          apiAction(
                            context,
                            () => AdminApi.materialStatus(
                              item.id,
                              item.status == 'aktif' ? 'arsip' : 'aktif',
                            ),
                          );
                        }
                      },
                      itemBuilder: (_) => [
                        const PopupMenuItem(value: 'edit', child: Text('Ubah')),
                        PopupMenuItem(
                          value: 'status',
                          child: Text(
                            item.status == 'aktif' ? 'Arsipkan' : 'Aktifkan',
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ExpansionTile(
          title: const Text(
            'Cari dan kelola materi',
            style: TextStyle(fontSize: 12),
          ),
          children: [
            _FilterBar(
              aspect: _aspect,
              level: _level,
              status: _status,
              onQueryChanged: (value) =>
                  setState(() => _query = value.toLowerCase()),
              onAspectChanged: (value) =>
                  setState(() => _aspect = value ?? 'Semua aspek'),
              onLevelChanged: (value) => setState(() => _level = value),
              onStatusChanged: (value) =>
                  setState(() => _status = value ?? 'Semua status'),
            ),
            const SizedBox(height: AppTokens.space20),
            if (materials.isEmpty)
              TeacherPanel(
                child: EmptyState(
                  message: 'Belum ada materi untuk filter ini.',
                  icon: Icons.menu_book_outlined,
                ),
              )
            else
              Container(
                decoration: BoxDecoration(
                  color: ThemePalette.of(context)
                      .fill(ThemePalette.of(context).surface),
                  border: Border.all(
                    color: ThemePalette.of(context)
                        .stroke(ReferenceDesign.teacherHairline),
                  ),
                  borderRadius: BorderRadius.circular(AppTokens.radiusXLarge),
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    const _MaterialTableHeader(),
                    for (var index = 0; index < materials.length; index++)
                      _MaterialCard(
                        item: materials[index],
                        showDivider: index < materials.length - 1,
                        onEdit: () => Navigator.pushNamed(
                          context,
                          '/guru/materi/tambah',
                          arguments: materials[index].id,
                        ),
                        onStatusToggle: () => apiAction(
                          context,
                          () => AdminApi.materialStatus(
                            materials[index].id,
                            materials[index].status == 'aktif'
                                ? 'arsip'
                                : 'aktif',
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

class _FilterBar extends StatelessWidget {
  const _FilterBar({
    required this.aspect,
    required this.level,
    required this.status,
    required this.onQueryChanged,
    required this.onAspectChanged,
    required this.onLevelChanged,
    required this.onStatusChanged,
  });

  final String aspect;
  final int? level;
  final String status;
  final ValueChanged<String> onQueryChanged;
  final ValueChanged<String?> onAspectChanged;
  final ValueChanged<int?> onLevelChanged;
  final ValueChanged<String?> onStatusChanged;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      TextField(
        decoration: const InputDecoration(
          hintText: 'Cari materi...',
          prefixIcon: Icon(Icons.search_rounded),
        ),
        onChanged: onQueryChanged,
      ),
      const SizedBox(height: AppTokens.space12),
      Wrap(
        spacing: AppTokens.space12,
        runSpacing: AppTokens.space12,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          SizedBox(
            width: 200,
            child: DropdownButtonFormField<String>(
              isExpanded: true,
              initialValue: aspect,
              decoration: InputDecoration(
                labelText: 'Aspek membaca',
                filled: true,
                fillColor: ThemePalette.of(context)
                    .fill(ThemePalette.of(context).surface),
              ),
              items:
                  [
                        'Semua aspek',
                        'Huruf',
                        'Suku kata',
                        'Kata',
                        'Kalimat sederhana',
                      ]
                      .map(
                        (value) =>
                            DropdownMenuItem(value: value, child: Text(value)),
                      )
                      .toList(),
              onChanged: onAspectChanged,
            ),
          ),
          SizedBox(
            width: 150,
            child: DropdownButtonFormField<int?>(
              isExpanded: true,
              initialValue: level,
              decoration: InputDecoration(
                labelText: 'Tingkat',
                filled: true,
                fillColor: ThemePalette.of(context)
                    .fill(ThemePalette.of(context).surface),
              ),
              items: [
                const DropdownMenuItem<int?>(
                  value: null,
                  child: Text('Semua tingkat'),
                ),
                for (var i = 1; i <= 3; i++)
                  DropdownMenuItem<int?>(value: i, child: Text('Tingkat $i')),
              ],
              onChanged: onLevelChanged,
            ),
          ),
          SizedBox(
            width: 160,
            child: DropdownButtonFormField<String>(
              isExpanded: true,
              initialValue: status,
              decoration: InputDecoration(
                labelText: 'Status',
                filled: true,
                fillColor: ThemePalette.of(context)
                    .fill(ThemePalette.of(context).surface),
              ),
              items: ['Semua status', 'aktif', 'draf', 'arsip']
                  .map(
                    (value) => DropdownMenuItem(
                      value: value,
                      child: Text(
                        value == 'aktif'
                            ? 'Aktif'
                            : value == 'draf'
                            ? 'Draf'
                            : value == 'arsip'
                            ? 'Arsip'
                            : value,
                      ),
                    ),
                  )
                  .toList(),
              onChanged: onStatusChanged,
            ),
          ),
        ],
      ),
    ],
  );
}

class _MaterialTableHeader extends StatelessWidget {
  const _MaterialTableHeader();

  @override
  Widget build(BuildContext context) => Container(
    color: ThemePalette.of(context).fill(ReferenceDesign.teacherTint),
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
    child: Row(
      children: [
        const Expanded(
          flex: 5,
          child: Text('MATERI', style: _tableHeaderStyle),
        ),
        const Expanded(flex: 2, child: Text('ASPEK', style: _tableHeaderStyle)),
        const Expanded(
          flex: 2,
          child: Text('TINGKAT', style: _tableHeaderStyle),
        ),
        const SizedBox(width: 48),
      ],
    ),
  );
}

const _tableHeaderStyle = TextStyle(
  color: ReferenceDesign.teacherBody,
  fontSize: 9,
  fontWeight: FontWeight.w800,
);

class _MaterialCard extends StatelessWidget {
  const _MaterialCard({
    required this.item,
    required this.onEdit,
    required this.onStatusToggle,
    required this.showDivider,
  });

  final DemoMaterial item;
  final VoidCallback onEdit;
  final VoidCallback onStatusToggle;
  final bool showDivider;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      InkWell(
        onTap: onEdit,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
          child: Row(
            children: [
              Expanded(
                flex: 5,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: ThemePalette.of(context).text,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      item.fromAi
                          ? 'Dibuat dengan AI'
                          : _statusLabel(item.status),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              Expanded(
                flex: 2,
                child: Text(
                  aspectLabel(item.aspect),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
              Expanded(
                flex: 2,
                child: Text(
                  'Tingkat ${item.level}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
              PopupMenuButton<String>(
                tooltip: 'Aksi materi',
                onSelected: (action) {
                  if (action == 'edit') onEdit();
                  if (action == 'status') onStatusToggle();
                  if (action == 'approve') {
                    apiAction(
                      context,
                      () => AdminApi.materialStatus(item.id, 'aktif'),
                    );
                  }
                },
                itemBuilder: (_) => [
                  const PopupMenuItem(value: 'edit', child: Text('Ubah')),
                  PopupMenuItem(
                    value: 'status',
                    child: Text(
                      item.status == 'aktif' ? 'Arsipkan' : 'Aktifkan',
                    ),
                  ),
                  if (item.status == 'draf')
                    const PopupMenuItem(
                      value: 'approve',
                      child: Text('Setujui'),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
      if (showDivider)
        Divider(
          height: 1,
          color: ThemePalette.of(context)
              .resolve(ReferenceDesign.teacherHairline),
        ),
    ],
  );
}

String _statusLabel(String status) => switch (status) {
  'aktif' => 'Aktif',
  'draf' => 'Draf',
  'arsip' => 'Arsip',
  _ => status,
};

class _MaterialSteps extends StatelessWidget {
  const _MaterialSteps();

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            for (final (index, label) in const [
              'Informasi dasar',
              'Isi pembelajaran',
              'Audio & pratinjau',
            ].indexed) ...[
              if (index > 0) const SizedBox(width: 14),
              Text(
                '${(index + 1).toString().padLeft(2, '0')} $label',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: index == 0 ? FontWeight.w700 : FontWeight.w500,
                  color: index == 0
                      ? ThemePalette.of(context)
                            .resolve(ReferenceDesign.teacherDeep)
                      : ThemePalette.of(context)
                            .resolve(ReferenceDesign.teacherBody),
                ),
              ),
            ],
          ],
        ),
      ),
      const SizedBox(height: 10),
      Container(
        height: 1,
        color: ThemePalette.of(context).fill(ReferenceDesign.teacherHairline),
      ),
    ],
  );
}

class MaterialFormPage extends StatefulWidget {
  const MaterialFormPage({this.materialId, super.key});

  final int? materialId;

  @override
  State<MaterialFormPage> createState() => _MaterialFormPageState();
}

class _MaterialFormPageState extends State<MaterialFormPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _content;
  late String _aspect;
  late int _level;

  DemoMaterial? get _material => widget.materialId == null
      ? null
      : TeacherDemoStore.instance.materialById(widget.materialId!);

  @override
  void initState() {
    super.initState();
    final item = _material;
    _title = TextEditingController(text: item?.title ?? '');
    _content = TextEditingController(text: item?.content ?? '');
    _aspect = item?.aspect ?? 'huruf';
    _level = item?.level ?? 1;
  }

  @override
  void dispose() {
    _title.dispose();
    _content.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Form(
      key: _formKey,
      child: ListView(
        padding: ReferenceDesign.pagePadding,
        children: [
          TeacherPageHeading(
            section: 'Ruang penyusunan materi',
            title: _material == null ? 'Materi baru' : 'Ubah materi',
            subtitle:
                'Susun isi, dengarkan audio, lalu periksa tampilan siswa.',
            titleSize: 26,
            onBack: () => Navigator.maybePop(context),
          ),
          const _MaterialSteps(),
          const SizedBox(height: 14),
          TeacherFormSheet(
            footer: Row(
              children: [
                Flexible(
                  child: OutlinedButton(
                    key: const ValueKey('save-material-draft'),
                    onPressed: _save,
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 46),
                      foregroundColor: ThemePalette.of(context)
                          .resolve(ReferenceDesign.teacherDeep),
                      side: BorderSide(
                        color: ThemePalette.of(context)
                            .stroke(ReferenceDesign.teacherHairline),
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      textStyle: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    child: const Text('Simpan draf'),
                  ),
                ),
                const SizedBox(width: 10),
                Flexible(
                  flex: 2,
                  child: FilledButton.icon(
                    key: const ValueKey('save-material'),
                    onPressed: _preview,
                    icon: const Icon(Icons.check_rounded, size: 18),
                    label: const Text(
                      'Simpan & pratinjau',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    style: FilledButton.styleFrom(
                      foregroundColor: ThemePalette.of(context).dark
                          ? ThemePalette.of(context).background
                          : null,
                      minimumSize: const Size(0, 46),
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
            children: [
              const ReferenceFieldLabel('Judul materi', compact: true),
              TextFormField(
                controller: _title,
                decoration: const InputDecoration(
                  hintText: 'Tulis judul yang jelas',
                ),
                validator: (value) => value == null || value.trim().length < 3
                    ? 'Judul minimal 3 karakter.'
                    : null,
              ),
              const ReferenceFieldLabel('Aspek', compact: true),
              DropdownButtonFormField<String>(
                isExpanded: true,
                initialValue: _aspect,
                items: const [
                  DropdownMenuItem(value: 'huruf', child: Text('Huruf')),
                  DropdownMenuItem(
                    value: 'suku_kata',
                    child: Text('Suku kata'),
                  ),
                  DropdownMenuItem(value: 'kata', child: Text('Kata')),
                  DropdownMenuItem(
                    value: 'kalimat',
                    child: Text('Kalimat sederhana'),
                  ),
                ],
                onChanged: (value) =>
                    setState(() => _aspect = value ?? _aspect),
              ),
              const ReferenceFieldLabel('Tingkat', compact: true),
              DropdownButtonFormField<int>(
                isExpanded: true,
                initialValue: _level,
                items: [
                  for (var i = 1; i <= 3; i++)
                    DropdownMenuItem(value: i, child: Text('Tingkat $i')),
                ],
                onChanged: (value) => setState(() => _level = value ?? _level),
              ),
              const ReferenceFieldLabel('Konten pembelajaran', compact: true),
              TextFormField(
                controller: _content,
                minLines: 8,
                maxLines: 16,
                decoration: const InputDecoration(
                  hintText: 'Tulis konten bacaan di sini…',
                ),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Konten materi perlu diisi.'
                    : null,
              ),
              Text(
                'Gunakan bahasa sederhana dan contoh yang dekat dengan siswa.',
                style: TextStyle(
                  fontSize: 11.5,
                  height: 1.45,
                  color: ThemePalette.of(context)
                      .resolve(ReferenceDesign.teacherBody),
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  );

  Future<void> _preview() async {
    if (!_formKey.currentState!.validate()) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Pratinjau materi'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _title.text.trim(),
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 4),
            Text(
              '${aspectLabel(_aspect)} · Tingkat $_level',
              style: TextStyle(
                fontSize: 12.5,
                color: ThemePalette.of(context)
                    .resolve(ReferenceDesign.teacherBody),
              ),
            ),
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              constraints: const BoxConstraints(maxHeight: 220),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: ThemePalette.of(context)
                    .fill(ReferenceDesign.teacherTint),
                borderRadius: BorderRadius.circular(10),
              ),
              child: SingleChildScrollView(
                child: Text(
                  _content.text.trim(),
                  style: const TextStyle(fontSize: 13.5, height: 1.5),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Tutup'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Simpan materi'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) await _save();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final saved = await apiAction(
      context,
      () => AdminApi.saveMaterial(
        id: widget.materialId,
        title: _title.text.trim(),
        aspect: _aspect,
        level: _level,
        content: _content.text.trim(),
      ),
    );
    if (!saved || !mounted) return;
    Navigator.pop(context);
  }
}

class MaterialGeneratorPage extends StatefulWidget {
  const MaterialGeneratorPage({super.key});

  @override
  State<MaterialGeneratorPage> createState() => _MaterialGeneratorPageState();
}

class _MaterialGeneratorPageState extends State<MaterialGeneratorPage> {
  final _theme = TextEditingController();
  String _aspect = 'suku_kata';
  int _level = 1;
  bool _generating = false;

  @override
  void dispose() {
    _theme.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final drafts = TeacherDemoStore.instance.materials
        .where((item) => item.fromAi && item.status == 'draf')
        .toList();
    return Scaffold(
      body: ListView(
        padding: const EdgeInsets.all(AppTokens.space20),
        children: [
          TeacherPageHeading(
            title: 'Buat draf materi',
            subtitle: LearningSession.enabled
                ? 'Draf dari layanan AI server perlu ditinjau Guru.'
                : 'Generator demo lokal.',
          ),
          TeacherPanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                DropdownButtonFormField<String>(
                  isExpanded: true,
                  initialValue: _aspect,
                  decoration: const InputDecoration(
                    labelText: 'Aspek membaca',
                    prefixIcon: Icon(Icons.category_outlined),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'huruf', child: Text('Huruf')),
                    DropdownMenuItem(
                      value: 'suku_kata',
                      child: Text('Suku kata'),
                    ),
                    DropdownMenuItem(value: 'kata', child: Text('Kata')),
                    DropdownMenuItem(
                      value: 'kalimat',
                      child: Text('Kalimat sederhana'),
                    ),
                  ],
                  onChanged: (value) =>
                      setState(() => _aspect = value ?? _aspect),
                ),
                const SizedBox(height: AppTokens.space20),
                DropdownButtonFormField<int>(
                  isExpanded: true,
                  initialValue: _level,
                  decoration: const InputDecoration(
                    labelText: 'Tingkat',
                    prefixIcon: Icon(Icons.trending_up_rounded),
                  ),
                  items: [
                    for (var i = 1; i <= 3; i++)
                      DropdownMenuItem(value: i, child: Text('Tingkat $i')),
                  ],
                  onChanged: (value) =>
                      setState(() => _level = value ?? _level),
                ),
                const SizedBox(height: AppTokens.space20),
                TextField(
                  controller: _theme,
                  decoration: const InputDecoration(
                    labelText: 'Tema materi (contoh: hewan)',
                    prefixIcon: Icon(Icons.topic_outlined),
                  ),
                ),
                const SizedBox(height: AppTokens.space24),
                BacaButton(
                  label: _generating ? 'Menyiapkan draf…' : 'Buat draf',
                  icon: Icons.auto_awesome_rounded,
                  onPressed: _generating ? null : _generate,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppTokens.space20),
          TeacherPanel(
            color: ThemePalette.of(context).sky,
            child: Row(
              children: [
                Icon(
                  Icons.info_outline_rounded,
                  color: ThemePalette.of(context).secondary,
                  size: 22,
                ),
                const SizedBox(width: AppTokens.space12),
                Expanded(
                  child: Text(
                    'AI dapat salah. Tinjau dan ubah setiap draf sebelum menyetujuinya.',
                    style: Theme.of(context).textTheme.bodyMedium
                        ?.copyWith(color: ThemePalette.of(context).text),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppTokens.space24),
          Text(
            'Draf untuk ditinjau (${drafts.length})',
            style: Theme.of(context).textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: AppTokens.space16),
          if (drafts.isEmpty)
            TeacherPanel(
              child: EmptyState(
                message: 'Belum ada draf. Isi tema lalu buat draf.',
                icon: Icons.auto_awesome_outlined,
              ),
            )
          else
            for (final item in drafts) _DraftCard(item: item),
        ],
      ),
    );
  }

  Future<void> _generate() async {
    if (LearningSession.enabled) {
      await apiAction(
        context,
        () => AdminApi.generate('materi', {
          'aspek': _aspect,
          'tingkat': _level,
          'tema': _theme.text.trim(),
          'jumlah': 1,
        }),
      );
      return;
    }

    setState(() => _generating = true);
    await Future<void>.delayed(const Duration(milliseconds: 450));
    if (!mounted) return;
    final theme = _theme.text.trim().isEmpty
        ? 'kegiatan sehari-hari'
        : _theme.text.trim();
    apiAction(
      context,
      () => AdminApi.saveMaterial(
        title: '${aspectLabel(_aspect)} bertema $theme',
        aspect: _aspect,
        level: _level,
        content: _aspect == 'suku_kata'
            ? 'ba bi bu be bo • ca ci cu ce co'
            : 'Materi contoh tentang $theme.',
        fromAi: true,
      ),
    );
    setState(() => _generating = false);
  }
}

class _DraftCard extends StatelessWidget {
  const _DraftCard({required this.item});

  final DemoMaterial item;

  @override
  Widget build(BuildContext context) => Card(
    margin: const EdgeInsets.only(bottom: AppTokens.space12),
    child: Padding(
      padding: const EdgeInsets.all(AppTokens.space20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      style: Theme.of(context).textTheme.titleLarge
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: AppTokens.space4),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppTokens.space10,
                        vertical: AppTokens.space4,
                      ),
                      decoration: BoxDecoration(
                        color: ThemePalette.of(context)
                            .fill(ThemePalette.of(context).accent)
                            .withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(
                          AppTokens.radiusRound,
                        ),
                      ),
                      child: Text(
                        'Draf dari AI',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: ThemePalette.of(context).accent,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              StatusBadge(label: 'Draf', variant: StatusVariant.pending),
            ],
          ),
          const SizedBox(height: AppTokens.space12),
          Text(
            item.content,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(height: 1.5),
          ),
          const SizedBox(height: AppTokens.space16),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: () => apiAction(
                    context,
                    () => AdminApi.materialStatus(item.id, 'aktif'),
                  ),
                  icon: const Icon(Icons.check_rounded),
                  label: const Text('Setujui'),
                  style: FilledButton.styleFrom(
                    backgroundColor: ThemePalette.of(context)
                        .actionFill(ThemePalette.of(context).success),
                    foregroundColor: ThemePalette.of(context).onPrimaryAction,
                    padding: const EdgeInsets.symmetric(
                      vertical: AppTokens.space14,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: AppTokens.space12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => apiAction(
                    context,
                    () => AdminApi.materialStatus(item.id, 'arsip'),
                  ),
                  icon: const Icon(Icons.close_rounded),
                  label: const Text('Tolak'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: ThemePalette.of(context).error,
                    padding: const EdgeInsets.symmetric(
                      vertical: AppTokens.space14,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}
