import 'dart:async';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';

import '../../../core/api/bacatepat_api.dart';
import '../../../core/api/learning_session.dart';
import '../../library/material_library_page.dart';
import '../../library/question_editor_page.dart';
import '../../library/question_preview_page.dart';

class StudioPage extends StatefulWidget {
  const StudioPage({super.key, this.initialKind = 'materi'});
  final String initialKind;

  @override
  State<StudioPage> createState() => _StudioPageState();
}

class _StudioPageState extends State<StudioPage> {
  final topic = TextEditingController();
  final objective = TextEditingController();
  final notes = TextEditingController();
  String kind = 'materi', aspect = 'huruf', difficulty = 'dasar';
  String format = 'lengkap', type = 'pilihan_ganda', message = '';
  int grade = 1, count = 3;
  int? requestId, referenceId;
  bool available = false,
      loading = true,
      submitting = false,
      saving = false,
      uploading = false;
  String status = '';
  List<Map<String, dynamic>> history = [], items = [];
  List<dynamic> savedIds = [];
  Map<String, dynamic>? usage;
  List<Map<String, dynamic>> references = [];
  final Map<String, List<Map<String, dynamic>>> referenceCache = {};
  int referenceSerial = 0;
  Timer? poll;

  static const aspects = {
    'huruf': 'Huruf',
    'suku_kata': 'Suku Kata',
    'kata': 'Kata',
    'kalimat': 'Kalimat',
  };
  static const types = {
    'pilihan_ganda': 'Pilihan ganda',
    'jawaban_singkat': 'Jawaban singkat',
    'esai': 'Esai',
    'baca_lisan': 'Baca lisan',
    'pemahaman_audio': 'Pemahaman audio',
    'susun_kata': 'Susun kata',
    'menjodohkan': 'Menjodohkan',
    'benar_salah': 'Benar / salah',
  };

  @override
  void initState() {
    super.initState();
    kind = widget.initialKind;
    _load();
    _loadReferences();
  }

  @override
  void dispose() {
    poll?.cancel();
    topic.dispose();
    objective.dispose();
    notes.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final results = await Future.wait([
        LearningSession.api.request('guru/ai/status'),
        LearningSession.api.request('guru/ai/permintaan'),
      ]);
      if (!mounted) return;
      setState(() {
        available = results[0]['data']?['available'] == true;
        history = List<Map<String, dynamic>>.from(
          results[1]['data'] as List? ?? [],
        );
        loading = false;
      });
    } on ApiError catch (error) {
      if (mounted) {
        setState(() {
          loading = false;
          message = error.message;
        });
      }
    }
  }

  Future<void> _loadReferences() async {
    final ticket = ++referenceSerial;
    final key = '$aspect-$grade';
    if (referenceCache.containsKey(key)) {
      setState(() => references = referenceCache[key]!);
      return;
    }
    try {
      final found = <Map<String, dynamic>>[];
      for (var page = 1; page <= 10; page++) {
        final response = await LearningSession.api.request(
          'guru/materi?status=aktif&aspek=$aspect&tingkat=$grade&page=$page',
        );
        if (!mounted || ticket != referenceSerial) return;
        found.addAll(List<Map<String, dynamic>>.from(response['data'] as List));
        if (response['next_page_url'] == null) break;
      }
      referenceCache[key] = found;
      if (mounted && ticket == referenceSerial) {
        setState(() {
          references = found;
          if (!found.any((item) => item['id'] == referenceId)) {
            referenceId = null;
          }
        });
      }
    } on ApiError catch (error) {
      if (mounted && ticket == referenceSerial) {
        setState(() => message = error.message);
      }
    }
  }

  void _changeScope() {
    referenceId = null;
    references = [];
    _loadReferences();
  }

  Future<void> _open(int id) async {
    poll?.cancel();
    setState(() {
      requestId = id;
      status = 'queued';
      message = '';
      items = [];
    });
    await _check();
  }

  Future<void> _check() async {
    final id = requestId;
    if (id == null || !mounted) return;
    try {
      final data =
          (await LearningSession.api.request('guru/ai/permintaan/$id'))['data']
              as Map<String, dynamic>;
      if (!mounted || requestId != id) return;
      final parameters = data['parameters'] is Map
          ? Map<String, dynamic>.from(data['parameters'] as Map)
          : <String, dynamic>{};
      topic.text = '${parameters['tema'] ?? topic.text}';
      objective.text = '${parameters['tujuan'] ?? objective.text}';
      notes.text = '${parameters['catatan'] ?? notes.text}';
      setState(() {
        kind = data['kind'] as String? ?? kind;
        aspect = parameters['aspek'] as String? ?? aspect;
        grade = (parameters['tingkat'] as num?)?.toInt() ?? grade;
        type = parameters['tipe'] as String? ?? type;
        difficulty = parameters['kesulitan'] as String? ?? difficulty;
        format = parameters['format'] as String? ?? format;
        referenceId = (parameters['referensi_materi_id'] as num?)?.toInt();
        status = data['status'] as String? ?? '';
        items = List<Map<String, dynamic>>.from(data['items'] as List? ?? [])
            .map((item) => _copy(item))
            .toList();
        savedIds = List<dynamic>.from(data['result_ids'] as List? ?? []);
        usage = data['usage'] is Map
            ? Map<String, dynamic>.from(data['usage'] as Map)
            : null;
        message = data['error'] as String? ?? '';
      });
      _loadReferences();
      if (status == 'queued' || status == 'processing') {
        poll = Timer(const Duration(seconds: 3), _check);
      } else {
        _load();
      }
    } on ApiError catch (error) {
      if (mounted && requestId == id) {
        setState(
          () => message =
              '${error.message} Periksa riwayat sebelum membuat permintaan baru.',
        );
      }
    }
  }

  Map<String, dynamic> _copy(Map<String, dynamic> value) => value.map(
    (key, part) => MapEntry(
      key,
      part is Map
          ? _copy(Map<String, dynamic>.from(part))
          : part is List
          ? part
                .map(
                  (entry) => entry is Map
                      ? _copy(Map<String, dynamic>.from(entry))
                      : entry,
                )
                .toList()
          : part,
    ),
  );

  Widget _studentPreview(Map<String, dynamic> item) {
    if (kind == 'soal') {
      final questionType = structuredQuestionTypes.entries
          .firstWhere((entry) => entry.value.$1 == type)
          .key;
      final options = item['opsi_jawaban'] as List? ?? const [];
      final assessment = item['penilaian'] is Map
          ? Map<String, dynamic>.from(item['penilaian'] as Map)
          : <String, dynamic>{};
      final question = questionPreviewFromApi({
        'question_type': questionType,
        'prompt': item['pertanyaan'] ?? '',
        'stimulus_text': item['stimulus'] ?? '',
        'target_text': item['teks_target'],
        'aspect_code': aspect,
        'level': grade,
        'assessment': assessment,
        'options': [
          for (final option in options) {'option_text': option},
        ],
      });
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (assessment['gambar_id'] != null)
            MaterialContentBlock(
              block: {'jenis': 'image', 'lampiran_id': assessment['gambar_id']},
            ),
          if (assessment['audio_id'] != null)
            MaterialContentBlock(
              block: {'jenis': 'audio', 'lampiran_id': assessment['audio_id']},
            ),
          QuestionPreviewBody(question: question),
        ],
      );
    }
    final blocks = List<Map<String, dynamic>>.from(item['blok'] as List? ?? []);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        MaterialIntroduction(
          material: {
            'title': item['judul'] ?? '',
            'description': item['deskripsi'] ?? '',
            'objectives': item['tujuan'] ?? '',
            'aspect_code': aspect,
            'level': grade,
          },
        ),
        for (var index = 0; index < blocks.length; index++)
          MaterialContentBlock(
            block: blocks[index],
            aspect: aspect,
            stageIndex: index,
            exampleText: materialWorkedExample(blocks),
            showSource: false,
          ),
        MaterialSources(blocks: blocks),
      ],
    );
  }

  Future<void> _generate() async {
    if (submitting ||
        uploading ||
        (items.isNotEmpty && savedIds.isEmpty) ||
        topic.text.trim().length < 3 ||
        !available) {
      if (topic.text.trim().length < 3) {
        setState(() => message = 'Isi topik sedikitnya 3 karakter.');
      }
      return;
    }
    setState(() {
      submitting = true;
      message = '';
    });
    try {
      final response = await LearningSession.api.request(
        'guru/ai/$kind',
        body: {
          'aspek': aspect,
          'tingkat': grade,
          'tema': topic.text.trim(),
          'tujuan': objective.text.trim(),
          'catatan': notes.text.trim(),
          'kesulitan': difficulty,
          if (kind == 'materi') 'format': format,
          if (referenceId != null) 'referensi_materi_id': referenceId,
          if (kind == 'soal') ...{'tipe': type, 'jumlah': count},
        },
      );
      if (mounted) await _open((response['data']['id'] as num).toInt());
    } on ApiError catch (error) {
      if (mounted) setState(() => message = error.message);
    } finally {
      if (mounted) setState(() => submitting = false);
    }
  }

  Future<void> _save() async {
    if (saving ||
        uploading ||
        requestId == null ||
        items.isEmpty ||
        savedIds.isNotEmpty) {
      return;
    }
    setState(() {
      saving = true;
      message = '';
    });
    try {
      final response = await LearningSession.api.request(
        'guru/ai/permintaan/$requestId/simpan',
        body: {'items': items},
      );
      if (!mounted) return;
      setState(() {
        savedIds = List<dynamic>.from(response['data']['ids'] as List? ?? []);
        message =
            'Draf tersimpan. Buka bank ${kind == 'materi' ? 'materi' : 'soal'} untuk melanjutkan pengeditan.';
      });
      _load();
    } on ApiError catch (error) {
      if (mounted) setState(() => message = error.message);
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Widget _choice<T>(
    String label,
    T value,
    Map<T, String> values,
    ValueChanged<T> change,
  ) => DropdownButtonFormField<T>(
    key: ValueKey('$label-$value'),
    isExpanded: true,
    initialValue: value,
    decoration: InputDecoration(labelText: label),
    items: values.entries
        .map(
          (entry) =>
              DropdownMenuItem(value: entry.key, child: Text(entry.value)),
        )
        .toList(),
    onChanged: (next) {
      if (next == null) return;
      setState(() => change(next));
      if (label == 'Kelas' || label == 'Fokus pembelajaran') _changeScope();
    },
  );

  Future<void> _uploadAudio(Map<String, dynamic> item) async {
    if (uploading || savedIds.isNotEmpty) return;
    const type = XTypeGroup(
      label: 'Audio soal',
      extensions: ['mp3', 'm4a', 'wav'],
    );
    XFile? file;
    try {
      file = await openFile(acceptedTypeGroups: [type]);
    } catch (_) {
      if (mounted) {
        setState(
          () => message = 'Pemilih berkas belum dapat dibuka. Coba lagi.',
        );
      }
      return;
    }
    if (file == null || !mounted) return;
    final mime = switch (file.name.split('.').last.toLowerCase()) {
      'mp3' => 'audio/mpeg',
      'm4a' => 'audio/mp4',
      'wav' => 'audio/wav',
      _ => null,
    };
    if (mime == null) {
      setState(() => message = 'Pilih MP3, M4A, atau WAV.');
      return;
    }
    setState(() {
      uploading = true;
      message = 'Mengunggah audio…';
    });
    try {
      if (await file.length() > 20 * 1024 * 1024) {
        throw const FormatException('Audio maksimal 20 MB.');
      }
      final id = await LearningSession.api.uploadLearningAttachment(
        await file.readAsBytes(),
        file.name,
        mime,
      );
      if (mounted) {
        setState(() {
          item['penilaian'] ??= <String, dynamic>{};
          (item['penilaian'] as Map<String, dynamic>)['audio_id'] = id;
          message = 'Audio tersimpan. Periksa kembali sebelum menyimpan soal.';
        });
      }
    } on ApiError catch (error) {
      if (mounted) setState(() => message = error.message);
    } on FormatException catch (error) {
      if (mounted) setState(() => message = error.message);
    } finally {
      if (mounted) setState(() => uploading = false);
    }
  }

  List<Widget> _editFields(Map<String, dynamic> data, String prefix) {
    final fields = <Widget>[];
    for (final entry in data.entries) {
      if (entry.key == 'jenis' ||
          entry.key == 'tipe' ||
          entry.key == 'audio_id') {
        continue;
      }
      final label = '$prefix${entry.key.replaceAll('_', ' ')}';
      if (entry.value is String) {
        fields.add(
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: TextFormField(
              key: ValueKey('$requestId-$label'),
              initialValue: entry.value as String,
              maxLines: entry.key == 'teks' || entry.key == 'pertanyaan'
                  ? 3
                  : 1,
              enabled: savedIds.isEmpty,
              decoration: InputDecoration(labelText: label),
              onChanged: (value) => setState(() => data[entry.key] = value),
            ),
          ),
        );
      } else if (entry.value is Map) {
        fields.addAll(
          _editFields(entry.value as Map<String, dynamic>, '$label · '),
        );
      } else if (entry.value is List) {
        for (final (index, value) in (entry.value as List).indexed) {
          if (value is Map) {
            fields.addAll(
              _editFields(
                value.cast<String, dynamic>(),
                '$label ${index + 1} · ',
              ),
            );
          } else if (value is String) {
            fields.add(
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: TextFormField(
                  key: ValueKey('$requestId-$label-$index'),
                  initialValue: value,
                  enabled: savedIds.isEmpty,
                  decoration: InputDecoration(labelText: '$label ${index + 1}'),
                  onChanged: (next) =>
                      setState(() => (entry.value as List)[index] = next),
                ),
              ),
            );
          }
        }
      }
    }
    return fields;
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ListView(
      padding: const EdgeInsets.all(18),
      children: [
        Text(
          'Studio Kreasi',
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const SizedBox(height: 6),
        const Text('Rancang, tinjau, lalu simpan sebagai draf.'),
        const SizedBox(height: 20),
        SegmentedButton<String>(
          segments: const [
            ButtonSegment(
              value: 'materi',
              label: Text('Buat Materi'),
              icon: Icon(Icons.menu_book_outlined),
            ),
            ButtonSegment(
              value: 'soal',
              label: Text('Buat Soal'),
              icon: Icon(Icons.quiz_outlined),
            ),
          ],
          selected: {kind},
          onSelectionChanged:
              status == 'queued' ||
                  status == 'processing' ||
                  (items.isNotEmpty && savedIds.isEmpty)
              ? null
              : (value) => setState(() {
                  kind = value.first;
                  items = [];
                  requestId = null;
                  status = '';
                }),
        ),
        const SizedBox(height: 16),
        _choice('Kelas', grade, const {
          1: 'Kelas 1 SD',
          2: 'Kelas 2 SD',
          3: 'Kelas 3 SD',
        }, (value) => grade = value),
        const SizedBox(height: 12),
        _choice(
          'Fokus pembelajaran',
          aspect,
          aspects,
          (value) => aspect = value,
        ),
        const SizedBox(height: 12),
        _choice('Kesulitan', difficulty, const {
          'dasar': 'Dasar',
          'menengah': 'Menengah',
          'lanjutan': 'Lanjutan',
        }, (value) => difficulty = value),
        const SizedBox(height: 12),
        if (kind == 'materi')
          _choice('Bentuk materi', format, const {
            'lengkap': 'Lengkap',
            'ringkas': 'Ringkas',
            'contoh': 'Contoh',
            'cerita': 'Cerita',
          }, (value) => format = value),
        if (kind == 'soal') ...[
          _choice('Jenis soal', type, types, (value) => type = value),
          const SizedBox(height: 12),
          _choice('Jumlah soal', count, const {
            1: '1',
            2: '2',
            3: '3',
            4: '4',
            5: '5',
            6: '6',
            7: '7',
            8: '8',
            9: '9',
            10: '10',
          }, (value) => count = value),
        ],
        const SizedBox(height: 12),
        TextField(
          controller: topic,
          maxLength: 120,
          decoration: const InputDecoration(labelText: 'Topik pembelajaran'),
        ),
        TextField(
          controller: objective,
          maxLength: 500,
          maxLines: 2,
          decoration: const InputDecoration(labelText: 'Tujuan (opsional)'),
        ),
        TextField(
          controller: notes,
          maxLength: 1000,
          maxLines: 2,
          decoration: const InputDecoration(labelText: 'Catatan (opsional)'),
        ),
        DropdownButtonFormField<int?>(
          key: ValueKey('reference-$aspect-$grade-$referenceId'),
          isExpanded: true,
          initialValue: references.any((item) => item['id'] == referenceId)
              ? referenceId
              : null,
          decoration: const InputDecoration(
            labelText: 'Materi aktif sebagai referensi (opsional)',
          ),
          items: [
            const DropdownMenuItem<int?>(
              value: null,
              child: Text('Tanpa referensi'),
            ),
            for (final material in references)
              DropdownMenuItem<int?>(
                value: (material['id'] as num).toInt(),
                child: Text('${material['title']}'),
              ),
          ],
          onChanged: (value) => setState(() => referenceId = value),
        ),
        const Padding(
          padding: EdgeInsets.only(top: 6),
          child: Text(
            'Hanya materi aktif milik Anda dengan kelas dan aspek yang sesuai.',
          ),
        ),
        const SizedBox(height: 8),
        FilledButton.icon(
          onPressed:
              available &&
                  !submitting &&
                  !uploading &&
                  (items.isEmpty || savedIds.isNotEmpty) &&
                  status != 'queued' &&
                  status != 'processing'
              ? _generate
              : null,
          icon: const Icon(Icons.auto_awesome_outlined),
          label: Text(submitting ? 'Mengirim permintaan…' : 'Buat draf'),
        ),
        if (!available)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              loading
                  ? 'Memeriksa Studio Kreasi…'
                  : 'Generasi AI belum tersedia. Riwayat tetap dapat dibuka.',
              style: TextStyle(color: scheme.onSurfaceVariant),
            ),
          ),
        if (message.isNotEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Text(
              message,
              style: TextStyle(color: scheme.onSurfaceVariant),
            ),
          ),
        const SizedBox(height: 20),
        Text('Pratinjau draf', style: Theme.of(context).textTheme.titleLarge),
        if (status == 'queued' || status == 'processing')
          const Padding(
            padding: EdgeInsets.all(16),
            child: LinearProgressIndicator(),
          ),
        for (final (index, item) in items.indexed)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    '${kind == 'materi' ? 'Materi' : 'Soal'} ${index + 1}',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 12),
                  ..._editFields(item, ''),
                  if (kind == 'soal' && type == 'pemahaman_audio') ...[
                    OutlinedButton.icon(
                      onPressed: uploading || savedIds.isNotEmpty
                          ? null
                          : () => _uploadAudio(item),
                      icon: const Icon(Icons.audio_file_outlined),
                      label: Text(
                        uploading ? 'Mengunggah audio…' : 'Pilih audio soal',
                      ),
                    ),
                    Text(
                      (item['penilaian'] as Map?)?['audio_id'] == null
                          ? 'Audio belum tersedia. Unggah audio sendiri sebelum menyimpan.'
                          : 'Audio soal tersedia.',
                    ),
                  ],
                  ExpansionTile(
                    tilePadding: EdgeInsets.zero,
                    title: const Text('Pratinjau siswa'),
                    children: [_studentPreview(item)],
                  ),
                ],
              ),
            ),
          ),
        if (usage != null)
          Text(
            'Token masuk ${usage!['input_tokens'] ?? '—'} · keluar ${usage!['output_tokens'] ?? '—'} · total ${usage!['total_tokens'] ?? '—'}',
          ),
        if (items.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: FilledButton(
              onPressed: savedIds.isEmpty && !saving && !uploading
                  ? _save
                  : null,
              child: Text(
                savedIds.isNotEmpty
                    ? 'Tersimpan sebagai draf'
                    : saving
                    ? 'Menyimpan…'
                    : 'Simpan sebagai draf',
              ),
            ),
          ),
        const SizedBox(height: 24),
        Text('Riwayat draf', style: Theme.of(context).textTheme.titleLarge),
        for (final entry in history)
          ListTile(
            title: Text(
              '#${entry['id']} · ${entry['kind'] == 'materi' ? 'Materi' : 'Soal'}',
            ),
            subtitle: Text('${entry['status']}'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _open((entry['id'] as num).toInt()),
          ),
      ],
    );
  }
}
