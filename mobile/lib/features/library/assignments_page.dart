import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/api/learning_session.dart';
import '../../core/api/public_question_data.dart';
import '../../core/components/audio_settings_button.dart';
import '../../core/components/theme_toggle.dart';
import '../../core/audio/recording_request.dart';
import '../teacher/teacher_demo_store.dart';
import '../student/learning_narration_button.dart';
import 'question_editor_page.dart' show structuredQuestionTypes;
import 'structured_answer.dart';

class EssayAssessmentListPage extends StatefulWidget {
  const EssayAssessmentListPage({super.key});
  @override
  State<EssayAssessmentListPage> createState() => _EssayAssessmentListState();
}

class _EssayAssessmentListState extends State<EssayAssessmentListPage> {
  late Future<Map<String, dynamic>> request;
  @override
  void initState() {
    super.initState();
    request = LearningSession.api.request('guru/penilaian-esai');
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Penilaian esai')),
    body: FutureBuilder<Map<String, dynamic>>(
      future: request,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: TextButton(
              onPressed: () => setState(
                () => request = LearningSession.api.request(
                  'guru/penilaian-esai',
                ),
              ),
              child: const Text('Belum dapat dimuat. Coba lagi'),
            ),
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final rows = assignmentRows(snapshot.data!['data']);
        return ListView(
          padding: const EdgeInsets.all(22),
          children: [
            if (rows.isEmpty) const Text('Tidak ada esai menunggu penilaian.'),
            for (final row in rows)
              ListTile(
                title: Text('${row['name']}'),
                subtitle: Text(
                  '${row['kind'] == 'practice' ? 'Latihan mandiri' : 'Diagnostik'} · ${assignmentDateLabel(row['finished_at'])}',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () async {
                  await Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => AssignmentAssessmentPage(
                        id: row['id'] as int,
                        kind: row['kind'] as String,
                      ),
                    ),
                  );
                  if (mounted) {
                    setState(
                      () => request = LearningSession.api.request(
                        'guru/penilaian-esai',
                      ),
                    );
                  }
                },
              ),
          ],
        );
      },
    ),
  );
}

class AssignmentReminder extends StatefulWidget {
  const AssignmentReminder({super.key});
  @override
  State<AssignmentReminder> createState() => _AssignmentReminderState();
}

class _AssignmentReminderState extends State<AssignmentReminder> {
  late final Future<Map<String, dynamic>> request;
  @override
  void initState() {
    super.initState();
    request = LearningSession.api.request('siswa/tugas?upcoming=1');
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Map<String, dynamic>>(
    future: request,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return TextButton(
          onPressed: () => Navigator.pushNamed(context, '/siswa/tugas'),
          child: const Text('Pengingat belum dimuat. Buka tugas'),
        );
      }
      if (!snapshot.hasData) return const SizedBox.shrink();
      final rows = assignmentRows(snapshot.data!['data']);
      if (rows.isEmpty) return const SizedBox.shrink();
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Tugas dari Guru',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            for (final row in rows)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text('${row['title']}'),
                subtitle: Text(assignmentDateLabel(row['deadline_at'])),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => AssignmentDetailPage(id: row['id'] as int),
                  ),
                ),
              ),
          ],
        ),
      );
    },
  );
}

class AssignmentRunnerPage extends StatefulWidget {
  const AssignmentRunnerPage({super.key, required this.id});
  final int id;
  @override
  State<AssignmentRunnerPage> createState() => _AssignmentRunnerState();
}

class _AssignmentRunnerState extends State<AssignmentRunnerPage> {
  List<Map<String, dynamic>> rows = [];
  int index = 0;
  bool loading = true, busy = false;
  String? error;
  DateTime? expiry;
  Duration serverOffset = Duration.zero;
  bool allowExit = false;
  Timer? clock, debounce;
  Map<String, dynamic>? dirtyRow;
  String? dirtyValue;
  int draftRevision = 0;
  Future<void> saving = Future<void>.value();
  void changed(Map<String, dynamic> row, String value) {
    draftRevision++;
    debounce?.cancel();
    dirtyRow = row;
    dirtyValue = value;
    {
      debounce = Timer(const Duration(milliseconds: 700), () {
        flush().catchError((Object e) {
          if (mounted) setState(() => error = '$e');
        });
      });
    }
  }

  Future<void> flush() async {
    debounce?.cancel();
    final row = dirtyRow, value = dirtyValue;
    final revision = draftRevision;
    if (row != null && value != null && !expired) {
      dirtyRow = null;
      dirtyValue = null;
      try {
        await save(row, value);
      } catch (e) {
        if (revision == draftRevision) {
          dirtyRow = row;
          dirtyValue = value;
        }
        rethrow;
      }
    }
    await saving;
  }

  Future<void> move(int delta) async {
    try {
      await flush();
      if (mounted) setState(() => index += delta);
    } catch (e) {
      if (mounted) {
        setState(
          () => error = studentRequestMessage(e, action: 'menyimpan jawaban'),
        );
      }
    }
  }

  @override
  void initState() {
    super.initState();
    load();
    clock = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && expiry != null) setState(() {});
    });
  }

  @override
  void dispose() {
    clock?.cancel();
    debounce?.cancel();
    super.dispose();
  }

  bool get expired =>
      expiry != null && !DateTime.now().add(serverOffset).isBefore(expiry!);
  Future<void> load() async {
    try {
      final data =
          (await LearningSession.api.request(
                'siswa/latihan/hasil/${widget.id}/soal',
              ))['data']
              as Map;
      if (data['status'] != 'in_progress') {
        if (mounted) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute<void>(
              builder: (_) => AssignmentResultPage(id: widget.id),
            ),
          );
        }
        return;
      }
      serverOffset = (assignmentDate(data['waktu_server']) ?? DateTime.now())
          .difference(DateTime.now());
      final items = assignmentRows(data['soal']);
      for (final row in items) {
        row['penilaian'] = publicQuestionRules(row['penilaian']);
      }
      if (mounted) {
        setState(() {
          rows = items;
          expiry = assignmentDate(data['batas_waktu']);
          error = null;
          loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          error = studentRequestMessage(e, action: 'memuat tugas');
          loading = false;
        });
      }
    }
  }

  Future<void> save(Map<String, dynamic> row, String value) {
    final operation = saving.catchError((Object _) {}).then<void>((_) async {
      if (row['jawaban'] == value) return;
      await persist(row, value);
    });
    saving = operation;
    return operation;
  }

  Future<void> persist(Map<String, dynamic> row, String value) async {
    setState(() => busy = true);
    try {
      final result = await LearningSession.api.request(
        'siswa/latihan/${widget.id}/jawaban',
        method: 'POST',
        body: {
          'soal_id': row['soal_id'],
          'jawaban': value,
          'versi': row['versi'] ?? 0,
          'draf': true,
        },
      );
      row['jawaban'] = value;
      row['terkirim'] = result['terjawab'] == true;
      row['versi'] = result['versi'] ?? ((row['versi'] as int? ?? 0) + 1);
      if (mounted) setState(() => error = null);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> finish() async {
    try {
      await flush();
    } catch (e) {
      if (mounted) {
        setState(
          () => error = studentRequestMessage(e, action: 'menyimpan jawaban'),
        );
      }
      return;
    }
    if (!mounted) return;
    final yes = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Kumpulkan tugas?'),
        content: Text(
          '${rows.where((r) => r['terkirim'] == true).length} dari ${rows.length} jawaban tersimpan. Setelah dikumpulkan, jawaban tidak dapat diubah.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Periksa lagi'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Kumpulkan'),
          ),
        ],
      ),
    );
    if (yes != true || !mounted) return;
    setState(() => busy = true);
    try {
      await LearningSession.api.request(
        'siswa/latihan/${widget.id}/selesai',
        method: 'POST',
        body: {},
      );
      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute<void>(
            builder: (_) => AssignmentResultPage(id: widget.id),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(
          () => error = studentRequestMessage(e, action: 'mengumpulkan tugas'),
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final row = rows.isEmpty ? null : rows[index];
    final q = row == null
        ? null
        : DemoQuestion(
            id: row['soal_id'] as int,
            prompt: '${row['pertanyaan']}',
            aspect: '${row['aspek'] ?? 'kata'}',
            level: 1,
            type:
                structuredQuestionTypes[row['tipe']]?.$2 ??
                'Jenis belum dikenal',
            choices: List<String>.from(row['opsi'] as List? ?? []),
            assessment: publicQuestionRules(row['penilaian']),
            response: row['jawaban'] as String?,
            targetText: row['teks_target'] as String?,
          );
    return PopScope(
      canPop: allowExit,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        try {
          await flush();
          if (mounted) {
            setState(() => allowExit = true);
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) Navigator.pop(context);
            });
          }
        } catch (e) {
          if (mounted) setState(() => error = '$e');
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Tugas belajar'),
          actions: const [AudioSettingsButton(), ThemeToggle()],
        ),
        body: loading
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.all(22),
                children: [
                  if (error != null) ...[
                    Text(
                      error!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                    TextButton(
                      onPressed: load,
                      child: const Text('Muat ulang jawaban tersimpan'),
                    ),
                  ],
                  if (expiry != null)
                    Text(
                      expired
                          ? 'Waktu pengerjaan berakhir'
                          : 'Sisa waktu: ${expiry!.difference(DateTime.now().add(serverOffset)).inMinutes} menit',
                    ),
                  if (q != null) ...[
                    Text('Soal ${index + 1} dari ${rows.length}'),
                    const SizedBox(height: 12),
                    LinearProgressIndicator(value: (index + 1) / rows.length),
                    const SizedBox(height: 24),
                    Text(
                      q.prompt,
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 16),
                    QuestionAttachments(question: q),
                    LearningNarrationButton(
                      key: ValueKey('narration-${q.id}'),
                      autoPlay:
                          q.type != 'Baca lisan' &&
                          q.assessment['allow_audio_instruction'] != false,
                      path:
                          'learning-audio/practice/${q.id}/instruction?attempt=${widget.id}',
                    ),
                    if ('${row!['stimulus'] ?? ''}'.isNotEmpty &&
                        q.assessment['audio_id'] == null)
                      LearningNarrationButton(
                        key: ValueKey('narration-stimulus-${q.id}'),
                        path:
                            'learning-audio/practice/${q.id}/question?attempt=${widget.id}',
                        label: 'Dengarkan bunyinya',
                      ),
                    const SizedBox(height: 24),
                    if (structuredAnswerTypes.contains(q.type))
                      StructuredAnswer(
                        key: ValueKey(q.id),
                        question: q,
                        submitted: expired,
                        onChanged: (value) => changed(row, value),
                        onSubmit: (value) => save(row, value),
                      )
                    else if (row['tipe'] == 'oral_reading') ...[
                      Text(q.targetText ?? q.prompt),
                      FilledButton.icon(
                        onPressed: busy || expired || row['terkirim'] == true
                            ? null
                            : () async {
                                await Navigator.pushNamed(
                                  context,
                                  '/siswa/rekaman',
                                  arguments: RecordingRequest(
                                    questionId: q.id,
                                    attemptId: widget.id,
                                    targetText: q.targetText ?? q.prompt,
                                  ),
                                );
                                load();
                              },
                        icon: const Icon(Icons.mic),
                        label: Text(
                          row['terkirim'] == true
                              ? 'Rekaman sudah dikirim'
                              : 'Rekam bacaan',
                        ),
                      ),
                    ] else ...[
                      for (final choice in q.choices)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: OutlinedButton(
                            onPressed:
                                busy || expired || row['terkirim'] == true
                                ? null
                                : () async {
                                    try {
                                      await save(row, choice);
                                    } catch (e) {
                                      if (mounted) setState(() => error = '$e');
                                    }
                                  },
                            child: Row(
                              children: [
                                Icon(
                                  row['jawaban'] == choice
                                      ? Icons.check_circle
                                      : Icons.radio_button_unchecked,
                                ),
                                const SizedBox(width: 12),
                                Expanded(child: Text(choice)),
                              ],
                            ),
                          ),
                        ),
                    ],
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Expanded(
                          child: TextButton(
                            onPressed: index > 0 && !busy
                                ? () => move(-1)
                                : null,
                            child: const Text('Sebelumnya'),
                          ),
                        ),
                        Expanded(
                          child: TextButton(
                            onPressed: index < rows.length - 1 && !busy
                                ? () => move(1)
                                : null,
                            child: const Text('Berikutnya'),
                          ),
                        ),
                      ],
                    ),
                    FilledButton(
                      onPressed: busy ? null : finish,
                      child: const Text('Periksa dan kumpulkan'),
                    ),
                  ],
                ],
              ),
      ),
    );
  }
}

class AssignmentResultPage extends StatelessWidget {
  const AssignmentResultPage({super.key, required this.id});
  final int id;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Hasil tugas')),
    body: FutureBuilder<Map<String, dynamic>>(
      future: LearningSession.api.request('siswa/hasil-tugas/$id'),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: Text(
              studentRequestMessage(
                snapshot.error!,
                action: 'memuat hasil tugas',
              ),
            ),
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final data = snapshot.data!['data'] as Map;
        return ListView(
          padding: const EdgeInsets.all(22),
          children: [
            Text(
              data['skor'] == null
                  ? 'Menunggu penilaian guru'
                  : 'Nilai: ${data['skor']}',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            for (final answer in assignmentRows(data['jawaban']))
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text('${answer['prompt_snapshot']}'),
                subtitle: Text(
                  '${answer['teacher_feedback'] ?? 'Belum ada komentar'}',
                ),
                trailing: Text('${answer['score'] ?? '—'}'),
              ),
          ],
        );
      },
    ),
  );
}

class AssignmentAssessmentPage extends StatefulWidget {
  const AssignmentAssessmentPage({super.key, required this.id, this.kind});
  final int id;
  final String? kind;
  @override
  State<AssignmentAssessmentPage> createState() => _AssignmentAssessmentState();
}

class _AssignmentAssessmentState extends State<AssignmentAssessmentPage> {
  Map<String, dynamic>? data;
  String? error;
  bool busy = false, publish = false;
  final scores = <int, TextEditingController>{},
      comments = <int, TextEditingController>{};
  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  void dispose() {
    for (final c in [...scores.values, ...comments.values]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> load() async {
    try {
      final value = Map<String, dynamic>.from(
        (await LearningSession.api.request(
              widget.kind == null
                  ? 'guru/penilaian-tugas/${widget.id}'
                  : 'guru/penilaian-esai/${widget.kind}/${widget.id}',
            ))['data']
            as Map,
      );
      for (final a in assignmentRows(
        value['answers'],
      ).where((a) => a['question_type'] == 'essay')) {
        scores.putIfAbsent(
          a['id'] as int,
          () => TextEditingController(text: '${a['score'] ?? ''}'),
        );
        comments.putIfAbsent(
          a['id'] as int,
          () => TextEditingController(text: '${a['teacher_feedback'] ?? ''}'),
        );
      }
      if (mounted) setState(() => data = value);
    } catch (e) {
      if (mounted) setState(() => error = '$e');
    }
  }

  Future<void> save() async {
    setState(() => busy = true);
    try {
      await LearningSession.api.request(
        widget.kind == null
            ? 'guru/penilaian-tugas/${widget.id}'
            : 'guru/penilaian-esai/${widget.kind}/${widget.id}',
        method: 'PUT',
        body: {
          'nilai': [
            for (final id in scores.keys)
              {
                'jawaban_id': id,
                'skor': num.tryParse(scores[id]!.text),
                'komentar': comments[id]!.text,
              },
          ],
          'terbitkan': publish,
        },
      );
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) setState(() => error = '$e');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Penilaian tugas')),
    body: ListView(
      padding: const EdgeInsets.all(22),
      children: [
        if (error != null) Text(error!),
        if (data == null && error == null)
          const Center(child: CircularProgressIndicator()),
        if (data != null) ...[
          Text(
            '${(data!['attempt'] as Map)['title']}',
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          for (final a in assignmentRows(data!['answers'])) ...[
            const Divider(height: 32),
            Text(
              '${a['prompt_snapshot']}',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            Text(
              '${a['response_text'] ?? a['selected_answer'] ?? 'Belum dijawab'}',
            ),
            if (a['question_type'] == 'essay') ...[
              Text(
                'Rubrik: ${(a['assessment_snapshot'] as Map?)?['rubrik'] ?? 'Tidak tersedia'}',
              ),
              TextField(
                controller: scores[a['id']],
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Nilai (0–100)'),
              ),
              TextField(
                controller: comments[a['id']],
                maxLines: 3,
                decoration: const InputDecoration(labelText: 'Komentar guru'),
              ),
            ] else if (a['recording_id'] != null)
              TextButton.icon(
                onPressed: () async {
                  await Navigator.pushNamed(
                    context,
                    '/guru/rekaman',
                    arguments: a['recording_id'],
                  );
                  load();
                },
                icon: const Icon(Icons.headphones),
                label: const Text('Dengarkan dan nilai rekaman'),
              )
            else
              Text('Nilai: ${a['score'] ?? 'Belum dinilai'}'),
          ],
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Terbitkan hasil kepada siswa'),
            value: publish,
            onChanged: busy ? null : (v) => setState(() => publish = v!),
          ),
          FilledButton(
            onPressed: busy ? null : save,
            child: Text(busy ? 'Menyimpan…' : 'Simpan penilaian'),
          ),
        ],
      ],
    ),
  );
}

const assignmentStates = {
  'draft': 'Draf',
  'scheduled': 'Terjadwal',
  'active': 'Aktif',
  'closed': 'Ditutup',
  'archived': 'Diarsipkan',
  'in_progress': 'Sedang dikerjakan',
  'waiting_teacher': 'Menunggu penilaian',
  'completed': 'Sudah dinilai',
};
DateTime? assignmentDate(dynamic value) => value == null
    ? null
    : DateTime.tryParse(
        '$value'.contains('Z') || RegExp(r'[+-]\d\d:\d\d$').hasMatch('$value')
            ? '$value'
            : '${'$value'.replaceFirst(' ', 'T')}Z',
      )?.toLocal();
String assignmentDateLabel(dynamic value) {
  final date = assignmentDate(value);
  return date == null
      ? 'Tanpa tenggat'
      : '${date.day}/${date.month}/${date.year} ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
}

String? assignmentUtc(DateTime? value) =>
    value?.toUtc().toIso8601String().replaceFirst(RegExp(r'\.\d+Z$'), '+00:00');
List<Map<String, dynamic>> assignmentRows(dynamic value) =>
    List<Map<String, dynamic>>.from(value as List? ?? []);

class AssignmentListPage extends StatefulWidget {
  const AssignmentListPage({super.key, this.teacher = false});
  final bool teacher;
  @override
  State<AssignmentListPage> createState() => _AssignmentListState();
}

class _AssignmentListState extends State<AssignmentListPage> {
  List<Map<String, dynamic>>? rows;
  String? error;
  int page = 1;
  bool next = false;
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      final response = await LearningSession.api.request(
        '${widget.teacher ? 'guru' : 'siswa'}/tugas?page=$page',
      );
      if (mounted) {
        setState(() {
          rows = assignmentRows(response['data']);
          next = response['next_page_url'] != null;
          error = null;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(
          () => error = studentRequestMessage(e, action: 'memuat daftar tugas'),
        );
      }
    }
  }

  String _studentGroup(Map<String, dynamic> task) {
    final state = (task['latest_attempt'] as Map?)?['status'];
    return switch (state) {
      'in_progress' => 'Sedang dikerjakan',
      'waiting_teacher' => 'Menunggu penilaian',
      'completed' => 'Selesai',
      _ => 'Perlu dikerjakan',
    };
  }

  @override
  Widget build(BuildContext context) {
    final grouped = widget.teacher
        ? <Map<String, dynamic>>[]
        : [...(rows ?? [])];
    grouped.sort((a, b) {
      final left =
              DateTime.tryParse('${a['deadline_at'] ?? ''}')
                  ?.millisecondsSinceEpoch ??
              253402300800000,
          right =
              DateTime.tryParse('${b['deadline_at'] ?? ''}')
                  ?.millisecondsSinceEpoch ??
              253402300800000;
      return left.compareTo(right);
    });
    final sections = widget.teacher
        ? [
            for (final status in const [
              'draft',
              'scheduled',
              'active',
              'closed',
              'archived',
            ])
              ...(rows ?? []).where((task) => task['status'] == status),
          ]
        : [
            for (final name in const [
              'Perlu dikerjakan',
              'Sedang dikerjakan',
              'Menunggu penilaian',
              'Selesai',
            ])
              ...grouped.where((task) => _studentGroup(task) == name),
          ];
    return ListView(
      padding: const EdgeInsets.all(22),
      children: [
        Text(
          widget.teacher ? 'Tugas kelas' : 'Tugas dari Guru',
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const SizedBox(height: 16),
        if (widget.teacher)
          FilledButton.icon(
            onPressed: () async {
              await Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => const AssignmentEditorPage(),
                ),
              );
              load();
            },
            icon: const Icon(Icons.add),
            label: const Text('Buat tugas'),
          )
        else
          Wrap(
            spacing: 8,
            children: [
              OutlinedButton(
                onPressed: () =>
                    Navigator.pushReplacementNamed(context, '/siswa/latihan'),
                child: const Text('Latihan Mandiri'),
              ),
              const Chip(label: Text('Tugas dari Guru')),
            ],
          ),
        if (widget.teacher)
          TextButton.icon(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute<void>(
                builder: (_) => const EssayAssessmentListPage(),
              ),
            ),
            icon: const Icon(Icons.rate_review_outlined),
            label: const Text('Esai latihan dan diagnostik'),
          ),
        if (error != null) ...[
          Text(error!),
          TextButton(onPressed: load, child: const Text('Coba lagi')),
        ] else if (rows == null)
          const Center(child: CircularProgressIndicator())
        else if (rows!.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 24),
            child: Text('Belum ada tugas yang tersedia.'),
          ),
        for (final (index, task) in sections.indexed) ...[
          if (widget.teacher &&
              (index == 0 || sections[index - 1]['status'] != task['status']))
            Padding(
              padding: const EdgeInsets.only(top: 18, bottom: 5),
              child: Text(
                assignmentStates[task['status']] ?? 'Status lain',
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
          if (!widget.teacher &&
              (index == 0 ||
                  _studentGroup(sections[index - 1]) != _studentGroup(task)))
            Padding(
              padding: const EdgeInsets.only(top: 18, bottom: 5),
              child: Text(
                _studentGroup(task),
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
          ListTile(
            contentPadding: const EdgeInsets.symmetric(vertical: 12),
            title: Text('${task['title']}'),
            subtitle: Text(
              '${task['question_count']} soal · ${assignmentDateLabel(task['deadline_at'])}\n${widget.teacher ? TeacherDemoStore.instance.className((task['class_id'] as num).toInt()) : (assignmentStates[(task['latest_attempt'] as Map?)?['status']] ?? 'Belum dikerjakan')}',
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () async {
              await Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => AssignmentDetailPage(
                    id: task['id'] as int,
                    teacher: widget.teacher,
                  ),
                ),
              );
              load();
            },
          ),
        ],
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          runSpacing: 6,
          children: [
            TextButton(
              onPressed: page > 1
                  ? () {
                      page--;
                      load();
                    }
                  : null,
              child: const Text('Sebelumnya'),
            ),
            Text('Halaman $page'),
            TextButton(
              onPressed: next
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
    );
  }
}

class AssignmentDetailPage extends StatefulWidget {
  const AssignmentDetailPage({
    super.key,
    required this.id,
    this.teacher = false,
  });
  final int id;
  final bool teacher;
  @override
  State<AssignmentDetailPage> createState() => _AssignmentDetailState();
}

class _AssignmentDetailState extends State<AssignmentDetailPage> {
  Map<String, dynamic>? task;
  List<Map<String, dynamic>> submissions = [];
  String? error;
  bool busy = false;
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      final result = await LearningSession.api.request(
        '${widget.teacher ? 'guru' : 'siswa'}/tugas/${widget.id}',
      );
      final students = widget.teacher
          ? assignmentRows(
              (await LearningSession.api.request(
                'guru/tugas/${widget.id}/pengumpulan',
              ))['data'],
            )
          : <Map<String, dynamic>>[];
      if (mounted) {
        setState(() {
          task = Map<String, dynamic>.from(result['data'] as Map);
          submissions = students;
          error = null;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(
          () => error = studentRequestMessage(e, action: 'memuat tugas'),
        );
      }
    }
  }

  Future<void> start() async {
    setState(() => busy = true);
    try {
      final data =
          (await LearningSession.api.request(
                'siswa/tugas/${widget.id}/mulai',
                method: 'POST',
                body: {},
              ))['data']
              as Map;
      if (!mounted) return;
      await Navigator.push(
        context,
        MaterialPageRoute<void>(
          builder: (_) => AssignmentRunnerPage(id: data['hasil_id'] as int),
        ),
      );
      load();
    } catch (e) {
      if (mounted) {
        setState(
          () => error = studentRequestMessage(e, action: 'memulai tugas'),
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = task;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Tugas belajar'),
        actions: const [ThemeToggle()],
      ),
      body: ListView(
        padding: const EdgeInsets.all(22),
        children: [
          if (t == null && error == null)
            const Center(child: CircularProgressIndicator()),
          if (error != null) ...[
            Text(error!),
            TextButton(onPressed: load, child: const Text('Coba lagi')),
          ],
          if (t != null) ...[
            Text(
              '${t['title']}',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 16),
            Text('${t['instructions'] ?? 'Baca setiap soal dengan teliti.'}'),
            const SizedBox(height: 16),
            Text('Tenggat: ${assignmentDateLabel(t['deadline_at'])}'),
            Text(
              'Durasi: ${t['duration_minutes'] ?? 'Tidak dibatasi'}${t['duration_minutes'] == null ? '' : ' menit'}',
            ),
            Text(
              '${t['attempt_limit']} kesempatan · Terlambat ${t['allow_late'] == 1 ? 'diizinkan' : 'tidak diizinkan'}',
            ),
            const SizedBox(height: 24),
            if (!widget.teacher && t['latest_attempt'] != null)
              OutlinedButton(
                onPressed: () async {
                  final last = t['latest_attempt'] as Map;
                  await Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => last['status'] == 'in_progress'
                          ? AssignmentRunnerPage(id: last['id'] as int)
                          : AssignmentResultPage(id: last['id'] as int),
                    ),
                  );
                  load();
                },
                child: Text(
                  (t['latest_attempt'] as Map)['status'] == 'in_progress'
                      ? 'Lanjutkan jawaban tersimpan'
                      : 'Lihat hasil terakhir',
                ),
              ),
            if (!widget.teacher)
              FilledButton(
                onPressed: busy ? null : start,
                child: Text(busy ? 'Menyiapkan…' : 'Mulai / lanjutkan tugas'),
              ),
            if (widget.teacher) ...[
              if (t['status'] == 'draft')
                FilledButton(
                  onPressed: () async {
                    await Navigator.push(
                      context,
                      MaterialPageRoute<void>(
                        builder: (_) => AssignmentEditorPage(id: widget.id),
                      ),
                    );
                    load();
                  },
                  child: const Text('Ubah / terbitkan tugas'),
                ),
              if (t['status'] != 'draft')
                OutlinedButton(
                  onPressed: () async {
                    final yes = await showDialog<bool>(
                      context: context,
                      builder: (dialog) => AlertDialog(
                        title: const Text('Tutup tugas?'),
                        content: const Text(
                          'Siswa tidak dapat menambah jawaban. Jawaban tersimpan tetap dapat dikumpulkan.',
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(dialog, false),
                            child: const Text('Batal'),
                          ),
                          FilledButton(
                            onPressed: () => Navigator.pop(dialog, true),
                            child: const Text('Tutup tugas'),
                          ),
                        ],
                      ),
                    );
                    if (yes == true) {
                      try {
                        await LearningSession.api.request(
                          'guru/tugas/${widget.id}/status',
                          method: 'PATCH',
                          body: {'status': 'closed'},
                        );
                        load();
                      } catch (e) {
                        if (mounted) setState(() => error = '$e');
                      }
                    }
                  },
                  child: const Text('Tutup tugas'),
                ),
              if (t['status'] != 'draft' && t['status'] != 'archived')
                TextButton(
                  onPressed: () async {
                    final yes = await showDialog<bool>(
                      context: context,
                      builder: (c) => AlertDialog(
                        title: const Text('Arsipkan tugas?'),
                        content: const Text(
                          'Riwayat tetap tersimpan. Siswa tidak dapat menambah jawaban.',
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(c, false),
                            child: const Text('Batal'),
                          ),
                          FilledButton(
                            onPressed: () => Navigator.pop(c, true),
                            child: const Text('Arsipkan'),
                          ),
                        ],
                      ),
                    );
                    if (yes == true) {
                      try {
                        await LearningSession.api.request(
                          'guru/tugas/${widget.id}/status',
                          method: 'PATCH',
                          body: {'status': 'archived'},
                        );
                        load();
                      } catch (e) {
                        if (mounted) setState(() => error = '$e');
                      }
                    }
                  },
                  child: const Text('Arsipkan tugas'),
                ),
              const SizedBox(height: 24),
              Text(
                'Pengumpulan siswa',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              for (final student in submissions) ...[
                const Divider(),
                Text(
                  '${student['name']}',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                if ((student['attempts'] as List).isEmpty)
                  const Text('Belum mengerjakan'),
                for (final attempt in assignmentRows(student['attempts']))
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      assignmentStates[attempt['status']] ?? 'Belum tersedia',
                    ),
                    subtitle: Text(
                      '${assignmentDateLabel(attempt['finished_at'] ?? attempt['started_at'])}${attempt['is_late'] == 1 ? ' · Terlambat' : ''}',
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                          builder: (_) => AssignmentAssessmentPage(
                            id: attempt['id'] as int,
                          ),
                        ),
                      );
                      load();
                    },
                  ),
              ],
            ],
          ],
        ],
      ),
    );
  }
}

class AssignmentEditorPage extends StatefulWidget {
  const AssignmentEditorPage({super.key, this.id});
  final int? id;
  @override
  State<AssignmentEditorPage> createState() => _AssignmentEditorState();
}

class _AssignmentEditorState extends State<AssignmentEditorPage> {
  final form = GlobalKey<FormState>(),
      title = TextEditingController(),
      instructions = TextEditingController(),
      duration = TextEditingController(),
      attempts = TextEditingController(text: '1');
  final selected = <int>{}, students = <int>{};
  final points = <int, TextEditingController>{};
  int? classId, materialId;
  DateTime? publish, deadline;
  String status = 'draft', visibility = 'published';
  bool late = false,
      random = false,
      busy = false,
      loading = true,
      loadFailed = false;
  String? error;
  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  void dispose() {
    for (final c in [
      title,
      instructions,
      duration,
      attempts,
      ...points.values,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> load() async {
    try {
      classId = TeacherDemoStore.instance.classes.firstOrNull?.id;
      if (widget.id != null) {
        final t =
            (await LearningSession.api.request(
                  'guru/tugas/${widget.id}',
                ))['data']
                as Map;
        title.text = '${t['title']}';
        instructions.text = '${t['instructions'] ?? ''}';
        classId = t['class_id'] as int;
        materialId = t['material_id'] as int?;
        duration.text = '${t['duration_minutes'] ?? ''}';
        attempts.text = '${t['attempt_limit']}';
        publish = assignmentDate(t['publish_at']);
        deadline = assignmentDate(t['deadline_at']);
        status = t['status'] as String;
        visibility = t['result_visibility'] as String;
        late = t['allow_late'] == 1;
        random = t['randomize'] == 1;
        students.addAll(List<int>.from(t['siswa'] as List));
        for (final q in assignmentRows(t['soal'])) {
          selected.add(q['question_id'] as int);
          points[q['question_id'] as int] = TextEditingController(
            text: '${q['points']}',
          );
        }
      }
      for (final q in TeacherDemoStore.instance.questions) {
        points.putIfAbsent(q.id, () => TextEditingController(text: '1'));
      }
    } catch (e) {
      loadFailed = true;
      error = '$e';
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> pick(bool publication) async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: (publication ? publish : deadline) ?? now,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 5),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(
        (publication ? publish : deadline) ?? now,
      ),
    );
    if (time != null && mounted) {
      setState(() {
        final value = DateTime(
          date.year,
          date.month,
          date.day,
          time.hour,
          time.minute,
        );
        if (publication) {
          publish = value;
        } else {
          deadline = value;
        }
      });
    }
  }

  Future<void> save() async {
    if (loadFailed || busy || !form.currentState!.validate()) return;
    setState(() => busy = true);
    try {
      await LearningSession.api.request(
        'guru/tugas${widget.id == null ? '' : '/${widget.id}'}',
        method: widget.id == null ? 'POST' : 'PUT',
        body: {
          'judul': title.text,
          'instruksi': instructions.text,
          'kelas_id': classId,
          'materi_id': materialId,
          'siswa': students.toList(),
          'soal': [
            for (final id in selected)
              {'id': id, 'poin': num.tryParse(points[id]!.text) ?? 0},
          ],
          'terbit_pada': assignmentUtc(publish),
          'tenggat': assignmentUtc(deadline),
          'durasi_menit': int.tryParse(duration.text),
          'batas_percobaan': int.tryParse(attempts.text),
          'izinkan_terlambat': late,
          'acak_soal': random,
          'tampilkan_hasil': visibility,
          'status': status,
        },
      );
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) setState(() => error = '$e');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Widget input(
    TextEditingController c,
    String label, {
    int lines = 1,
    bool required = false,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: TextFormField(
      controller: c,
      maxLines: lines,
      decoration: InputDecoration(labelText: label),
      validator: (v) =>
          required && (v ?? '').trim().isEmpty ? 'Isi $label.' : null,
    ),
  );
  @override
  Widget build(BuildContext context) {
    final store = TeacherDemoStore.instance;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.id == null ? 'Tugas baru' : 'Ubah tugas'),
        actions: const [ThemeToggle()],
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : loadFailed
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(error ?? 'Tidak dapat memuat tugas'),
                  TextButton(
                    onPressed: () {
                      setState(() {
                        loading = true;
                        loadFailed = false;
                        error = null;
                      });
                      load();
                    },
                    child: const Text('Coba lagi'),
                  ),
                ],
              ),
            )
          : Form(
              key: form,
              child: ListView(
                padding: const EdgeInsets.all(22),
                children: [
                  input(title, 'Judul tugas', required: true),
                  input(instructions, 'Instruksi', lines: 3),
                  DropdownButtonFormField<int>(
                    initialValue: classId,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Kelas tujuan',
                    ),
                    items: [
                      for (final c in store.classes)
                        DropdownMenuItem(value: c.id, child: Text(c.name)),
                    ],
                    onChanged: (v) => setState(() {
                      classId = v;
                      students.clear();
                    }),
                  ),
                  const SizedBox(height: 16),
                  const Text('Siswa tertentu (kosongkan untuk seluruh kelas)'),
                  for (final s in store.students.where(
                    (s) => s.classId == classId && s.active,
                  ))
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(s.name),
                      value: students.contains(s.id),
                      onChanged: (v) => setState(() {
                        if (v == true) {
                          students.add(s.id);
                        } else {
                          students.remove(s.id);
                        }
                      }),
                    ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<int>(
                    initialValue: materialId ?? 0,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Materi terkait',
                    ),
                    items: [
                      const DropdownMenuItem(
                        value: 0,
                        child: Text('Tanpa materi'),
                      ),
                      for (final m in store.materials)
                        DropdownMenuItem(value: m.id, child: Text(m.title)),
                    ],
                    onChanged: (v) => materialId = v == 0 ? null : v,
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'Soal dan bobot',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  for (final q in store.questions.where(
                    (q) => q.status == 'disetujui' && q.usage != 'diagnostik',
                  ))
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Row(
                        children: [
                          Expanded(
                            child: CheckboxListTile(
                              contentPadding: EdgeInsets.zero,
                              title: Text(q.prompt),
                              subtitle: Text(q.type),
                              value: selected.contains(q.id),
                              onChanged: (v) => setState(() {
                                if (v == true) {
                                  selected.add(q.id);
                                } else {
                                  selected.remove(q.id);
                                }
                              }),
                            ),
                          ),
                          SizedBox(
                            width: 72,
                            child: TextFormField(
                              controller: points[q.id],
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              decoration: const InputDecoration(
                                labelText: 'Poin',
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 24),
                  Text(
                    'Waktu dan kesempatan',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Waktu terbit'),
                    subtitle: Text(
                      publish == null
                          ? 'Saat diterbitkan'
                          : assignmentDateLabel(assignmentUtc(publish)),
                    ),
                    onTap: () => pick(true),
                    trailing: publish == null
                        ? const Icon(Icons.schedule)
                        : IconButton(
                            onPressed: () => setState(() => publish = null),
                            icon: const Icon(Icons.close),
                            tooltip: 'Hapus jadwal',
                          ),
                  ),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Tenggat'),
                    subtitle: Text(
                      assignmentDateLabel(assignmentUtc(deadline)),
                    ),
                    onTap: () => pick(false),
                    trailing: deadline == null
                        ? const Icon(Icons.event)
                        : IconButton(
                            onPressed: () => setState(() => deadline = null),
                            icon: const Icon(Icons.close),
                            tooltip: 'Hapus tenggat',
                          ),
                  ),
                  input(duration, 'Durasi dalam menit (opsional)'),
                  input(attempts, 'Batas percobaan', required: true),
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Izinkan pengumpulan terlambat'),
                    value: late,
                    onChanged: (v) => setState(() => late = v!),
                  ),
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Acak urutan soal'),
                    value: random,
                    onChanged: (v) => setState(() => random = v!),
                  ),
                  DropdownButtonFormField<String>(
                    initialValue: visibility,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Penerbitan hasil',
                    ),
                    items: const [
                      DropdownMenuItem(
                        value: 'published',
                        child: Text('Setelah penilaian guru'),
                      ),
                      DropdownMenuItem(
                        value: 'after_deadline',
                        child: Text('Setelah tenggat dan penilaian guru'),
                      ),
                    ],
                    onChanged: (v) => visibility = v!,
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    initialValue: status,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Status'),
                    items: const [
                      DropdownMenuItem(
                        value: 'draft',
                        child: Text('Simpan draf'),
                      ),
                      DropdownMenuItem(
                        value: 'active',
                        child: Text('Terbitkan sekarang'),
                      ),
                      DropdownMenuItem(
                        value: 'scheduled',
                        child: Text('Jadwalkan'),
                      ),
                    ],
                    onChanged: (v) => status = v!,
                  ),
                  const SizedBox(height: 24),
                  if (error != null)
                    Text(
                      error!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  FilledButton(
                    onPressed: busy ? null : save,
                    child: Text(busy ? 'Menyimpan…' : 'Simpan tugas'),
                  ),
                ],
              ),
            ),
    );
  }
}
