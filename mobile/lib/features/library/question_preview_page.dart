import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../core/api/learning_session.dart';
import '../../core/audio/recording_service.dart';
import '../../core/components/theme_toggle.dart';
import '../../core/theme/theme_palette.dart';
import '../student/student_widgets.dart';
import '../teacher/teacher_demo_store.dart';
import 'question_editor_page.dart';
import 'structured_answer.dart';

DemoQuestion questionPreviewFromApi(Map<String, dynamic> q) {
  final raw = q['assessment'];
  final a = raw is String
      ? Map<String, dynamic>.from(jsonDecode(raw) as Map)
      : Map<String, dynamic>.from(raw as Map? ?? {});
  final answers = List<String>.from(a['jawaban'] as List? ?? const []);
  final pairs = List<Map<String, dynamic>>.from(
    a['pasangan'] as List? ?? const [],
  );
  if (q['question_type'] == 'word_arrangement') {
    a['kata'] = answers.isEmpty
        ? <String>[]
        : answers.first.split(RegExp(r'\s+')).where((s) => s.isNotEmpty).toList();
  }
  if (q['question_type'] == 'matching') {
    a['kiri'] = [for (final pair in pairs) '${pair['kiri'] ?? ''}'];
    a['kanan'] = [for (final pair in pairs) '${pair['kanan'] ?? ''}'];
  }
  final options = List<Map<String, dynamic>>.from(
    q['options'] as List? ?? const [],
  );
  final type =
      structuredQuestionTypes[q['question_type']]?.$2 ?? 'Pilihan ganda';
  return DemoQuestion(
    id: q['id'] as int? ?? 0,
    prompt: q['prompt'] as String? ?? '',
    aspect: q['aspect_code'] as String? ?? 'huruf',
    level: q['level'] as int? ?? 1,
    type: type,
    picture: q['stimulus_text'] as String? ?? '',
    choices: type == 'Benar atau salah'
        ? const ['Benar', 'Salah']
        : [for (final o in options) '${o['option_text']}'],
    correctAnswerIndex: null,
    targetText: q['target_text'] as String?,
    hint: q['hint'] as String? ?? '',
    assessment: a,
    status:
        const {
          'approved': 'disetujui',
          'rejected': 'ditolak',
          'inactive': 'nonaktif',
        }[q['review_status']] ??
        'draf',
    usage:
        const {
          'practice': 'latihan',
          'diagnostic': 'diagnostik',
          'both': 'keduanya',
        }[q['usage_scope']] ??
        'keduanya',
  );
}

class QuestionPreviewBody extends StatefulWidget {
  const QuestionPreviewBody({super.key, required this.question, this.onExpand});
  final DemoQuestion question;
  final VoidCallback? onExpand;
  @override
  State<QuestionPreviewBody> createState() => _QuestionPreviewBodyState();
}

class _QuestionPreviewBodyState extends State<QuestionPreviewBody> {
  int? selected;
  int resetCount = 0;
  String response = '';
  Uint8List? recording;
  bool capturing = false, busy = false;
  int generation = 0;
  String? error;
  final microphone = RecordingService();
  @override
  void didUpdateWidget(covariant QuestionPreviewBody oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.question.prompt != widget.question.prompt ||
        oldWidget.question.type != widget.question.type ||
        oldWidget.question.picture != widget.question.picture ||
        oldWidget.question.hint != widget.question.hint ||
        oldWidget.question.targetText != widget.question.targetText ||
        oldWidget.question.choices.join('|') !=
            widget.question.choices.join('|') ||
        jsonEncode(oldWidget.question.assessment) !=
            jsonEncode(widget.question.assessment)) {
      generation++;
      if (capturing || recording != null || busy) unawaited(microphone.cancel());
      selected = null;
      response = '';
      recording = null;
      capturing = false;
      busy = false;
      resetCount++;
    }
  }

  @override
  void dispose() {
    generation++;
    unawaited(microphone.dispose());
    super.dispose();
  }

  Future<void> record() async {
    if (busy) return;
    final ticket = ++generation;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await microphone.start();
      if (mounted && ticket == generation) {
        setState(() {
          capturing = true;
          recording = null;
        });
      }
    } catch (e) {
      if (mounted && ticket == generation) {
        setState(() => error = recordingErrorMessage(e));
      }
    } finally {
      if (mounted && ticket == generation) setState(() => busy = false);
    }
  }

  Future<void> stop() async {
    if (!capturing) return;
    final ticket = generation;
    setState(() => busy = true);
    try {
      final bytes = await microphone.stop();
      if (mounted && ticket == generation) {
        setState(() {
          recording = bytes;
          capturing = false;
        });
      }
    } catch (e) {
      if (mounted && ticket == generation) {
        setState(() {
          error = recordingErrorMessage(e);
          capturing = false;
        });
      }
    } finally {
      if (mounted && ticket == generation) setState(() => busy = false);
    }
  }

  Future<void> reset() async {
    generation++;
    if (mounted) {
      setState(() {
        selected = null;
        resetCount++;
        response = '';
        recording = null;
        capturing = false;
        error = null;
      });
    }
    await microphone.cancel();
  }

  @override
  Widget build(BuildContext context) {
    final q = widget.question, palette = ThemePalette.of(context);
    return Theme(
      data: Theme.of(context)
          .copyWith(extensions: [ThemePalette(dark: palette.dark)]),
      child: Builder(
        builder: (context) {
          final student = ThemePalette.of(context);
          return Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: student.background,
              borderRadius: BorderRadius.circular(22),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    const Text(
                      'Pratinjau siswa',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                    if (widget.onExpand != null)
                      TextButton.icon(
                        onPressed: widget.onExpand,
                        icon: const Icon(Icons.open_in_full, size: 18),
                        label: const Text('Perbesar'),
                      ),
                    TextButton.icon(
                      onPressed: reset,
                      icon: const Icon(Icons.restart_alt),
                      label: const Text('Atur ulang'),
                    ),
                  ],
                ),
                const Text('Tidak membuat jawaban, nilai, atau progres siswa.'),
                const SizedBox(height: 20),
                Text(
                  q.type,
                  style: TextStyle(
                    color: student.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  q.prompt.isEmpty
                      ? 'Pertanyaan akan muncul di sini.'
                      : q.prompt,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                if (q.picture.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(q.picture),
                ],
                const SizedBox(height: 16),
                QuestionAttachments(question: q),
                if (q.type == 'Baca lisan') ...[
                  Text(
                    q.targetText?.isNotEmpty == true
                        ? q.targetText!
                        : 'Isi target bacaan untuk melihatnya di sini.',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Penilaian bacaan dilakukan oleh guru. Rekaman pratinjau hanya ada di perangkat ini dan tidak diunggah.',
                  ),
                  Wrap(
                    spacing: 8,
                    children: [
                      FilledButton.icon(
                        onPressed: busy || capturing ? null : record,
                        icon: const Icon(Icons.mic_none),
                        label: const Text('Rekam'),
                      ),
                      OutlinedButton(
                        onPressed: capturing && !busy ? stop : null,
                        child: const Text('Hentikan'),
                      ),
                      OutlinedButton(
                        onPressed: recording == null
                            ? null
                            : () => unawaited(microphone.play(recording!)),
                        child: const Text('Dengarkan'),
                      ),
                      TextButton(
                        onPressed: recording == null ? null : reset,
                        child: const Text('Rekam ulang'),
                      ),
                    ],
                  ),
                ] else if (structuredAnswerTypes.contains(q.type))
                  StructuredAnswer(
                    key: ValueKey(
                      '${q.type}:${q.prompt}:${q.choices.join('|')}:$resetCount',
                    ),
                    question: q,
                    submitted: false,
                    onSubmit: (value) async {
                      setState(() => response = value);
                    },
                    onChanged: (value) => setState(() => response = value),
                  )
                else if (q.choices.isNotEmpty)
                  LayoutBuilder(
                    builder: (context, size) => Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (var i = 0; i < q.choices.length; i++)
                          SizedBox(
                            width: size.maxWidth < 520
                                ? size.maxWidth
                                : (size.maxWidth - 8) / 2,
                            child: StudentChoiceTile(
                              text: q.choices[i],
                              selected: selected == i,
                              correct: false,
                              preview: true,
                              enabled: true,
                              largeVisual: true,
                              marker: String.fromCharCode(65 + i),
                              onTap: () => setState(() => selected = i),
                            ),
                          ),
                      ],
                    ),
                  ),
                if (error != null)
                  Text(error!, style: TextStyle(color: student.error)),
                const SizedBox(height: 12),
                Text(
                  selected != null || response.isNotEmpty
                      ? 'Jawaban dipilih untuk pratinjau saja. Tidak dikirim.'
                      : 'Pilih atau isi jawaban untuk mencoba tampilan siswa.',
                  style: TextStyle(color: student.mutedText),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class QuestionPreviewPage extends StatefulWidget {
  const QuestionPreviewPage({super.key, required this.id});
  final int id;
  @override
  State<QuestionPreviewPage> createState() => _QuestionPreviewState();
}

class _QuestionPreviewState extends State<QuestionPreviewPage> {
  DemoQuestion? question;
  String? error;
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      final result = await LearningSession.api.request(
        'guru/soal/${widget.id}',
      );
      if (mounted) {
        setState(() {
          question = questionPreviewFromApi(
            Map<String, dynamic>.from(result['data'] as Map),
          );
          error = null;
        });
      }
    } catch (e) {
      if (mounted) setState(() => error = '$e');
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Pratinjau Soal'),
      actions: const [ThemeToggle()],
    ),
    body: question == null
        ? Center(
            child: error == null
                ? const CircularProgressIndicator()
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(error!),
                      TextButton(
                        onPressed: load,
                        child: const Text('Coba lagi'),
                      ),
                    ],
                  ),
          )
        : ListView(
            padding: const EdgeInsets.all(20),
            children: [
              QuestionPreviewBody(question: question!),
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: () async {
                  await Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => QuestionEditorPage(id: widget.id),
                    ),
                  );
                  await load();
                },
                icon: const Icon(Icons.edit_outlined),
                label: const Text('Ubah soal'),
              ),
            ],
          ),
  );
}
