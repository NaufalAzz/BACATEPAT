import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:video_player/video_player.dart';

import '../../app/learning_route_observer.dart';
import '../../core/api/learning_session.dart';
import '../../core/api/public_question_data.dart';
import '../../core/audio/audio_focus.dart';
import '../../core/audio/audio_preferences.dart';
import '../../core/feedback/feedback_manager.dart';
import '../../core/components/audio_settings_button.dart';
import '../../core/components/theme_toggle.dart';
import '../student/learning_narration_button.dart';
import '../student/adaptive_learning_card.dart';
import 'youtube_url.dart';
import 'youtube_embed_native.dart'
    if (dart.library.js_interop) 'youtube_embed_web.dart';
import 'private_document_native.dart'
    if (dart.library.js_interop) 'private_document_web.dart';
import 'material_animation.dart';
import '../teacher/teacher_demo_store.dart';
import '../student/student_demo_store.dart';

const libraryAspects = {
  'huruf': 'Huruf',
  'suku_kata': 'Suku Kata',
  'kata': 'Kata',
  'kalimat': 'Kalimat',
};
Map<String, int> materialPathProgress(
  List<Map<String, dynamic>> path, {
  String aspect = '',
  int? level,
}) {
  final rows = path
      .where(
        (m) =>
            (aspect.isEmpty || m['aspect_code'] == aspect) &&
            (level == null || m['level'] == level),
      )
      .toList();
  return {
    'completed': rows.where((m) => m['completed_at'] != null).length,
    'total': rows.length,
  };
}

Map<String, dynamic>? nextMaterialInPath(
  List<Map<String, dynamic>> path,
  int currentId, {
  String aspect = '',
}) {
  final rows = path
      .where((m) => aspect.isEmpty || m['aspect_code'] == aspect)
      .toList();
  final index = rows.indexWhere((m) => m['id'] == currentId);
  final rotated = [...rows.skip(index + 1), ...rows.take(index + 1)];
  for (final m in rotated) {
    if (m['completed_at'] == null) return m;
  }
  return null;
}

bool readingCompletionEligible(
  bool engaged,
  bool reachedEnd,
  Duration elapsed,
) => engaged && reachedEnd && elapsed >= const Duration(seconds: 12);
List<Map<String, dynamic>> materialBlocks(Map<String, dynamic> material) {
  final raw = material['content_blocks'];
  return raw == null
      ? [
          {'jenis': 'text', 'teks': material['content'] ?? ''},
        ]
      : List<Map<String, dynamic>>.from(
          raw is String ? jsonDecode(raw) as List : raw as List,
        );
}

String materialWorkedExample(List<Map<String, dynamic>> blocks) {
  for (final block in blocks) {
    if (block['jenis'] != 'text') continue;
    final text = '${block['teks'] ?? ''}',
        heading = '${block['keterangan'] ?? ''}';
    if (RegExp(
          r'contoh|pola|bandingkan',
          caseSensitive: false,
        ).hasMatch(heading) ||
        text.startsWith('Contoh dan pembahasan\n'))
      return text.replaceFirst(RegExp(r'^Contoh dan pembahasan\s*\n'), '');
  }
  return '';
}

class MaterialLibraryPage extends StatefulWidget {
  const MaterialLibraryPage({super.key, this.teacher = false});
  final bool teacher;
  @override
  State<MaterialLibraryPage> createState() => _LibraryState();
}

class _LibraryState extends State<MaterialLibraryPage> {
  final query = TextEditingController();
  String aspect = '', error = '', status = '', order = 'terbaru';
  int page = 1, serial = 0, total = 0;
  bool busy = true, more = false, compact = false;
  int? level, classId;
  final collapsedLevels = <int>{};
  final categoryCounts = <String, int>{};
  List<Map<String, dynamic>> items = [], path = [];
  int? adaptiveMaterialId;
  @override
  void initState() {
    super.initState();
    unawaited(load());
    if (!widget.teacher) {
      unawaited(_restoreView());
      unawaited(_loadAdaptive());
    }
  }

  Future<void> _loadAdaptive() async {
    if (!LearningSession.enabled) return;
    try {
      final response = await LearningSession.api.request('siswa/adaptif');
      final recommendation = response['data']?['recommendation'];
      if (mounted)
        setState(
          () => adaptiveMaterialId =
              (recommendation is Map && recommendation['material_id'] is num)
              ? (recommendation['material_id'] as num).toInt()
              : null,
        );
    } catch (_) {}
  }

  Future<void> _restoreView() async {
    try {
      final value = await const FlutterSecureStorage().read(
        key: 'bacatepat.material-view',
      );
      if (mounted && value != null) setState(() => compact = value == 'list');
    } catch (_) {}
  }

  Future<void> _saveView(bool list) async {
    try {
      await const FlutterSecureStorage().write(
        key: 'bacatepat.material-view',
        value: list ? 'list' : 'path',
      );
    } catch (_) {}
  }

  void _toggleView() {
    setState(() => compact = !compact);
    if (!widget.teacher) unawaited(_saveView(compact));
  }

  @override
  void dispose() {
    serial++;
    query.dispose();
    super.dispose();
  }

  Future<void> load() async {
    final ticket = ++serial;
    setState(() {
      busy = true;
      error = '';
    });
    try {
      final params = Uri(
        queryParameters: {
          'page': '$page',
          if (query.text.trim().isNotEmpty) 'q': query.text.trim(),
          if (aspect.isNotEmpty) 'aspek': aspect,
          if (widget.teacher && status.isNotEmpty) 'status': status,
          if (widget.teacher && level != null) 'tingkat': '$level',
          if (widget.teacher && classId != null) 'kelas_id': '$classId',
          if (widget.teacher) 'urut': order,
        },
      ).query;
      final data = await LearningSession.api.request(
        '${widget.teacher ? 'guru' : 'siswa'}/materi?$params',
      );
      if (!mounted || ticket != serial) return;
      setState(() {
        items = List<Map<String, dynamic>>.from(data['data'] as List);
        if (!widget.teacher) {
          path = List<Map<String, dynamic>>.from(data['path'] as List? ?? []);
          for (final code in libraryAspects.keys) {
            categoryCounts[code] = path
                .where((m) => m['aspect_code'] == code)
                .length;
          }
        }
        more = data['next_page_url'] != null;
        total = (data['total'] as num?)?.toInt() ?? items.length;
      });
    } catch (e) {
      if (mounted && ticket == serial)
        setState(
          () =>
              error = studentRequestMessage(e, action: 'memuat daftar materi'),
        );
    } finally {
      if (mounted && ticket == serial) setState(() => busy = false);
    }
  }

  void _selectAspect(String value) {
    aspect = value;
    page = 1;
    load();
  }

  Widget _categoryTile(BuildContext context, String code, String label) {
    final scheme = Theme.of(context).colorScheme;
    final index = libraryAspects.keys.toList().indexOf(code);
    final fills = [
      scheme.primaryContainer,
      scheme.secondaryContainer,
      scheme.tertiaryContainer,
      scheme.surfaceContainerHighest,
    ];
    final inks = [
      scheme.onPrimaryContainer,
      scheme.onSecondaryContainer,
      scheme.onTertiaryContainer,
      scheme.onSurface,
    ];
    final symbols = [
      Icons.abc_rounded,
      Icons.view_week_outlined,
      Icons.menu_book_outlined,
      Icons.format_quote_rounded,
    ];
    final count = categoryCounts[code];
    const shape = BorderRadius.only(
      topLeft: Radius.circular(10),
      topRight: Radius.circular(25),
      bottomLeft: Radius.circular(10),
      bottomRight: Radius.circular(10),
    );
    return Semantics(
      button: true,
      selected: aspect == code,
      label:
          '$label, ${count == null ? 'jumlah belum tersedia' : '$count materi'}',
      child: Material(
        color: fills[index],
        shape: RoundedRectangleBorder(
          borderRadius: shape,
          side: BorderSide(
            color: aspect == code ? scheme.primary : Colors.transparent,
            width: 2,
          ),
        ),
        child: InkWell(
          borderRadius: shape,
          onTap: () => _selectAspect(code),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                SizedBox.square(
                  dimension: 34,
                  child: Icon(symbols[index], size: 29, color: inks[index]),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: inks[index],
                        ),
                      ),
                      Text(
                        count == null ? 'Memuat jumlah…' : '$count materi',
                        style: TextStyle(fontSize: 12, color: inks[index]),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _materialTile(Map<String, dynamic> m) {
    final code = '${m['aspect_code']}', completed = m['completed_at'] != null;
    final label = libraryAspects[code] ?? code;
    return Card(
      margin: EdgeInsets.zero,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () =>
            Navigator.push(
              context,
              MaterialPageRoute<void>(
                builder: (_) => MaterialReadingPage(
                  id: m['id'] as int,
                  teacher: widget.teacher,
                ),
              ),
            ).then((_) {
              if (mounted) load();
            }),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 56,
                height: 56,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primaryContainer,
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(8),
                    topRight: Radius.circular(20),
                    bottomLeft: Radius.circular(8),
                    bottomRight: Radius.circular(8),
                  ),
                ),
                child: Text(
                  const {
                        'huruf': 'Aa',
                        'suku_kata': 'ba',
                        'kata': 'buku',
                        'kalimat': 'Ayo',
                      }[code] ??
                      'Aa',
                  style: TextStyle(
                    fontSize: code == 'kata' ? 17 : 23,
                    fontWeight: FontWeight.w800,
                    color: Theme.of(context).colorScheme.onPrimaryContainer,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${m['title']}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '$label · Tingkat ${m['level']}${widget.teacher
                          ? ' · ${const {'active': 'Aktif', 'draft': 'Draf', 'archived': 'Arsip'}[m['status']] ?? m['status']}'
                          : completed
                          ? ' · Sudah dipelajari'
                          : ''}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              Icon(
                completed && !widget.teacher
                    ? Icons.check_circle_outline
                    : Icons.chevron_right_rounded,
              ),
            ],
          ),
        ),
      ),
    );
  }

  bool _practiced(Map<String, dynamic> m) => StudentDemoStore
      .instance
      .practiceHistory
      .any((attempt) => attempt.materialId == m['id']);
  bool _recommended(Map<String, dynamic> m) =>
      adaptiveMaterialId != null &&
          path.any(
            (item) =>
                item['id'] == adaptiveMaterialId &&
                (aspect.isEmpty || item['aspect_code'] == aspect),
          )
      ? adaptiveMaterialId == m['id']
      : nextMaterialInPath(path, 0, aspect: aspect)?['id'] == m['id'];
  void _openStudentMaterial(Map<String, dynamic> m) =>
      Navigator.push(
        context,
        MaterialPageRoute<void>(
          builder: (_) =>
              MaterialReadingPage(id: m['id'] as int, aspect: aspect),
        ),
      ).then((_) {
        if (mounted) {
          load();
          unawaited(_loadAdaptive());
        }
      });
  Widget _studentCard(Map<String, dynamic> m, {bool catalog = false}) {
    final scheme = Theme.of(context).colorScheme,
        completed = m['completed_at'] != null,
        practiced = _practiced(m),
        code = '${m['aspect_code']}';
    final description = '${m['description'] ?? ''}'.trim();
    final label = completed
        ? 'Sudah dipelajari'
        : practiced
        ? 'Pernah dilatih'
        : null;
    final next = completed && !catalog
        ? nextMaterialInPath(path, m['id'] as int, aspect: aspect)
        : null;
    final action = completed
        ? (catalog
              ? 'Pelajari lagi'
              : next == null
              ? 'Coba latihan'
              : 'Materi selanjutnya')
        : practiced
        ? 'Buka materi'
        : 'Mulai belajar';
    final minutes = (m['estimated_minutes'] as num?)?.toInt();
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(9),
          topRight: Radius.circular(20),
          bottomLeft: Radius.circular(9),
          bottomRight: Radius.circular(9),
        ),
        side: BorderSide(
          color: !catalog && _recommended(m)
              ? scheme.primary
              : scheme.outlineVariant,
        ),
      ),
      child: InkWell(
        onTap: () => _openStudentMaterial(m),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: catalog ? 12 : 15,
            vertical: catalog ? 11 : 15,
          ),
          child: Builder(
            builder: (context) {
              final narrow = MediaQuery.sizeOf(context).width < 700;
              final thumb = Container(
                width: catalog ? 44 : 52,
                height: catalog ? 44 : 52,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: scheme.primaryContainer,
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(9),
                    topRight: Radius.circular(20),
                    bottomLeft: Radius.circular(9),
                    bottomRight: Radius.circular(9),
                  ),
                ),
                child: Text(
                  const {
                        'huruf': 'Aa',
                        'suku_kata': 'ba',
                        'kata': 'buku',
                        'kalimat': 'Ayo',
                      }[code] ??
                      'Aa',
                  style: TextStyle(
                    fontSize: code == 'kata' || code == 'kalimat' ? 15 : 21,
                    fontWeight: FontWeight.w800,
                    color: scheme.onPrimaryContainer,
                  ),
                ),
              );
              final copy = Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${m['title']}',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  if (description.isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Text(
                      description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                  const SizedBox(height: 5),
                  Text(
                    '${libraryAspects[code] ?? 'Materi'} · Tingkat ${m['level'] ?? 1}${minutes != null ? ' · $minutes menit' : ''}',
                    style: Theme.of(context).textTheme.labelSmall
                        ?.copyWith(color: scheme.onSurfaceVariant),
                  ),
                ],
              );
              final state = label == null
                  ? const SizedBox.shrink()
                  : Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: completed
                            ? scheme.primaryContainer
                            : scheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: completed
                              ? scheme.primary
                              : scheme.outlineVariant,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            completed
                                ? Icons.check_rounded
                                : Icons.track_changes_rounded,
                            size: 15,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            label,
                            style: Theme.of(context).textTheme.labelSmall,
                          ),
                        ],
                      ),
                    );
              final actionLabel = InkWell(
                onTap: () {
                  if (next != null) {
                    _openStudentMaterial(next);
                  } else if (completed && !catalog) {
                    Navigator.pushNamed(context, '/siswa/latihan');
                  } else {
                    _openStudentMaterial(m);
                  }
                },
                borderRadius: BorderRadius.circular(17),
                child: Container(
                  constraints: const BoxConstraints(minHeight: 44),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: scheme.primary,
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(9),
                      topRight: Radius.circular(17),
                      bottomLeft: Radius.circular(9),
                      bottomRight: Radius.circular(9),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        action,
                        style: Theme.of(context).textTheme.labelMedium
                            ?.copyWith(
                              color: scheme.onPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                      const SizedBox(width: 5),
                      Icon(
                        Icons.arrow_forward_rounded,
                        size: 17,
                        color: scheme.onPrimary,
                      ),
                    ],
                  ),
                ),
              );
              if (narrow)
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        thumb,
                        const SizedBox(width: 10),
                        Expanded(child: copy),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 9,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [if (label != null) state, actionLabel],
                    ),
                  ],
                );
              return Row(
                children: [
                  thumb,
                  const SizedBox(width: 13),
                  Expanded(child: copy),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (label != null) ...[state, const SizedBox(height: 7)],
                      actionLabel,
                    ],
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _studentLevel(int level, List<Map<String, dynamic>> rows) {
    final scheme = Theme.of(context).colorScheme,
        stat = materialPathProgress(path, aspect: aspect, level: level),
        completed = stat['completed']!,
        count = stat['total']!,
        open = !collapsedLevels.contains(level);
    final heading = const {1: 'Dasar', 2: 'Menengah', 3: 'Lanjutan'}[level]!;
    final description = const {
      1: 'Mulai dari bentuk dan bunyi yang paling dasar.',
      2: 'Gabungkan yang sudah kamu kenal untuk membaca lebih lancar.',
      3: 'Baca dan pahami materi yang lebih panjang.',
    }[level]!;
    return Padding(
      padding: const EdgeInsets.only(top: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Material(
            color: scheme.primaryContainer,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(10),
              topRight: Radius.circular(23),
              bottomLeft: Radius.circular(10),
              bottomRight: Radius.circular(10),
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: () => setState(() {
                if (open) {
                  collapsedLevels.add(level);
                } else {
                  collapsedLevels.remove(level);
                }
              }),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Tingkat $level · $heading',
                            style: Theme.of(context).textTheme.titleLarge
                                ?.copyWith(color: scheme.onPrimaryContainer),
                          ),
                        ),
                        Icon(
                          open ? Icons.expand_less : Icons.expand_more,
                          color: scheme.onPrimaryContainer,
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '$completed dari $count materi selesai pada tingkat ini',
                      style: Theme.of(context).textTheme.bodySmall
                          ?.copyWith(color: scheme.onPrimaryContainer),
                    ),
                    const SizedBox(height: 9),
                    LinearProgressIndicator(
                      value: count == 0 ? 0 : completed / count,
                      minHeight: 6,
                      borderRadius: BorderRadius.circular(6),
                      semanticsLabel:
                          'Tingkat $level, $completed dari $count materi selesai',
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (open) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 12, 8, 7),
              child: Text(
                description,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
            for (var i = 0; i < rows.length; i++)
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(
                      width: 42,
                      child: Column(
                        children: [
                          Expanded(
                            child: Container(
                              width: 2,
                              color: i == 0
                                  ? Colors.transparent
                                  : scheme.outlineVariant,
                            ),
                          ),
                          Container(
                            width: 33,
                            height: 33,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: rows[i]['completed_at'] != null
                                  ? scheme.primary
                                  : scheme.surface,
                              border: Border.all(
                                color:
                                    rows[i]['completed_at'] != null ||
                                        _recommended(rows[i]) ||
                                        _practiced(rows[i])
                                    ? scheme.primary
                                    : scheme.outline,
                                width: 2,
                              ),
                            ),
                            child: rows[i]['completed_at'] != null
                                ? Icon(
                                    Icons.check_rounded,
                                    size: 18,
                                    color: scheme.onPrimary,
                                  )
                                : _practiced(rows[i])
                                ? Icon(
                                    Icons.track_changes_rounded,
                                    size: 17,
                                    color: scheme.primary,
                                  )
                                : Text(
                                    '${i + 1}',
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelMedium,
                                  ),
                          ),
                          Expanded(
                            child: Container(
                              width: 2,
                              color: i == rows.length - 1
                                  ? Colors.transparent
                                  : scheme.outlineVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 5),
                        child: _studentCard(rows[i]),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final recent = StudentDemoStore.instance.practiceHistory;
    Map<String, dynamic>? continueItem;
    if (!widget.teacher && page == 1 && query.text.isEmpty && aspect.isEmpty) {
      for (final attempt in recent) {
        for (final item in items) {
          if (item['id'] == attempt.materialId) {
            continueItem = item;
            break;
          }
        }
        if (continueItem != null) break;
      }
    }
    return LayoutBuilder(
      builder: (context, constraints) => ListView(
        padding: EdgeInsets.symmetric(
          horizontal: constraints.maxWidth < 500 ? 16 : 24,
          vertical: 20,
        ),
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.teacher
                          ? 'Perpustakaan konten'
                          : 'Baca dan temukan',
                      style: Theme.of(context).textTheme.labelLarge
                          ?.copyWith(color: colors.primary),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      widget.teacher ? 'Materi Pembelajaran' : 'Materi Belajar',
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                  ],
                ),
              ),
              if (widget.teacher)
                FilledButton.icon(
                  onPressed: () =>
                      Navigator.pushNamed(context, '/guru/materi/tambah').then((
                        _,
                      ) {
                        if (mounted) load();
                      }),
                  icon: const Icon(Icons.add),
                  label: const Text('Materi baru'),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            widget.teacher
                ? 'Cari dan kelola bacaan menurut aspek dan tingkat.'
                : 'Pilih bacaan yang tersedia untuk kelasmu. Kamu bebas memulai dari tahap mana pun.',
          ),
          if (!widget.teacher) const AdaptiveLearningCard(compact: true),
          if (continueItem != null) ...[
            const SizedBox(height: 16),
            Card(
              child: ListTile(
                title: Text('Terakhir dilatih · ${continueItem['title']}'),
                subtitle: const Text('Buka kembali bacaan ini'),
                trailing: const Icon(Icons.arrow_forward_rounded),
                onTap: () =>
                    Navigator.push(
                      context,
                      MaterialPageRoute<void>(
                        builder: (_) =>
                            MaterialReadingPage(id: continueItem!['id'] as int),
                      ),
                    ).then((_) {
                      if (mounted) load();
                    }),
              ),
            ),
          ],
          if (widget.teacher) ...[
            const SizedBox(height: 14),
            Wrap(
              spacing: 18,
              runSpacing: 8,
              children: [
                for (final entry in {
                  'Semua': TeacherDemoStore.instance.materials.length,
                  'Aktif': TeacherDemoStore.instance.materials
                      .where((m) => m.status == 'aktif')
                      .length,
                  'Draf': TeacherDemoStore.instance.materials
                      .where((m) => m.status == 'draf')
                      .length,
                  'Arsip': TeacherDemoStore.instance.materials
                      .where((m) => m.status == 'arsip')
                      .length,
                }.entries)
                  Text(
                    '${entry.value} ${entry.key}',
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
              ],
            ),
          ],
          const SizedBox(height: 20),
          TextField(
            controller: query,
            onSubmitted: (_) {
              page = 1;
              load();
            },
            decoration: InputDecoration(
              labelText: 'Cari bacaan',
              suffixIcon: IconButton(
                tooltip: 'Cari materi',
                onPressed: () {
                  page = 1;
                  load();
                },
                icon: const Icon(Icons.search),
              ),
            ),
          ),
          const SizedBox(height: 16),
          if (!widget.teacher) ...[
            Text(
              'Jelajahi aspek',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 10),
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: constraints.maxWidth >= 700 ? 4 : 2,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: constraints.maxWidth < 430
                  ? 1.7
                  : constraints.maxWidth < 700
                  ? 2.1
                  : 2.5,
              children: [
                for (final entry in libraryAspects.entries)
                  _categoryTile(context, entry.key, entry.value),
              ],
            ),
            const SizedBox(height: 10),
            TextButton.icon(
              onPressed: aspect.isEmpty ? null : () => _selectAspect(''),
              icon: const Icon(Icons.view_list_rounded),
              label: const Text('Semua materi'),
            ),
          ] else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final entry in {'': 'Semua', ...libraryAspects}.entries)
                  ChoiceChip(
                    label: Text(entry.value),
                    selected: aspect == entry.key,
                    onSelected: (_) => _selectAspect(entry.key),
                  ),
              ],
            ),
          if (widget.teacher) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 12,
              runSpacing: 8,
              children: [
                DropdownButton<String>(
                  value: status,
                  items: const [
                    DropdownMenuItem(value: '', child: Text('Semua status')),
                    DropdownMenuItem(value: 'aktif', child: Text('Aktif')),
                    DropdownMenuItem(value: 'draft', child: Text('Draf')),
                    DropdownMenuItem(value: 'arsip', child: Text('Arsip')),
                  ],
                  onChanged: (v) {
                    status = v ?? '';
                    page = 1;
                    load();
                  },
                ),
                DropdownButton<int?>(
                  value: level,
                  items: const [
                    DropdownMenuItem(value: null, child: Text('Semua tingkat')),
                    DropdownMenuItem(value: 1, child: Text('Tingkat 1')),
                    DropdownMenuItem(value: 2, child: Text('Tingkat 2')),
                    DropdownMenuItem(value: 3, child: Text('Tingkat 3')),
                  ],
                  onChanged: (v) {
                    level = v;
                    page = 1;
                    load();
                  },
                ),
                DropdownButton<int?>(
                  value: classId,
                  items: [
                    const DropdownMenuItem(
                      value: null,
                      child: Text('Semua kelas'),
                    ),
                    for (final room
                        in TeacherDemoStore.instance.accessibleClasses)
                      DropdownMenuItem(value: room.id, child: Text(room.name)),
                  ],
                  onChanged: (v) {
                    classId = v;
                    page = 1;
                    load();
                  },
                ),
                DropdownButton<String>(
                  value: order,
                  items: const [
                    DropdownMenuItem(value: 'terbaru', child: Text('Terbaru')),
                    DropdownMenuItem(value: 'terlama', child: Text('Terlama')),
                    DropdownMenuItem(
                      value: 'judul_az',
                      child: Text('Judul A–Z'),
                    ),
                    DropdownMenuItem(
                      value: 'judul_za',
                      child: Text('Judul Z–A'),
                    ),
                  ],
                  onChanged: (v) {
                    order = v ?? 'terbaru';
                    page = 1;
                    load();
                  },
                ),
              ],
            ),
          ],
          if (widget.teacher &&
              (aspect.isNotEmpty ||
                  status.isNotEmpty ||
                  level != null ||
                  classId != null ||
                  query.text.isNotEmpty))
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: () {
                  aspect = '';
                  status = '';
                  level = null;
                  classId = null;
                  query.clear();
                  page = 1;
                  load();
                },
                child: const Text('Atur ulang filter'),
              ),
            ),
          const SizedBox(height: 18),
          Text(
            '$total materi${widget.teacher ? ' milik Anda' : ' tersedia'}${!widget.teacher && items.isNotEmpty ? ' · ${items.where((m) => m['completed_at'] != null).length} selesai di halaman ini' : ''}',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          if (!widget.teacher) ...[
            const SizedBox(height: 8),
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment(
                  value: false,
                  icon: Icon(Icons.route_rounded),
                  label: Text('Jalur'),
                ),
                ButtonSegment(
                  value: true,
                  icon: Icon(Icons.view_list_rounded),
                  label: Text('Daftar'),
                ),
              ],
              selected: {compact},
              onSelectionChanged: (_) {
                _toggleView();
              },
            ),
          ] else
            Align(
              alignment: Alignment.centerRight,
              child: IconButton(
                tooltip: compact ? 'Tampilan grid' : 'Tampilan daftar',
                onPressed: _toggleView,
                icon: Icon(
                  compact ? Icons.grid_view_rounded : Icons.view_list_outlined,
                ),
              ),
            ),
          if (!widget.teacher &&
              !compact &&
              path.isNotEmpty &&
              nextMaterialInPath(path, 0, aspect: aspect) == null)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                children: [
                  const Text('Semua materi tersedia sudah dipelajari.'),
                  TextButton(
                    onPressed: () =>
                        Navigator.pushNamed(context, '/siswa/latihan'),
                    child: const Text('Coba latihan'),
                  ),
                ],
              ),
            ),
          if (busy)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (error.isNotEmpty) ...[
            Text(error),
            TextButton(onPressed: load, child: const Text('Coba lagi')),
          ] else if (items.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 32),
              child: Text(
                'Belum ada materi yang sesuai. Coba ubah pencarian atau filter.',
              ),
            )
          else if (widget.teacher && !compact)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: items.length,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: constraints.maxWidth >= 900 ? 2 : 1,
                  mainAxisExtent: 100,
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 12,
                ),
                itemBuilder: (context, index) => _materialTile(items[index]),
              ),
            )
          else if (widget.teacher) ...[
            for (final m in items) ...[
              const SizedBox(height: 8),
              _materialTile(m),
            ],
          ] else if (compact) ...[
            for (final m in items) ...[
              const SizedBox(height: 8),
              _studentCard(m, catalog: true),
            ],
          ] else
            for (final level in [1, 2, 3])
              if (items.any((m) => m['level'] == level))
                _studentLevel(
                  level,
                  items.where((m) => m['level'] == level).toList(),
                ),
          if (page > 1 || more) ...[
            const SizedBox(height: 12),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 6,
              children: [
                TextButton(
                  onPressed: page > 1 && !busy
                      ? () {
                          page--;
                          load();
                        }
                      : null,
                  child: const Text('Sebelumnya'),
                ),
                Text('Halaman $page'),
                TextButton(
                  onPressed: more && !busy
                      ? () {
                          page++;
                          load();
                        }
                      : null,
                  child: const Text('Berikutnya'),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class MaterialReadingPage extends StatefulWidget {
  const MaterialReadingPage({
    super.key,
    required this.id,
    this.teacher = false,
    this.aspect = '',
  });
  final int id;
  final bool teacher;
  final String aspect;
  @override
  State<MaterialReadingPage> createState() => _ReadingState();
}

class _ReadingState extends State<MaterialReadingPage> {
  Map<String, dynamic>? material;
  List<Map<String, dynamic>> path = [];
  String error = '', audioStatus = 'checking';
  bool saving = false;
  final readerScroll = ScrollController();
  Timer? readingTimer;
  DateTime? openedAt;
  bool readToEnd = false, userScrolled = false;
  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  void dispose() {
    readingTimer?.cancel();
    readerScroll.dispose();
    super.dispose();
  }

  void _checkReading() {
    if (widget.teacher ||
        material?['completed_at'] != null ||
        saving ||
        openedAt == null)
      return;
    if (readingCompletionEligible(
      userScrolled,
      readToEnd,
      DateTime.now().difference(openedAt!),
    ))
      unawaited(finish());
  }

  bool _onReaderScroll(ScrollNotification notice) {
    if (notice.depth != 0) return false;
    if (notice is ScrollUpdateNotification && notice.dragDetails != null)
      userScrolled = true;
    if (notice is UserScrollNotification &&
        notice.direction != ScrollDirection.idle)
      userScrolled = true;
    if (notice.metrics.maxScrollExtent > 100 &&
        notice.metrics.pixels >= notice.metrics.maxScrollExtent - 32)
      readToEnd = true;
    _checkReading();
    return false;
  }

  Future<void> load() async {
    try {
      final r = await LearningSession.api.request(
        '${widget.teacher ? 'guru' : 'siswa'}/materi/${widget.id}',
      );
      if (!mounted) return;
      readingTimer?.cancel();
      openedAt = DateTime.now();
      readToEnd = false;
      userScrolled = false;
      setState(() {
        material = Map<String, dynamic>.from(r['data'] as Map);
        path = List<Map<String, dynamic>>.from(r['path'] as List? ?? []);
        error = '';
        audioStatus = 'checking';
      });
      if (!widget.teacher && material?['completed_at'] == null)
        readingTimer = Timer.periodic(
          const Duration(seconds: 1),
          (_) => _checkReading(),
        );
      try {
        final audio = await LearningSession.api.request(
          'learning-audio/material/${widget.id}/content',
        );
        if (mounted)
          setState(() => audioStatus = '${(audio['data'] as Map)['status']}');
      } catch (_) {
        if (mounted) setState(() => audioStatus = 'unavailable');
      }
    } catch (e) {
      if (mounted)
        setState(
          () => error = studentRequestMessage(e, action: 'membuka materi'),
        );
    }
  }

  Future<void> finish() async {
    if (saving || material?['completed_at'] != null) return;
    setState(() => saving = true);
    try {
      final result = await LearningSession.api.request(
        'siswa/materi/${widget.id}/selesai',
        body: {},
      );
      if (mounted) {
        final completedAt = result['completed_at'];
        setState(() {
          material!['completed_at'] = completedAt;
          final entry = path.where((m) => m['id'] == widget.id);
          if (entry.isNotEmpty) entry.first['completed_at'] = completedAt;
        });
        readingTimer?.cancel();
        if (result['newly_completed'] == true)
          unawaited(MobileFeedback.instance.emit(FeedbackCue.material));
      }
    } catch (e) {
      if (mounted)
        setState(
          () => error = studentRequestMessage(e, action: 'menyimpan kemajuan'),
        );
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final m = material;
    final blocks = m == null ? <Map<String, dynamic>>[] : materialBlocks(m);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Materi belajar'),
        actions: const [AudioSettingsButton(), ThemeToggle()],
      ),
      body: SafeArea(
        child: m == null
            ? Center(
                child: error.isEmpty
                    ? const CircularProgressIndicator()
                    : TextButton(
                        onPressed: load,
                        child: Text('$error\nCoba lagi'),
                      ),
              )
            : NotificationListener<ScrollNotification>(
                onNotification: _onReaderScroll,
                child: ListView(
                  controller: readerScroll,
                  padding: EdgeInsets.symmetric(
                    horizontal: MediaQuery.sizeOf(context).width > 1020
                        ? (MediaQuery.sizeOf(context).width - 960) / 2
                        : 22,
                    vertical: 22,
                  ),
                  children: [
                    MaterialIntroduction(material: m),
                    if (m['cover_attachment_id'] != null)
                      MaterialContentBlock(
                        block: {
                          'jenis': 'image',
                          'lampiran_id': m['cover_attachment_id'],
                        },
                      ),
                    if (audioStatus == 'ready')
                      LearningNarrationButton(
                        path: 'learning-audio/material/${widget.id}/content',
                      )
                    else if (audioStatus != 'checking')
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        child: Text(
                          audioStatus == 'pending'
                              ? 'Audio bacaan sedang disiapkan. Kamu tetap bisa membaca.'
                              : 'Audio bacaan belum tersedia. Kamu tetap bisa membaca.',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ),
                    for (var i = 0; i < blocks.length; i++)
                      MaterialContentBlock(
                        block: blocks[i],
                        aspect: '${m['aspect_code']}',
                        stageIndex: i,
                        showSource: false,
                        exampleText: materialWorkedExample(blocks),
                        materialId: widget.id,
                      ),
                    MaterialSources(blocks: blocks),
                    if (error.isNotEmpty) Text(error),
                    const SizedBox(height: 22),
                    if (widget.teacher)
                      FilledButton(
                        onPressed: () => Navigator.pushNamed(
                          context,
                          '/guru/materi/tambah',
                          arguments: widget.id,
                        ).then((_) => load()),
                        child: const Text('Ubah materi'),
                      )
                    else
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final hasPractice = m['practice_available'] == true;
                          final next = m['completed_at'] == null
                              ? null
                              : nextMaterialInPath(
                                  path,
                                  widget.id,
                                  aspect: widget.aspect,
                                );
                          final stacked = constraints.maxWidth < 520;
                          final buttonWidth =
                              stacked || !hasPractice && next == null
                              ? constraints.maxWidth
                              : (constraints.maxWidth - 12) / 2;
                          return Wrap(
                            spacing: 12,
                            runSpacing: 12,
                            children: [
                              if (m['completed_at'] != null)
                                SizedBox(
                                  width: buttonWidth,
                                  child: FilledButton(
                                    onPressed: next == null
                                        ? () => Navigator.pushNamed(
                                            context,
                                            '/siswa/latihan',
                                          )
                                        : () => Navigator.pushReplacement(
                                            context,
                                            MaterialPageRoute<void>(
                                              builder: (_) =>
                                                  MaterialReadingPage(
                                                    id: next['id'] as int,
                                                    aspect: widget.aspect,
                                                  ),
                                            ),
                                          ),
                                    child: Text(
                                      next == null
                                          ? 'Coba latihan'
                                          : 'Materi selanjutnya',
                                    ),
                                  ),
                                ),
                              if (m['completed_at'] == null)
                                SizedBox(
                                  width: buttonWidth,
                                  child: FilledButton(
                                    onPressed: saving ? null : finish,
                                    child: Text(
                                      saving ? 'Menyimpan…' : 'Selesai belajar',
                                    ),
                                  ),
                                )
                              else
                                SizedBox(
                                  width: buttonWidth,
                                  child: Align(
                                    alignment: Alignment.centerLeft,
                                    child: Chip(
                                      avatar: const Icon(
                                        Icons.check_rounded,
                                        size: 18,
                                      ),
                                      label: const Text('Sudah dipelajari'),
                                    ),
                                  ),
                                ),
                              if (hasPractice)
                                SizedBox(
                                  width: buttonWidth,
                                  child: OutlinedButton(
                                    onPressed: () => Navigator.pushNamed(
                                      context,
                                      '/siswa/latihan/materi',
                                      arguments: widget.id,
                                    ),
                                    child: const Text('Coba latihan terkait'),
                                  ),
                                ),
                            ],
                          );
                        },
                      ),
                  ],
                ),
              ),
      ),
    );
  }
}

class MaterialIntroduction extends StatelessWidget {
  const MaterialIntroduction({super.key, required this.material});
  final Map<String, dynamic> material;
  @override
  Widget build(BuildContext context) {
    final m = material, colors = Theme.of(context).colorScheme;
    final description = '${m['description'] ?? ''}'.trim(),
        objectives = '${m['objectives'] ?? ''}'.trim();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.fromLTRB(24, 28, 24, 28),
          decoration: BoxDecoration(
            color: colors.surfaceContainerLow,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(28),
              topRight: Radius.circular(48),
              bottomLeft: Radius.circular(28),
              bottomRight: Radius.circular(30),
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${libraryAspects[m['aspect_code']]} · Tingkat ${m['level']}',
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: colors.primary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      '${m['title']}',
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                    if (description.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Text(
                        description,
                        style: Theme.of(context).textTheme.bodyLarge,
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 12),
              _AspectMark(aspect: '${m['aspect_code']}', color: colors.primary),
            ],
          ),
        ),
        const SizedBox(height: 16),
        if (m['estimated_minutes'] != null)
          Align(
            alignment: Alignment.centerLeft,
            child: Chip(
              avatar: const Icon(Icons.schedule_rounded, size: 18),
              label: Text('Sekitar ${m['estimated_minutes']} menit'),
            ),
          ),
        if (objectives.isNotEmpty)
          Container(
            margin: const EdgeInsets.symmetric(vertical: 18),
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: colors.primaryContainer,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(16),
                topRight: Radius.circular(30),
                bottomLeft: Radius.circular(16),
                bottomRight: Radius.circular(30),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Yang akan kita pelajari',
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
                Text(objectives),
              ],
            ),
          ),
      ],
    );
  }
}

class _AspectMark extends StatelessWidget {
  const _AspectMark({required this.aspect, required this.color});
  final String aspect;
  final Color color;
  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minWidth: 68, minHeight: 68),
    padding: const EdgeInsets.all(9),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surface,
      borderRadius: const BorderRadius.only(
        topLeft: Radius.circular(32),
        topRight: Radius.circular(26),
        bottomLeft: Radius.circular(18),
        bottomRight: Radius.circular(32),
      ),
    ),
    child: Center(
      child: Text(
        const {
              'huruf': 'Aa',
              'suku_kata': 'a·ba',
              'kata': 'baca',
              'kalimat': 'Baca.',
            }[aspect] ??
            'Aa',
        style: TextStyle(
          color: color,
          fontSize: aspect == 'huruf' ? 28 : 17,
          fontWeight: FontWeight.w800,
        ),
      ),
    ),
  );
}

class MaterialSources extends StatelessWidget {
  const MaterialSources({super.key, required this.blocks});
  final List<Map<String, dynamic>> blocks;
  @override
  Widget build(BuildContext context) {
    final sources = <String>{};
    for (final block in blocks) {
      final source = '${block['sumber'] ?? ''} ${block['atribusi'] ?? ''}'
          .trim();
      if (source.isNotEmpty) sources.add(source);
    }
    if (sources.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 18),
      child: Material(
        type: MaterialType.transparency,
        child: ExpansionTile(
          tilePadding: EdgeInsets.zero,
          title: const Text('Sumber dan atribusi bacaan'),
          children: [
            for (final source in sources)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: SelectableText(
                    source,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

Widget? _lessonDemo(String body, String? aspect, ColorScheme colors) {
  final textStyle = TextStyle(
    color: colors.primary,
    fontWeight: FontWeight.w800,
    fontSize: 30,
  );
  Widget frame(Widget child) => Container(
    margin: const EdgeInsets.only(bottom: 16),
    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
    decoration: BoxDecoration(
      color: colors.primaryContainer,
      borderRadius: const BorderRadius.only(
        topLeft: Radius.circular(20),
        topRight: Radius.circular(30),
        bottomLeft: Radius.circular(12),
        bottomRight: Radius.circular(20),
      ),
    ),
    child: child,
  );
  Widget? art(String word) {
    final icon = {
      'buku': Icons.menu_book_rounded,
      'ikan': Icons.set_meal_rounded,
      'bola': Icons.sports_soccer_rounded,
      'pensil': Icons.edit_rounded,
      'sapu': Icons.cleaning_services_rounded,
      'mata': Icons.visibility_rounded,
      'pintu': Icons.door_front_door_rounded,
    }[word.toLowerCase()];
    return icon == null
        ? null
        : Container(
            width: 62,
            height: 62,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(23),
                topRight: Radius.circular(28),
                bottomLeft: Radius.circular(28),
                bottomRight: Radius.circular(22),
              ),
            ),
            child: Icon(icon, color: colors.primary, size: 36),
          );
  }

  if (aspect == 'huruf') {
    final word =
        RegExp(
          r'(?:^|[.!?]\s+)(?:Pada\s+)?kata\s+([a-z]{2,})\b',
          caseSensitive: false,
        ).firstMatch(body)?.group(1) ??
        RegExp(
          r'^Pada\s+([a-z]{2,}),\s+huruf\b',
          caseSensitive: false,
        ).firstMatch(body)?.group(1);
    if (word != null) {
      final direction =
          RegExp(
            r'\bhuruf\s+(pertama|awal|terakhir|akhir)\b',
            caseSensitive: false,
          ).firstMatch(body)?.group(1) ??
          '';
      final last =
          direction.toLowerCase() == 'terakhir' ||
          direction.toLowerCase() == 'akhir';
      final letter = RegExp(
        r'\b(?:huruf\s+(?:pertama|terakhir|awal|akhir)\s+(?:adalah\s+)?|dimulai\s+dengan\s+)([a-z])\b',
        caseSensitive: false,
      ).firstMatch(body)?.group(1);
      return frame(
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 16,
          runSpacing: 10,
          children: [
            if (art(word) != null) art(word)!,
            Text.rich(
              TextSpan(
                children: [
                  for (var i = 0; i < word.length; i++)
                    TextSpan(
                      text: word[i],
                      style: textStyle.copyWith(
                        decoration: (last ? i == word.length - 1 : i == 0)
                            ? TextDecoration.underline
                            : null,
                      ),
                    ),
                ],
              ),
            ),
            if (letter != null)
              Text(
                '${letter.toUpperCase()}  ${letter.toLowerCase()}',
                style: textStyle.copyWith(fontSize: 23),
              ),
          ],
        ),
      );
    }
  }
  if (aspect == 'suku_kata') {
    final match =
        RegExp(
          r'\b([a-z]{1,5})\s+dan\s+([a-z]{1,5})\s+membentuk\s+([a-z]{2,})\b',
          caseSensitive: false,
        ).firstMatch(body) ??
        RegExp(
          r'\b([a-z]{1,5})-([a-z]{1,5})\s+menjadi\s+([a-z]{2,})\b',
          caseSensitive: false,
        ).firstMatch(body);
    if (match != null &&
        '${match.group(1)}${match.group(2)}'.toLowerCase() ==
            match.group(3)!.toLowerCase())
      return frame(
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 10,
          runSpacing: 8,
          children: [
            for (final part in [
              match.group(1)!,
              '+',
              match.group(2)!,
              '=',
              match.group(3)!,
            ])
              Text(
                part,
                style: textStyle.copyWith(fontSize: part.length > 1 ? 29 : 20),
              ),
          ],
        ),
      );
  }
  if (aspect == 'kata') {
    final sentence =
        RegExp(r'^[^.!?]+[.!?]').firstMatch(body)?.group(0) ?? body;
    final direct = RegExp(
      r'^(?:Pada\s+)?kata\s+([a-z]{2,})\b',
      caseSensitive: false,
    ).firstMatch(sentence)?.group(1);
    final initial = RegExp(r'^([A-Z][a-z]{2,})\b')
        .firstMatch(sentence)
        ?.group(1);
    final word =
        direct ??
        (initial != null &&
                ![
                  'Pada',
                  'Kata',
                  'Contoh',
                  'Daftar',
                  'Lihat',
                  'Baca',
                  'Amati',
                  'Perhatikan',
                  'Tunjuk',
                  'Bandingkan',
                  'Coba',
                  'Sebutkan',
                ].contains(initial)
            ? initial
            : null);
    if (word != null)
      return frame(
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 14,
          runSpacing: 8,
          children: [
            if (art(word) != null) art(word)!,
            Text(word, style: textStyle),
          ],
        ),
      );
    if (sentence.length <= 130)
      return frame(
        Text(sentence, style: textStyle.copyWith(fontSize: 23, height: 1.45)),
      );
  }
  if (aspect == 'kalimat') {
    final actor = RegExp(
      r'^Pada\s+([A-Z][a-z]+)\s+([^,!?]+),\s+pelakunya\s+\1\b',
      caseSensitive: false,
    ).firstMatch(body);
    if (actor != null)
      return frame(
        Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: '${actor.group(1)} ',
                style: textStyle.copyWith(
                  fontSize: 23,
                  decoration: TextDecoration.underline,
                ),
              ),
              TextSpan(
                text: actor.group(2),
                style: textStyle.copyWith(fontSize: 23),
              ),
            ],
          ),
        ),
      );
    final sentence = RegExp(r'^[^.!?]+[.!?]').firstMatch(body)?.group(0);
    if (sentence != null && sentence.length <= 110)
      return frame(
        Text(sentence, style: textStyle.copyWith(fontSize: 23, height: 1.45)),
      );
  }
  return null;
}

Widget? _letterPatternBoard(String example, ColorScheme colors) {
  final pair = RegExp(r'^([A-Z])\s+dan\s+([a-z])\s+adalah\s+pasangan')
      .firstMatch(example);
  final name = RegExp(r'\bNama\s+([A-Z][a-z]+)\s+diawali\s+([A-Z])\b')
      .firstMatch(example);
  final compare =
      RegExp(
        r'\b([A-Z][a-z]+)\s+dan\s+([a-z]+)\s+memiliki\s+huruf',
        caseSensitive: false,
      ).firstMatch(example) ??
      RegExp(
        r'\bBandingkan\s+kata\s+([a-z]+)\s+dan\s+([a-z]+)',
        caseSensitive: false,
      ).firstMatch(example);
  if (pair == null && name == null && compare == null) return null;
  Widget letter(String value, {bool marked = false}) => Container(
    constraints: const BoxConstraints(minWidth: 43),
    height: 56,
    alignment: Alignment.center,
    padding: const EdgeInsets.symmetric(horizontal: 8),
    decoration: BoxDecoration(
      color: colors.surface,
      borderRadius: const BorderRadius.only(
        topLeft: Radius.circular(10),
        topRight: Radius.circular(17),
        bottomLeft: Radius.circular(10),
        bottomRight: Radius.circular(15),
      ),
    ),
    child: Text(
      value,
      style: TextStyle(
        color: marked ? colors.primary : colors.onSurface,
        fontWeight: FontWeight.w800,
        fontSize: 30,
        decoration: marked ? TextDecoration.underline : null,
      ),
    ),
  );
  String title = '', caption = '';
  List<Widget> lines = [];
  if (pair != null && pair.group(1)!.toLowerCase() == pair.group(2)) {
    title = 'Satu huruf, dua bentuk';
    caption = 'Keduanya adalah huruf yang sama.';
    lines = [
      Wrap(
        spacing: 12,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Column(
            children: [
              letter(pair.group(1)!, marked: true),
              const Text('Kapital'),
            ],
          ),
          const Icon(Icons.swap_horiz_rounded),
          Column(
            children: [
              letter(pair.group(2)!, marked: true),
              const Text('Kecil'),
            ],
          ),
        ],
      ),
    ];
  } else if (name != null && name.group(1)![0] == name.group(2)) {
    title = 'Nama diawali huruf kapital';
    caption = 'Huruf pertama ${name.group(1)} adalah ${name.group(2)}.';
    lines = [
      Wrap(
        spacing: 5,
        runSpacing: 5,
        children: [
          for (var i = 0; i < name.group(1)!.length; i++)
            letter(name.group(1)![i], marked: i == 0),
        ],
      ),
    ];
  } else if (compare != null &&
      compare.group(1)!.length == compare.group(2)!.length &&
      compare.group(1)!.length <= 10) {
    final a = compare.group(1)!, b = compare.group(2)!;
    title = 'Bandingkan bentuk kedua kata';
    caption = 'Perhatikan posisi huruf yang berbeda.';
    lines = [
      for (final word in [a, b])
        Padding(
          padding: const EdgeInsets.only(bottom: 7),
          child: Wrap(
            spacing: 5,
            runSpacing: 5,
            children: [
              for (var i = 0; i < word.length; i++)
                letter(
                  word[i],
                  marked: a[i].toLowerCase() != b[i].toLowerCase(),
                ),
            ],
          ),
        ),
    ];
  } else {
    return null;
  }
  return Container(
    margin: const EdgeInsets.only(bottom: 22),
    padding: const EdgeInsets.all(22),
    decoration: BoxDecoration(
      color: colors.primaryContainer,
      borderRadius: const BorderRadius.only(
        topLeft: Radius.circular(28),
        topRight: Radius.circular(48),
        bottomLeft: Radius.circular(25),
        bottomRight: Radius.circular(34),
      ),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            color: colors.onPrimaryContainer,
            fontSize: 20,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 16),
        ...lines,
        const SizedBox(height: 12),
        Text(caption, style: TextStyle(color: colors.onPrimaryContainer)),
      ],
    ),
  );
}

class MaterialStudyBoard extends StatefulWidget {
  const MaterialStudyBoard({
    super.key,
    required this.aspect,
    required this.example,
  });
  final String? aspect;
  final String example;
  @override
  State<MaterialStudyBoard> createState() => _MaterialStudyBoardState();
}

class _MaterialStudyBoardState extends State<MaterialStudyBoard> {
  int? selected;
  int step = 0;
  String feedback = '';
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme,
        example = widget.example,
        aspect = widget.aspect;
    String title = '', prompt = '', hint = '', success = '', detail = '';
    List<String> choices = [];
    int? answer;
    IconData? illustration;
    if (aspect == 'huruf') {
      final word =
          RegExp(
            r'(?:^|[.!?]\s+)(?:Pada\s+)?kata\s+([a-z]{2,})\b',
            caseSensitive: false,
          ).firstMatch(example)?.group(1) ??
          RegExp(
            r'^Pada\s+([a-z]{2,}),\s+huruf\b',
            caseSensitive: false,
          ).firstMatch(example)?.group(1) ??
          RegExp(r'^([A-Z][a-z]+)\s+dimulai\s+dengan\s+[a-z]\b')
              .firstMatch(example)
              ?.group(1);
      if (word == null)
        return _letterPatternBoard(example, colors) ?? const SizedBox.shrink();
      final last = step > 0;
      title = 'Amati kata $word';
      prompt = last
          ? 'Sekarang ketuk huruf akhir.'
          : 'Ketuk huruf awal pada kata ini.';
      choices = word.split('');
      answer = last ? word.length - 1 : 0;
      success =
          'Benar, ${choices[answer]} adalah huruf ${last ? 'akhir' : 'awal'} $word.';
      hint = 'Coba lihat sisi ${last ? 'kanan' : 'kiri'} kata $word.';
    } else if (aspect == 'suku_kata') {
      final match =
          RegExp(
            r'\b([a-z]{1,5})\s+dan\s+([a-z]{1,5})\s+membentuk\s+([a-z]{2,})\b',
            caseSensitive: false,
          ).firstMatch(example) ??
          RegExp(
            r'\b([a-z]{1,5})-([a-z]{1,5})\s+(?:menjadi|dibaca)\s+([a-z]{2,})\b',
            caseSensitive: false,
          ).firstMatch(example);
      if (match == null ||
          '${match.group(1)}${match.group(2)}'.toLowerCase() !=
              match.group(3)!.toLowerCase())
        return const SizedBox.shrink();
      title = 'Bangun kata ${match.group(3)}';
      prompt = 'Ketuk suku kata pertama.';
      choices = [match.group(1)!, match.group(2)!];
      answer = 0;
      success =
          'Benar, ${choices.first} adalah suku kata pertama ${match.group(3)}.';
      hint = 'Baca bagian di sebelah kiri lebih dulu.';
      detail = '${choices[0]} + ${choices[1]} = ${match.group(3)}';
    } else if (aspect == 'kata') {
      final sentence =
          RegExp(r'^[^.!?]+[.!?]').firstMatch(example)?.group(0) ?? '';
      final word =
          RegExp(
            r'^(?:Pada\s+)?kata\s+([a-z]{2,})\b',
            caseSensitive: false,
          ).firstMatch(sentence)?.group(1) ??
          RegExp(r'^([A-Z][a-z]{2,})\b').firstMatch(sentence)?.group(1);
      if (word == null ||
          ['Pada', 'Kata', 'Contoh', 'Daftar', 'Baca', 'Lihat'].contains(word))
        return const SizedBox.shrink();
      title = 'Kenali kata dalam bacaan';
      detail = word;
      prompt = sentence;
      illustration = {
        'buku': Icons.menu_book_rounded,
        'ikan': Icons.set_meal_rounded,
        'bola': Icons.sports_soccer_rounded,
        'pensil': Icons.edit_rounded,
        'sapu': Icons.cleaning_services_rounded,
        'mata': Icons.visibility_rounded,
        'pintu': Icons.door_front_door_rounded,
      }[word.toLowerCase()];
    } else if (aspect == 'kalimat') {
      final actor = RegExp(
        r'^Pada\s+([A-Z][a-z]+)\s+([^,!?]+),\s+pelakunya\s+\1\b',
        caseSensitive: false,
      ).firstMatch(example);
      final sentence = actor != null
          ? '${actor.group(1)} ${actor.group(2)}'
          : RegExp(r'^[^.!?]+[.!?]').firstMatch(example)?.group(0);
      if (sentence == null || sentence.length > 100)
        return const SizedBox.shrink();
      title = 'Baca menurut urutan';
      choices = sentence.split(RegExp(r'\s+'));
      if (actor != null) {
        answer = 0;
        prompt = 'Siapa yang melakukan kegiatan? Ketuk namanya.';
        success = 'Benar, ${actor.group(1)} adalah pelakunya.';
        hint = 'Cari nama orang yang melakukan kegiatan.';
      }
    } else {
      return const SizedBox.shrink();
    }
    Widget tile(String label, int index) {
      final active = selected == index,
          correct = active && answer == index,
          foundFirst = aspect == 'huruf' && step > 0 && index == 0;
      final shape = const RoundedRectangleBorder(
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(15),
          topRight: Radius.circular(22),
          bottomLeft: Radius.circular(15),
          bottomRight: Radius.circular(20),
        ),
      );
      if (answer == null)
        return Container(
          constraints: const BoxConstraints(minWidth: 58, minHeight: 62),
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 12),
          decoration: ShapeDecoration(color: colors.surface, shape: shape),
          child: Text(
            label,
            style: TextStyle(
              color: colors.onSurface,
              fontSize: aspect == 'kalimat' ? 20 : 30,
              fontWeight: FontWeight.w800,
            ),
          ),
        );
      return ConstrainedBox(
        constraints: const BoxConstraints(minWidth: 58, minHeight: 62),
        child: OutlinedButton(
          onPressed: () => setState(() {
            selected = index;
            feedback = index == answer ? success : hint;
            if (index == answer && aspect == 'huruf' && step == 0) step = 1;
          }),
          style: OutlinedButton.styleFrom(
            backgroundColor: correct ? colors.primary : colors.surface,
            foregroundColor: correct ? colors.onPrimary : colors.onSurface,
            side: BorderSide(
              color: active || foundFirst
                  ? colors.primary
                  : colors.outlineVariant,
              width: active || foundFirst ? 2 : 1,
            ),
            padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 12),
            shape: shape,
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: aspect == 'kalimat' ? 20 : 30,
              fontWeight: FontWeight.w800,
              decoration: foundFirst ? TextDecoration.underline : null,
            ),
          ),
        ),
      );
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 22),
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: colors.primaryContainer,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(28),
          topRight: Radius.circular(48),
          bottomLeft: Radius.circular(25),
          bottomRight: Radius.circular(34),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w800,
              color: colors.onPrimaryContainer,
            ),
          ),
          const SizedBox(height: 12),
          if (aspect == 'kata')
            Row(
              children: [
                if (illustration != null) ...[
                  Container(
                    width: 72,
                    height: 72,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: colors.surface,
                      borderRadius: BorderRadius.circular(28),
                    ),
                    child: Icon(illustration, color: colors.primary, size: 40),
                  ),
                  const SizedBox(width: 16),
                ],
                Flexible(
                  child: Text(
                    detail,
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      color: colors.primary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                for (var i = 0; i < choices.length; i++) ...[
                  tile(choices[i], i),
                  if (aspect == 'kalimat' && i < choices.length - 1)
                    Icon(
                      Icons.arrow_forward_rounded,
                      color: colors.primary,
                      size: 20,
                    ),
                ],
              ],
            ),
          if (aspect == 'suku_kata')
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(
                detail,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: colors.primary,
                ),
              ),
            ),
          if (prompt.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 14),
              child: Text(
                prompt,
                style: Theme.of(context).textTheme.bodyLarge
                    ?.copyWith(color: colors.onPrimaryContainer),
              ),
            ),
          if (feedback.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(
                feedback,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: colors.onPrimaryContainer,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class MaterialPracticeBoard extends StatefulWidget {
  const MaterialPracticeBoard({
    super.key,
    required this.aspect,
    required this.body,
  });
  final String? aspect;
  final String body;
  @override
  State<MaterialPracticeBoard> createState() => _MaterialPracticeBoardState();
}

class _MaterialPracticeBoardState extends State<MaterialPracticeBoard> {
  String? selected;
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme,
        body = widget.body,
        aspect = widget.aspect;
    String title = '', instruction = '';
    List<String> words = [];
    if (aspect == 'huruf') {
      final phrase = RegExp(
        r'\bBaca(?:lah)?\s+kata\s+([^.!?]+)',
        caseSensitive: false,
      ).firstMatch(body)?.group(1);
      if (phrase == null) return const SizedBox.shrink();
      words = RegExp(r'[a-z]{2,}', caseSensitive: false)
          .allMatches(phrase)
          .map((m) => m.group(0)!)
          .where(
            (w) => ![
              'dan',
              'atau',
              'lalu',
              'dengan',
              'kata',
            ].contains(w.toLowerCase()),
          )
          .take(5)
          .toList();
      if (words.length < 2) return const SizedBox.shrink();
      title = 'Jelajahi huruf dalam kata';
      instruction = 'Ketuk satu kata, lalu perhatikan kedua ujungnya.';
    } else if (aspect == 'suku_kata') {
      final match =
          RegExp(
            r'\b(?:Baca|Satukan)\s+([a-z]{1,5})\s+(?:dan|dengan)\s+([a-z]{1,5})\b',
            caseSensitive: false,
          ).firstMatch(body) ??
          RegExp(
            r'\b([a-z]{1,5})-([a-z]{1,5})\b',
            caseSensitive: false,
          ).firstMatch(body);
      if (match == null) return const SizedBox.shrink();
      title = 'Baca satu bagian demi satu';
      instruction = 'Ucapkan tiap bagian, lalu baca bersama sebagai satu kata.';
      words = [match.group(1)!, match.group(2)!];
    } else if (aspect == 'kata') {
      final word = RegExp(
        r'^Baca(?:lah)?\s+(?:kata\s+)?([a-z]{2,})\b',
        caseSensitive: false,
      ).firstMatch(body)?.group(1);
      if (word == null ||
          [
            'itu',
            'ini',
            'yang',
            'tersebut',
            'lagi',
            'kembali',
          ].contains(word.toLowerCase()))
        return const SizedBox.shrink();
      title = 'Kata yang kamu baca';
      instruction = 'Baca kata ini, lalu lakukan petunjuk di bawahnya.';
      words = [word];
    } else if (aspect == 'kalimat') {
      final sentence = RegExp(
        r'\bBaca\s+([^.!?]+[.!?])',
        caseSensitive: false,
      ).firstMatch(body)?.group(1);
      if (sentence == null || sentence.length > 100)
        return const SizedBox.shrink();
      title = 'Baca kalimat ini';
      instruction = 'Ikuti urutan kata, lalu jawab petunjuk di bawahnya.';
      words = sentence.split(RegExp(r'\s+'));
    } else {
      return const SizedBox.shrink();
    }
    return Container(
      margin: const EdgeInsets.only(bottom: 18),
      padding: const EdgeInsets.all(19),
      decoration: BoxDecoration(
        color: colors.primaryContainer,
        border: Border(left: BorderSide(color: colors.primary, width: 3)),
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(7),
          topRight: Radius.circular(27),
          bottomLeft: Radius.circular(22),
          bottomRight: Radius.circular(7),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: colors.onPrimaryContainer,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              for (var i = 0; i < words.length; i++) ...[
                if (aspect == 'huruf')
                  OutlinedButton(
                    onPressed: () => setState(() => selected = words[i]),
                    style: OutlinedButton.styleFrom(
                      backgroundColor: colors.surface,
                      foregroundColor: colors.onSurface,
                      side: BorderSide(
                        color: selected == words[i]
                            ? colors.primary
                            : colors.outlineVariant,
                      ),
                      minimumSize: const Size(48, 48),
                    ),
                    child: Text(
                      words[i],
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  )
                else
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: colors.surface,
                      borderRadius: BorderRadius.circular(17),
                    ),
                    child: Text(
                      words[i],
                      style: TextStyle(
                        color: colors.onSurface,
                        fontSize: aspect == 'kalimat' ? 19 : 24,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                if (aspect == 'suku_kata' && i == 0)
                  Text(
                    '+',
                    style: TextStyle(
                      color: colors.primary,
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                if (aspect == 'kalimat' && i < words.length - 1)
                  Icon(
                    Icons.arrow_forward_rounded,
                    color: colors.primary,
                    size: 18,
                  ),
              ],
            ],
          ),
          const SizedBox(height: 12),
          Text(
            instruction,
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: colors.onPrimaryContainer),
          ),
          if (selected != null)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(
                '$selected: huruf awal ${selected![0]}, huruf akhir ${selected![selected!.length - 1]}.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: colors.onPrimaryContainer,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

List<String> _readingParagraphs(String text) {
  final sentences = text
      .trim()
      .split(RegExp(r'(?<=[.!?])\s+'))
      .where((part) => part.isNotEmpty)
      .toList();
  if (sentences.length < 4) return [text];
  return [
    for (var i = 0; i < sentences.length; i += 2)
      sentences.skip(i).take(2).join(' '),
  ];
}

class MaterialContentBlock extends StatefulWidget {
  const MaterialContentBlock({
    super.key,
    required this.block,
    this.aspect,
    this.stageIndex = 0,
    this.showSource = true,
    this.exampleText = '',
    this.materialId,
  });
  final Map<String, dynamic> block;
  final String? aspect;
  final int stageIndex;
  final bool showSource;
  final String exampleText;
  final int? materialId;
  @override
  State<MaterialContentBlock> createState() => _ContentBlockState();
}

class _ContentBlockState extends State<MaterialContentBlock>
    with RouteAware, WidgetsBindingObserver {
  Uint8List? bytes;
  String error = '', checkFeedback = '';
  bool busy = false, playing = false, showYoutube = true;
  final player = AudioPlayer();
  VideoPlayerController? video;
  ModalRoute<void>? route;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    LearningAudioFocus.register(this, stop);
    AudioPreferences.instance.addListener(preferences);
    player.onPlayerComplete.listen((_) {
      LearningAudioFocus.setActive(this, false);
      if (mounted) setState(() => playing = false);
    });
    if (widget.block['jenis'] == 'image') load();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final next = ModalRoute.of(context);
    if (route != next) {
      learningRouteObserver.unsubscribe(this);
      route = next;
      if (next != null) learningRouteObserver.subscribe(this, next);
    }
  }

  @override
  void didPushNext() {
    stop();
    if (mounted) setState(() => showYoutube = false);
  }

  @override
  void didPopNext() {
    if (mounted) setState(() => showYoutube = true);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) {
      stop();
      if (mounted) setState(() => showYoutube = false);
    } else if (mounted) {
      setState(() => showYoutube = true);
    }
  }

  Future<void> stop() async {
    LearningAudioFocus.setActive(this, false);
    await player.pause();
    await video?.pause();
    if (mounted) setState(() => playing = false);
  }

  void preferences() {
    unawaited(player.setVolume(AudioPreferences.instance.effectiveVolume));
    unawaited(player.setPlaybackRate(AudioPreferences.instance.speed));
    video?.setVolume(AudioPreferences.instance.effectiveVolume);
    video?.setPlaybackSpeed(AudioPreferences.instance.speed);
  }

  Future<void> load() async {
    if (busy) return;
    setState(() {
      busy = true;
      error = '';
    });
    try {
      final id = widget.block['lampiran_id'];
      if (id != null)
        bytes ??= await LearningSession.api.download('lampiran/$id');
      if (!mounted) return;
      final kind = widget.block['jenis'];
      if (kind == 'pdf') await openPrivatePdf(bytes!);
      if (kind == 'audio') {
        if (bytes == null || bytes!.isEmpty)
          throw const FormatException('Audio attachment unavailable');
        if (playing) {
          await stop();
        } else {
          await LearningAudioFocus.claim(this);
          await player.setSource(BytesSource(bytes!));
          preferences();
          await player.resume();
          LearningAudioFocus.setActive(this, true);
          if (mounted) setState(() => playing = true);
        }
      }
      if (kind == 'video') {
        if (video == null) {
          video = VideoPlayerController.networkUrl(
            Uri.parse(widget.block['url'] as String),
          );
          await video!.initialize();
        }
        if (!mounted) return;
        if (playing) {
          await stop();
        } else {
          await LearningAudioFocus.claim(this);
          preferences();
          await video!.play();
          LearningAudioFocus.setActive(this, true);
          setState(() => playing = true);
        }
      }
      if (kind == 'youtube') {
        final id = youtubeId(widget.block['url'] as String);
        if (id == null) throw StateError('Tautan video tidak valid.');
        final uri = Uri.https('www.youtube.com', '/watch', {'v': id});
        await stop();
        if (!await launchUrl(uri, mode: LaunchMode.externalApplication))
          throw StateError('Video belum dapat dibuka.');
      }
    } catch (e) {
      if (mounted)
        setState(
          () => error = studentRequestMessage(e, action: 'memutar media'),
        );
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    learningRouteObserver.unsubscribe(this);
    LearningAudioFocus.unregister(this);
    AudioPreferences.instance.removeListener(preferences);
    player.dispose();
    video?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final b = widget.block, kind = b['jenis'];
    final colors = Theme.of(context).colorScheme;
    if (kind == 'animation')
      return MaterialAnimation(block: b, materialId: widget.materialId);
    if (kind == 'text') {
      final original = '${b['teks'] ?? ''}';
      final prefix =
          RegExp(
            r'^(Contoh dan pembahasan|Coba bersama pendamping|Periksa setelah mencoba)\s*\n',
          ).firstMatch(original)?.group(1) ??
          '';
      final heading = '${b['keterangan'] ?? prefix}';
      final raw = prefix.isEmpty
          ? original
          : original.substring(original.indexOf('\n') + 1);
      final lower = heading.toLowerCase();
      final stage = lower.contains('pahami') || lower.contains('kenali')
          ? 'understand'
          : lower.contains('contoh') ||
                lower.contains('bandingkan') ||
                lower.contains('pola')
          ? 'example'
          : lower.contains('rangkuman') || lower.contains('ingat')
          ? 'summary'
          : lower.contains('coba') ||
                lower.contains('latih') ||
                lower.contains('periksa')
          ? 'try'
          : widget.stageIndex == 0
          ? 'understand'
          : 'read';
      final stageLabel =
          {
            'understand': 'Pahami Dulu',
            'example': 'Lihat Contoh',
            'try': 'Coba Sendiri',
            'summary': 'Rangkuman',
          }[stage] ??
          heading;
      final example = stage == 'example';
      final match = example
          ? RegExp(r'^([^.!?]+[.!?])(?:\s+|$)').firstMatch(raw)
          : null;
      final lead = match?.group(1);
      final demo = example ? _lessonDemo(raw, widget.aspect, colors) : null;
      final rest = match == null || demo != null
          ? raw
          : raw.substring(match.end);
      final summaryLines = rest
          .split(RegExp(r'\r?\n'))
          .map((line) => line.trim())
          .where((line) => line.isNotEmpty)
          .toList();
      final summaryPoints = summaryLines
          .where((line) => line.startsWith('• '))
          .map((line) => line.substring(2))
          .toList();
      final summaryExample = summaryLines
          .where((line) => line.startsWith('Contoh: '))
          .firstOrNull;
      final summaryTip = summaryLines
          .where((line) => line.startsWith('Tips: '))
          .firstOrNull;
      return Container(
        margin: const EdgeInsets.symmetric(vertical: 9),
        padding: EdgeInsets.all(example ? 22 : 8),
        decoration: BoxDecoration(
          color: example ? colors.surfaceContainerLow : null,
          border: example
              ? Border.all(color: colors.outlineVariant)
              : Border(bottom: BorderSide(color: colors.outlineVariant)),
          borderRadius: example
              ? const BorderRadius.only(
                  topLeft: Radius.circular(26),
                  topRight: Radius.circular(30),
                  bottomLeft: Radius.circular(18),
                  bottomRight: Radius.circular(30),
                )
              : null,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (stageLabel.isNotEmpty) ...[
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 13,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: colors.primaryContainer,
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(10),
                    topRight: Radius.circular(18),
                    bottomLeft: Radius.circular(10),
                    bottomRight: Radius.circular(10),
                  ),
                ),
                child: Semantics(
                  header: true,
                  child: Text(
                    stageLabel,
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      color: colors.onPrimaryContainer,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),
            ],
            if (heading.isNotEmpty &&
                heading != prefix &&
                heading.toLowerCase() != stageLabel.toLowerCase()) ...[
              Text(
                heading,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: colors.primary,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 14),
            ],
            if (stage == 'try' && lower.contains('periksa'))
              Material(
                type: MaterialType.transparency,
                child: ExpansionTile(
                  tilePadding: EdgeInsets.zero,
                  title: Text(
                    'Cocokkan bacaanmu',
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      color: colors.primary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: SelectableText(
                        rest,
                        style: Theme.of(context).textTheme.bodyLarge
                            ?.copyWith(height: 1.65, fontSize: 18),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        OutlinedButton(
                          onPressed: () => setState(
                            () => checkFeedback =
                                'Bagus! Lanjutkan membaca bagian berikutnya.',
                          ),
                          child: const Text('Sudah sesuai'),
                        ),
                        OutlinedButton(
                          onPressed: () => setState(
                            () => checkFeedback = 'Tidak apa-apa. Baca contoh sekali lagi, lalu coba kembali.',
                          ),
                          child: const Text('Coba baca lagi'),
                        ),
                      ],
                    ),
                    if (checkFeedback.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: Text(
                          checkFeedback,
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                      ),
                    const SizedBox(height: 10),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Latihan ini tidak memengaruhi nilai.',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                  ],
                ),
              )
            else if (stage == 'summary' && summaryPoints.isNotEmpty) ...[
              for (final point in summaryPoints)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 10, right: 12),
                        child: Icon(
                          Icons.circle,
                          size: 9,
                          color: colors.primary,
                        ),
                      ),
                      Expanded(
                        child: SelectableText(
                          point,
                          style: Theme.of(context).textTheme.bodyLarge
                              ?.copyWith(height: 1.55, fontSize: 18),
                        ),
                      ),
                    ],
                  ),
                ),
              if (summaryExample != null)
                Container(
                  margin: const EdgeInsets.only(top: 6),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: colors.surfaceContainerLow,
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(16),
                      topRight: Radius.circular(24),
                      bottomLeft: Radius.circular(12),
                      bottomRight: Radius.circular(16),
                    ),
                  ),
                  child: SelectableText(
                    summaryExample,
                    style: Theme.of(context).textTheme.bodyLarge
                        ?.copyWith(height: 1.5),
                  ),
                ),
              if (summaryTip != null)
                Padding(
                  padding: const EdgeInsets.only(top: 14),
                  child: SelectableText(
                    summaryTip,
                    style: Theme.of(context).textTheme.bodyMedium
                        ?.copyWith(color: colors.onSurfaceVariant, height: 1.5),
                  ),
                ),
            ] else ...[
              for (final visual in [demo].whereType<Widget>()) visual,
              if (stage == 'understand' && widget.exampleText.isNotEmpty)
                MaterialStudyBoard(
                  aspect: widget.aspect,
                  example: widget.exampleText,
                ),
              if (stage == 'try')
                MaterialPracticeBoard(aspect: widget.aspect, body: raw),
              if (lead != null && demo == null) ...[
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: colors.primaryContainer,
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(16),
                      topRight: Radius.circular(22),
                      bottomLeft: Radius.circular(8),
                      bottomRight: Radius.circular(16),
                    ),
                  ),
                  child: SelectableText(
                    lead,
                    style: Theme.of(context).textTheme.titleLarge
                        ?.copyWith(height: 1.4, fontWeight: FontWeight.w700),
                  ),
                ),
                const SizedBox(height: 12),
              ],
              for (final paragraph in _readingParagraphs(rest))
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: SelectableText(
                    paragraph,
                    style: Theme.of(context).textTheme.bodyLarge
                        ?.copyWith(height: 1.65, fontSize: 18),
                  ),
                ),
            ],
            if (widget.showSource &&
                (b['sumber'] != null || b['atribusi'] != null)) ...[
              const SizedBox(height: 10),
              Material(
                type: MaterialType.transparency,
                child: ExpansionTile(
                  tilePadding: EdgeInsets.zero,
                  childrenPadding: EdgeInsets.zero,
                  title: Text(
                    'Lihat sumber bacaan',
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(decoration: TextDecoration.underline),
                  ),
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        '${b['sumber'] ?? ''} ${b['atribusi'] ?? ''}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (kind == 'youtube' || kind == 'video')
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                'Video Pembelajaran',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: colors.primary,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          if (kind == 'image' && bytes != null)
            Image.memory(
              bytes!,
              fit: BoxFit.contain,
              semanticLabel: '${b['alt'] ?? 'Ilustrasi materi'}',
              errorBuilder: (_, _, _) =>
                  const Text('Gambar tidak dapat dibaca.'),
            )
          else ...[
            if (showYoutube &&
                kind == 'youtube' &&
                youtubeId('${b['url']}') != null)
              youtubeEmbed(
                youtubeId('${b['url']}')!,
                onStart: () async {
                  await LearningAudioFocus.claim(this);
                  LearningAudioFocus.setActive(this, true);
                },
                onStop: () => LearningAudioFocus.setActive(this, false),
              ),
            if (video?.value.isInitialized == true)
              AspectRatio(
                aspectRatio: video!.value.aspectRatio,
                child: VideoPlayer(video!),
              ),
            if (kind != 'audio' || b['lampiran_id'] != null)
              OutlinedButton.icon(
                onPressed: busy ? null : load,
                icon: Icon(
                  kind == 'pdf'
                      ? Icons.picture_as_pdf_outlined
                      : playing
                      ? Icons.pause_rounded
                      : Icons.play_arrow_rounded,
                ),
                label: Text(
                  busy
                      ? 'Memuat…'
                      : kind == 'pdf'
                      ? 'Buka PDF'
                      : playing
                      ? 'Jeda'
                      : kind == 'youtube'
                      ? 'Tonton di YouTube'
                      : kind == 'image'
                      ? 'Muat gambar'
                      : 'Putar',
                ),
              )
            else
              const Text('Audio materi belum tersedia.'),
          ],
          if (error.isNotEmpty) Text(error),
          if (b['keterangan'] != null)
            Text(
              '${b['keterangan']}',
              style: Theme.of(context).textTheme.titleSmall,
            ),
          if (b['deskripsi'] != null)
            Text(
              '${b['deskripsi']}',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          if (widget.showSource &&
              (b['sumber'] != null || b['atribusi'] != null))
            Text(
              'Sumber: ${b['sumber'] ?? ''} ${b['atribusi'] ?? ''}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
        ],
      ),
    );
  }
}
