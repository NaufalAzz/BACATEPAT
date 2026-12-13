import 'package:flutter/material.dart';

import '../../core/api/learning_session.dart';
import '../library/material_library_page.dart';

class AdaptiveLearningCard extends StatefulWidget {
  const AdaptiveLearningCard({super.key, this.studentId, this.compact = false, this.showMistakes = false});
  final int? studentId;
  final bool compact;
  final bool showMistakes;

  @override
  State<AdaptiveLearningCard> createState() => _AdaptiveLearningCardState();
}

class _AdaptiveLearningCardState extends State<AdaptiveLearningCard> {
  late Future<Map<String, dynamic>> _data;

  @override
  void initState() {
    super.initState();
    if (LearningSession.enabled) {
      _load();
    } else {
      _data = Future.value(<String, dynamic>{});
    }
  }

  void _load() {
    _data = LearningSession.api
        .request(widget.studentId == null
            ? 'siswa/adaptif'
            : 'guru/siswa/${widget.studentId}/adaptif')
        .then((response) => Map<String, dynamic>.from(response['data'] as Map));
  }

  @override
  Widget build(BuildContext context) {
    if (!LearningSession.enabled) return const SizedBox.shrink();
    final scheme = Theme.of(context).colorScheme;
    return FutureBuilder<Map<String, dynamic>>(
      future: _data,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: LinearProgressIndicator(),
          );
        }
        if (snapshot.hasError) {
          return TextButton.icon(
            onPressed: () => setState(_load),
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Panduan belajar belum dapat dimuat. Coba lagi'),
          );
        }
        final data = snapshot.data!;
        final rec = data['recommendation'] is Map
            ? Map<String, dynamic>.from(data['recommendation'] as Map)
            : null;
        final aspects = data['aspects'] is Map
            ? Map<String, dynamic>.from(data['aspects'] as Map)
            : <String, dynamic>{};
        const names = {
          'huruf': 'Huruf',
          'suku_kata': 'Suku kata',
          'kata': 'Kata',
          'kalimat': 'Kalimat',
        };
        final focus = names[data['focus']] ?? 'Membaca';
        final strengths = aspects.entries
            .where((entry) {
              final item = Map<String, dynamic>.from(entry.value as Map);
              return item['sufficient'] == true &&
                  (item['guidance_score'] as num?) != null &&
                  (item['guidance_score'] as num) >= 80;
            })
            .map((entry) => names[entry.key] ?? entry.key)
            .join(', ');
        return Container(
          margin: const EdgeInsets.symmetric(vertical: 12),
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: scheme.primaryContainer,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(12),
              topRight: Radius.circular(30),
              bottomLeft: Radius.circular(12),
              bottomRight: Radius.circular(12),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('LANGKAH BELAJAR',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: scheme.onPrimaryContainer,
                      fontWeight: FontWeight.w800)),
              const SizedBox(height: 6),
              Text(rec?['title']?.toString() ?? 'Pilih bacaan untuk mulai belajar',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: scheme.onPrimaryContainer,
                      fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              Text(rec?['reason']?.toString() ??
                  data['evidence_note']?.toString() ??
                  'Belum ada materi yang tersedia untuk kelasmu.',
                  style: TextStyle(color: scheme.onPrimaryContainer)),
              const SizedBox(height: 8),
              Text('Fokus: $focus · ${data['evidence_note'] ?? ''}',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: scheme.onPrimaryContainer)),
              if (strengths.isNotEmpty) ...[
                const SizedBox(height: 5),
                Text('Yang sudah baik: $strengths.',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: scheme.onPrimaryContainer)),
              ],
              if (widget.showMistakes && widget.studentId == null)
                AdaptiveMistakeReviewSection(
                  review: data['mistake_review'] is Map
                      ? Map<String, dynamic>.from(data['mistake_review'] as Map)
                      : const <String, dynamic>{},
                ),
              if (!widget.compact && aspects.isNotEmpty) ...[
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final entry in aspects.entries)
                      Builder(builder: (context) {
                        final item = Map<String, dynamic>.from(entry.value as Map);
                        final result = item['sufficient'] == true
                            ? '${item['guidance_score']}%'
                            : item['pending'] == true
                                ? 'Menunggu penilaian'
                                : item['evidence_count'] == 0
                                    ? 'Belum dinilai'
                                    : 'Perlu hasil lain';
                        return Chip(label: Text('${names[entry.key] ?? entry.key} · $result'));
                      }),
                  ],
                ),
              ],
              if (rec != null && widget.studentId == null) ...[
                const SizedBox(height: 12),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  FilledButton.icon(
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute<void>(
                        builder: (_) => MaterialReadingPage(
                            id: (rec['material_id'] as num).toInt()),
                      ),
                    ),
                    icon: const Icon(Icons.menu_book_rounded),
                    label: const Text('Buka materi'),
                  ),
                  if (rec['practice_available'] == true)
                    OutlinedButton(
                      onPressed: () => Navigator.pushNamed(
                          context, '/siswa/latihan/materi',
                          arguments: (rec['material_id'] as num).toInt()),
                      child: const Text('Coba latihan'),
                    ),
                ]),
              ],
            ],
          ),
        );
      },
    );
  }
}

class AdaptiveMistakeReviewSection extends StatelessWidget {
  const AdaptiveMistakeReviewSection({super.key, required this.review});

  final Map<String, dynamic> review;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    const names = {
      'huruf': 'Huruf',
      'suku_kata': 'Suku kata',
      'kata': 'Kata',
      'kalimat': 'Kalimat',
    };
    final items = (review['items'] as List? ?? const [])
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const SizedBox(height: 16),
      Divider(color: scheme.onPrimaryContainer.withValues(alpha: 0.22)),
      const SizedBox(height: 6),
      Text('Ayo Belajar Lagi',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: scheme.onPrimaryContainer,
              fontWeight: FontWeight.w700)),
      const SizedBox(height: 5),
      Text(items.isNotEmpty
          ? 'Dari jawaban yang sudah dinilai. Pilih bacaan untuk mencoba lagi.'
          : review['pending'] == true
              ? 'Penilaian masih ditunggu. Bagian yang perlu diulas akan muncul setelah hasil tersedia.'
              : 'Belum ada jawaban yang perlu diulas. Terus belajar dengan nyaman.',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: scheme.onPrimaryContainer)),
      for (final item in items) ...[
        const SizedBox(height: 10),
        Text(item['label']?.toString() ?? names[item['aspect']] ?? 'Membaca',
            style: TextStyle(color: scheme.onPrimaryContainer,
                fontWeight: FontWeight.w700)),
        Text('${names[item['aspect']] ?? 'Membaca'} · ${item['count']} jawaban untuk diulas',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: scheme.onPrimaryContainer)),
        if (item['material_id'] is num) ...[
          const SizedBox(height: 4),
          Wrap(spacing: 8, children: [
            TextButton(
              onPressed: () => Navigator.push(context,
                  MaterialPageRoute<void>(builder: (_) => MaterialReadingPage(
                      id: (item['material_id'] as num).toInt()))),
              child: const Text('Pelajari lagi'),
            ),
            if (item['practice_available'] == true)
              TextButton(
                onPressed: () => Navigator.pushNamed(
                    context, '/siswa/latihan/materi',
                    arguments: (item['material_id'] as num).toInt()),
                child: const Text('Coba latihan'),
              ),
          ]),
        ],
      ],
    ]);
  }
}
