import 'dart:convert';

import 'package:flutter/material.dart';

import '../teacher/teacher_demo_store.dart';
import 'material_library_page.dart';

const structuredAnswerTypes = {
  'Jawaban singkat',
  'Esai',
  'Susun kata',
  'Menjodohkan',
};

class StructuredAnswer extends StatefulWidget {
  const StructuredAnswer({
    super.key,
    required this.question,
    required this.submitted,
    required this.onSubmit,
    this.onChanged,
  });
  final DemoQuestion question;
  final bool submitted;
  final Future<void> Function(String) onSubmit;
  final ValueChanged<String>? onChanged;
  @override
  State<StructuredAnswer> createState() => _StructuredAnswerState();
}

class _StructuredAnswerState extends State<StructuredAnswer> {
  final text = TextEditingController();
  final selected = <int>[];
  final pairs = <String, String>{};
  bool busy = false;
  String? error;
  @override
  void initState() {
    super.initState();
    final saved = widget.question.response;
    if (saved != null) {
      if (widget.question.type == 'Susun kata' ||
          widget.question.type == 'Menjodohkan') {
        try {
          final value = jsonDecode(saved);
          if (value is List) {
            for (final word in value) {
              final index = words.indexed
                  .where(
                    (entry) => entry.$2 == word && !selected.contains(entry.$1),
                  )
                  .firstOrNull
                  ?.$1;
              if (index != null) selected.add(index);
            }
          }
          if (value is Map) pairs.addAll(Map<String, String>.from(value));
        } on FormatException {
          error = 'Jawaban tersimpan belum dapat ditampilkan.';
        }
      } else {
        text.text = saved;
      }
    }
  }

  @override
  void dispose() {
    text.dispose();
    super.dispose();
  }

  List<String> get words =>
      List<String>.from(widget.question.assessment['kata'] as List? ?? []);
  String get response {
    final q = widget.question;
    if (q.type == 'Susun kata') {
      return selected.length == words.length && words.isNotEmpty
          ? jsonEncode(selected.map((i) => words[i]).toList())
          : '';
    }
    if (q.type == 'Menjodohkan') {
      final left = q.assessment['kiri'] as List? ?? [];
      return left.isNotEmpty &&
              pairs.length == left.length &&
              pairs.values.toSet().length == pairs.length
          ? jsonEncode(pairs)
          : '';
    }
    return text.text.trim();
  }

  void change(VoidCallback update) {
    setState(update);
    widget.onChanged?.call(
      widget.question.type == 'Susun kata'
          ? jsonEncode(selected.map((i) => words[i]).toList())
          : widget.question.type == 'Menjodohkan'
          ? jsonEncode(pairs)
          : text.text.trim(),
    );
  }

  Future<void> submit() async {
    if (busy || widget.submitted || response.isEmpty) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final value = response;
      await widget.onSubmit(value);
      widget.question.response = value;
    } catch (e) {
      if (mounted) setState(() => error = '$e');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final q = widget.question, rules = q.assessment;
    final disabled = widget.submitted || busy;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (q.type == 'Jawaban singkat' || q.type == 'Esai')
          TextField(
            controller: text,
            enabled: !disabled,
            minLines: q.type == 'Esai' ? 4 : 2,
            maxLines: 8,
            maxLength: 10000,
            onChanged: (_) => change(() {}),
            decoration: InputDecoration(
              labelText: q.type == 'Esai'
                  ? 'Tuliskan jawabanmu'
                  : 'Jawaban singkat',
            ),
          ),
        if (q.type == 'Esai') const Text('Jawaban ini akan dinilai oleh guru.'),
        if (q.type == 'Susun kata') ...[
          const Text('Susun kata menjadi kalimat'),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final (i, word) in words.indexed)
                OutlinedButton(
                  onPressed: disabled || selected.contains(i)
                      ? null
                      : () => change(() => selected.add(i)),
                  child: Text(word),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            selected.map((i) => words[i]).join(' '),
            semanticsLabel:
                'Susunan jawaban: ${selected.map((i) => words[i]).join(' ')}',
          ),
          TextButton(
            onPressed: disabled ? null : () => change(selected.clear),
            child: const Text('Susun ulang'),
          ),
        ],
        if (q.type == 'Menjodohkan') ...[
          for (final left in List<String>.from(rules['kiri'] as List? ?? []))
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: DropdownButtonFormField<String>(
                initialValue: pairs[left],
                isExpanded: true,
                decoration: InputDecoration(labelText: left),
                items: [
                  for (final right in List<String>.from(
                    rules['kanan'] as List? ?? [],
                  ))
                    DropdownMenuItem(
                      value: right,
                      enabled:
                          pairs[left] == right || !pairs.values.contains(right),
                      child: Text(right),
                    ),
                ],
                onChanged: disabled
                    ? null
                    : (value) => change(() {
                        if (value != null) pairs[left] = value;
                      }),
              ),
            ),
        ],
        if (error != null)
          Text(
            error!,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        const SizedBox(height: 12),
        FilledButton(
          onPressed: disabled || response.isEmpty ? null : submit,
          child: Text(
            widget.submitted
                ? 'Jawaban tersimpan'
                : busy
                ? 'Menyimpan?'
                : 'Kirim jawaban',
          ),
        ),
      ],
    );
  }
}

class QuestionAttachments extends StatelessWidget {
  const QuestionAttachments({super.key, required this.question});
  final DemoQuestion question;
  @override
  Widget build(BuildContext context) => Column(
    children: [
      if (question.assessment['gambar_id'] != null)
        MaterialContentBlock(
          key: ValueKey('image-${question.id}'),
          block: {
            'jenis': 'image',
            'lampiran_id': question.assessment['gambar_id'],
          },
        ),
      if (question.assessment['audio_id'] != null)
        MaterialContentBlock(
          key: ValueKey('audio-${question.id}'),
          block: {
            'jenis': 'audio',
            'lampiran_id': question.assessment['audio_id'],
          },
        ),
    ],
  );
}
