import '../../library/structured_answer.dart';
import '../../library/question_editor_page.dart' show structuredQuestionTypes;
import '../../../core/components/theme_toggle.dart';
import '../../../core/theme/theme_palette.dart';
import '../../../core/components/audio_settings_button.dart';
import '../../../core/audio/recording_request.dart';
import 'reading_practice_request.dart';

import 'dart:math';
import 'dart:async';

import '../../../core/api/learning_session.dart';
import '../../../core/api/bacatepat_api.dart';
import '../../../core/api/public_question_data.dart';

import 'package:flutter/material.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../core/motion/app_motion.dart';
import '../../../core/feedback/feedback_manager.dart';
import '../../teacher/teacher_demo_store.dart';
import '../student_demo_store.dart';
import '../learning_narration_button.dart';
import '../alphabet/alphabet_audio_controller.dart';
import '../alphabet/alphabet_data.dart';
import '../student_widgets.dart';
import '../student_question_text.dart';
import '../../../core/components/reference_design.dart';
import '../../../core/components/reference_question_picture.dart';
import '../../../core/components/reference_learning.dart';

class StudentPracticeListPage extends StatefulWidget {
  const StudentPracticeListPage({super.key});

  @override
  State<StudentPracticeListPage> createState() =>
      _StudentPracticeListPageState();
}

class _StudentPracticeListPageState extends State<StudentPracticeListPage> {
  String _aspect = 'semua';

  @override
  Widget build(BuildContext context) {
    final store = TeacherDemoStore.instance;
    final studentStore = StudentDemoStore.instance;
    return AnimatedBuilder(
      animation: studentStore,
      builder: (context, _) {
        final materials = store.materials
            .where(
              (item) =>
                  item.status == 'aktif' &&
                  (_aspect == 'semua' || item.aspect == _aspect),
            )
            .toList();
        final recommendation = studentStore.activeRecommendation;
        final recommendationId = recommendation?.materialId;
        return SingleChildScrollView(
          padding: ReferenceDesign.pagePadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              OutlinedButton.icon(
                onPressed: () => Navigator.pushNamed(context, '/siswa/tugas'),
                icon: const Icon(Icons.assignment_outlined),
                label: const Text('Tugas dari Guru'),
              ),
              OutlinedButton.icon(
                onPressed: () => Navigator.pushNamed(context, '/siswa/bacaan'),
                icon: const Icon(Icons.menu_book_rounded),
                label: const Text('Materi Belajar'),
              ),
              StudentSectionLabel(
                'Ayo membaca',
                color: ThemePalette.of(context).primary,
              ),
              const SizedBox(height: AppTokens.space4),
              Text(
                'Pilih latihannya',
                style: TextStyle(
                  fontSize: 32,
                  height: 1.2,
                  fontWeight: FontWeight.w400,
                  color: ThemePalette.of(context).text,
                ),
              ),
              const SizedBox(height: AppTokens.space4),
              Text(
                'Mulai dari yang bertanda pilihan Guru.',
                style: TextStyle(
                  fontSize: 12.5,
                  color: ThemePalette.of(context).mutedText,
                ),
              ),
              const SizedBox(height: AppTokens.space16),
              if (_aspect == 'semua' || _aspect == 'huruf') ...[
                ReferenceLetterFeature(
                  key: const ValueKey('open-alphabet'),
                  onTap: () => Navigator.pushNamed(
                    context,
                    '/siswa/latihan/kenali-huruf',
                  ),
                ),
                const SizedBox(height: AppTokens.space16),
              ],
              if (_aspect == 'semua') ...[
                Material(
                  color: ThemePalette.of(context).fillTone(0xFF176F63),
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(16),
                    topRight: Radius.circular(30),
                    bottomLeft: Radius.circular(16),
                    bottomRight: Radius.circular(16),
                  ),
                  child: InkWell(
                    onTap: () =>
                        Navigator.pushNamed(context, '/siswa/baca-suara'),
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(16),
                      topRight: Radius.circular(30),
                      bottomLeft: Radius.circular(16),
                      bottomRight: Radius.circular(16),
                    ),
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 15,
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.mic_none_rounded,
                            color: ThemePalette.of(context).tone(0xFFFFF0B8),
                            size: 25,
                          ),
                          SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Baca dengan Suara',
                                  style: TextStyle(
                                    color: ThemePalette.of(context)
                                        .tone(0xFFFFFFFF),
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                SizedBox(height: 3),
                                Text(
                                  'Latih bacaan dari Guru menggunakan mikrofon.',
                                  style: TextStyle(
                                    color: ThemePalette.of(context)
                                        .tone(0xFFD5EEE6),
                                    fontSize: 11.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Icon(
                            Icons.arrow_forward_rounded,
                            color: ThemePalette.of(context).tone(0xFFFFF0B8),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: AppTokens.space16),
              ],
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final option in const [
                      ('semua', 'Semua', Icons.apps_rounded),
                      ('huruf', 'Huruf', Icons.text_fields_rounded),
                      (
                        'suku_kata',
                        'Suku kata',
                        Icons.format_list_bulleted_rounded,
                      ),
                      ('kata', 'Kata', Icons.auto_stories_rounded),
                      ('kalimat', 'Kalimat', Icons.menu_book_rounded),
                    ]) ...[
                      if (option.$1 != 'semua')
                        const SizedBox(width: AppTokens.space8),
                      _AspectFilterChip(
                        label: option.$2,
                        selected: _aspect == option.$1,
                        onSelected: (_) => setState(() => _aspect = option.$1),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: AppTokens.space20),
              if (materials.isEmpty)
                StudentEmptyState(
                  message: 'Belum ada latihan untuk pilihan ini.\nCoba pilih aspek lain ya!',
                  icon: Icons.menu_book_outlined,
                )
              else
                for (final code in const [
                  'huruf',
                  'suku_kata',
                  'kata',
                  'kalimat',
                ])
                  if (materials.any((m) => m.aspect == code)) ...[
                    Padding(
                      padding: const EdgeInsets.only(top: 14, bottom: 8),
                      child: Text(
                        aspectLabel(code),
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                    for (final material
                        in materials.where((m) => m.aspect == code).toList()
                          ..sort((a, b) => a.level.compareTo(b.level)))
                      Padding(
                        padding: const EdgeInsets.only(
                          bottom: AppTokens.space12,
                        ),
                        child: ReferenceLearningTile(
                          key: ValueKey('practice-material-${material.id}'),
                          title: material.title,
                          subtitle:
                              'Tingkat ${material.level}${material.id == recommendationId ? ' · Pilihan Guru' : ''}${store.practiceQuestionsForMaterial(material.id).isNotEmpty ? ' · ${store.practiceQuestionsForMaterial(material.id).length} soal pilihan ganda' : ''}',
                          glyph: _aspectGlyph(material.aspect),
                          tint: _aspectTint(context, material.aspect),
                          progress:
                              (studentStore.practiceScores[material.aspect] ??
                                  0) /
                              100,
                          onTap: () => Navigator.pushNamed(
                            context,
                            '/siswa/latihan/materi',
                            arguments: material.id,
                          ),
                        ),
                      ),
                  ],
              if (!studentStore.hasCompleteDiagnosticBaseline)
                Padding(
                  padding: const EdgeInsets.only(top: AppTokens.space8),
                  child: Container(
                    padding: const EdgeInsets.all(AppTokens.space12),
                    decoration: BoxDecoration(
                      color: ThemePalette.of(context)
                          .fill(ThemePalette.of(context).sunshine),
                      borderRadius: BorderRadius.circular(
                        AppTokens.radiusLarge,
                      ),
                      border: Border.all(
                        color: ThemePalette.of(context).strokeTone(0xFFEBD78D),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.info_outline_rounded,
                          color: ThemePalette.of(context).warning,
                          size: 18,
                        ),
                        const SizedBox(width: AppTokens.space10),
                        Expanded(
                          child: Text(
                            studentStore.hasAnyDiagnostic
                                ? 'Hasil diagnostik belum mencakup semua aspek. Minta bantuan Gurumu untuk melengkapi tes.'
                                : 'Kerjakan tes diagnostik terlebih dahulu agar latihan yang disarankan sesuai kemampuanmu.',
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
                ),
            ],
          ),
        );
      },
    );
  }
}

class _AspectFilterChip extends StatelessWidget {
  const _AspectFilterChip({
    required this.label,
    required this.selected,
    required this.onSelected,
  });

  final String label;
  final bool selected;
  final ValueChanged<bool> onSelected;

  @override
  Widget build(BuildContext context) => FilterChip(
    label: Text(label),
    selected: selected,
    onSelected: onSelected,
    selectedColor: ThemePalette.of(context).fill(ThemePalette.of(context).text),
    labelStyle: TextStyle(
      fontSize: 12.5,
      fontWeight: FontWeight.w700,
      color: selected
          ? ThemePalette.of(context).onAccent
          : ThemePalette.of(context).text,
    ),
    backgroundColor: ThemePalette.of(context)
        .fill(ThemePalette.of(context).surface),
    side: BorderSide(
      color: selected
          ? ThemePalette.of(context).text
          : ThemePalette.of(context).outline,
    ),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(7)),
    padding: const EdgeInsets.symmetric(
      horizontal: AppTokens.space10,
      vertical: AppTokens.space6,
    ),
    showCheckmark: false,
  );
}

String _aspectGlyph(String aspect) => switch (aspect) {
  'huruf' => 'Aa',
  'suku_kata' => 'ba',
  'kata' => 'tas',
  'kalimat' => 'Aa…',
  _ => 'ba',
};

Color _aspectTint(BuildContext context, String aspect) => switch (aspect) {
  'huruf' => ThemePalette.of(context).tone(0xFFFCEFC9),
  'suku_kata' => ThemePalette.of(context).sky,
  'kata' => ThemePalette.of(context).coralSoft,
  _ => ThemePalette.of(context).tone(0xFFF1EFE6),
};

class StudentMaterialDetailPage extends StatelessWidget {
  const StudentMaterialDetailPage({
    super.key,
    this.materialId,
    this.oralReadingOnly = false,
  });

  final int? materialId;
  final bool oralReadingOnly;

  @override
  Widget build(BuildContext context) {
    final store = TeacherDemoStore.instance;
    final material = materialId == null
        ? null
        : store.materialById(materialId!);
    if (material == null || material.status != 'aktif') {
      return Center(
        child: StudentEmptyState(
          message: 'Materi ini belum tersedia. Coba pilih latihan lain ya!',
          icon: Icons.menu_book_outlined,
        ),
      );
    }
    final catalog = store.questions.where(
      (q) =>
          q.materialId == material.id &&
          q.status == 'disetujui' &&
          q.usage != 'diagnostik' &&
          (!oralReadingOnly || q.type == 'Baca lisan'),
    );
    final hasPracticeQuestions = LearningSession.enabled || oralReadingOnly
        ? catalog.isNotEmpty
        : store.practiceQuestionsForMaterial(material.id).isNotEmpty;
    final contentLines = material.content.split('\n');
    final samples = contentLines
        .join(' ')
        .split(RegExp(r'\s+'))
        .where((word) => RegExp(r'[a-zA-Z0-9]').hasMatch(word))
        .take(4)
        .toList();
    Widget artwork() => Container(
      constraints: const BoxConstraints(minHeight: 263, maxHeight: 660),
      decoration: BoxDecoration(
        color: ThemePalette.of(context).fillTone(0xFF197469),
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(14),
          topRight: Radius.circular(54),
          bottomLeft: Radius.circular(14),
          bottomRight: Radius.circular(14),
        ),
        boxShadow: [
          BoxShadow(
            color: ThemePalette.of(context).tone(0xFFF1B83B),
            offset: Offset(7, 7),
          ),
        ],
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned(
            top: 24,
            left: 20,
            child: Text(
              'PILIHAN GURU',
              style: TextStyle(
                color: ThemePalette.of(context).tone(0xFFFFF0B8),
                fontSize: 10,
                fontWeight: FontWeight.w700,
                letterSpacing: 1,
              ),
            ),
          ),
          if (samples.isNotEmpty)
            Positioned(left: 18, top: 45, child: _PrepWordTag(samples[0])),
          if (samples.length > 1)
            Positioned(right: 16, top: 86, child: _PrepWordTag(samples[1])),
          if (samples.length > 2)
            Positioned(left: 12, bottom: 75, child: _PrepWordTag(samples[2])),
          if (samples.length > 3)
            Positioned(right: 16, bottom: 42, child: _PrepWordTag(samples[3])),
          Container(
            width: MediaQuery.sizeOf(context).width >= 800 ? 220 : 150,
            constraints: BoxConstraints(
              minHeight: MediaQuery.sizeOf(context).width >= 800 ? 220 : 150,
            ),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
            decoration: BoxDecoration(
              color: ThemePalette.of(context).fillTone(0xFFFFFEFA),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(110),
                topRight: Radius.circular(110),
                bottomLeft: Radius.circular(26),
                bottomRight: Radius.circular(26),
              ),
              boxShadow: [
                BoxShadow(
                  color: ThemePalette.of(context).tone(0xFF0D514B),
                  offset: Offset(0, 6),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'KATA DARI MATERI',
                  style: TextStyle(
                    color: ThemePalette.of(context).tone(0xFF176F63),
                    fontSize: 8,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.3,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  samples.isNotEmpty ? samples.first : material.title,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: ThemePalette.of(context).tone(0xFF173B40),
                    fontSize: 42,
                    height: 1.12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (samples.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  Text(
                    samples.first.split('').join(' \u00b7 '),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: ThemePalette.of(context).tone(0xFF5B7378),
                      fontSize: 12,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
    Widget details() => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        StudentSectionLabel(
          oralReadingOnly ? 'Persiapan membaca' : 'Sebelum mulai',
          color: ThemePalette.of(context).primary,
        ),
        const SizedBox(height: 8),
        Text(
          material.title,
          style: TextStyle(
            fontSize: 34,
            height: 1.1,
            letterSpacing: -1.2,
            fontWeight: FontWeight.w700,
            color: ThemePalette.of(context).text,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          material.content,
          style: TextStyle(
            fontSize: 15,
            height: 1.55,
            color: ThemePalette.of(context).mutedText,
          ),
        ),
        const SizedBox(height: 18),
        Row(
          children: [
            _PrepMetric(aspectLabel(material.aspect), 'Aspek belajar'),
            _PrepMetric('Tingkat ${material.level}', 'Tingkat materi'),
            _PrepMetric('${samples.length}', 'Kata contoh'),
          ],
        ),
        const SizedBox(height: 22),
        Text(
          oralReadingOnly ? 'Siapkan suaramu' : 'Siapkan dirimu',
          style: TextStyle(
            fontSize: 21,
            fontWeight: FontWeight.w700,
            color: ThemePalette.of(context).text,
          ),
        ),
        const SizedBox(height: 6),
        LayoutBuilder(
          builder: (context, bounds) {
            final cards = bounds.maxWidth >= 520;
            final items = [
              _PrepInstruction(
                card: cards,
                number: '01',
                text: oralReadingOnly
                    ? 'Baca teks dengan tenang dan jelas.'
                    : 'Baca petunjuk pada setiap soal dengan teliti.',
              ),
              _PrepInstruction(
                card: cards,
                number: '02',
                text: oralReadingOnly
                    ? 'Rekam suara setelah siap; kamu dapat mendengarkannya sebelum mengirim.'
                    : 'Dengarkan materi jika ingin membacanya bersama.',
              ),
              _PrepInstruction(
                card: cards,
                number: '03',
                text: oralReadingOnly
                    ? 'Guru akan menilai bacaan setelah rekaman dikirim.'
                    : 'Pilih jawaban yang menurutmu paling sesuai.',
              ),
            ];
            return cards
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (var i = 0; i < items.length; i++) ...[
                        if (i > 0) const SizedBox(width: 12),
                        Expanded(child: items[i]),
                      ],
                    ],
                  )
                : Column(children: items);
          },
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: ThemePalette.of(context).fillTone(0xFFFFF0B8),
            borderRadius: BorderRadius.all(Radius.circular(16)),
          ),
          child: Row(
            children: [
              Icon(
                Icons.volume_up_outlined,
                color: ThemePalette.of(context).tone(0xFF806116),
                size: 21,
              ),
              SizedBox(width: 12),
              Expanded(
                child: Text(
                  oralReadingOnly
                      ? 'Rekaman disimpan privat dan hanya tersedia untuk penilaian yang diizinkan.'
                      : 'Audio materi dapat diputar jika sudah tersedia; teks tetap bisa dibaca.',
                  style: TextStyle(
                    color: ThemePalette.of(context).tone(0xFF604D20),
                    fontSize: 13,
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (!oralReadingOnly)
          LearningNarrationButton(
            path: 'learning-audio/material/${material.id}/content',
            label: 'Dengarkan materi',
          ),
        const SizedBox(height: 16),
        if (hasPracticeQuestions)
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () {
                    if (Navigator.canPop(context)) {
                      Navigator.pop(context);
                    } else {
                      Navigator.pushReplacementNamed(context, '/siswa/latihan');
                    }
                  },
                  icon: const Icon(Icons.chevron_left_rounded),
                  label: const Text('Nanti dulu'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(
                      AppTokens.studentButtonHeight,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: StudentAction(
                  key: const ValueKey('material-start-exercise'),
                  label: oralReadingOnly ? 'Mulai membaca' : 'Mulai latihan',
                  icon: Icons.arrow_forward_rounded,
                  expanded: false,
                  onPressed: () => Navigator.pushNamed(
                    context,
                    '/siswa/latihan/kerjakan',
                    arguments: oralReadingOnly
                        ? ReadingPracticeRequest(material.id)
                        : material.id,
                  ),
                ),
              ),
            ],
          )
        else ...[
          const StudentEmptyState(
            message: 'Latihan untuk materi ini belum tersedia.\nCoba materi lain ya!',
            icon: Icons.quiz_outlined,
          ),
          TextButton.icon(
            onPressed: () {
              if (Navigator.canPop(context)) {
                Navigator.pop(context);
              } else {
                Navigator.pushReplacementNamed(context, '/siswa/latihan');
              }
            },
            icon: const Icon(Icons.chevron_left_rounded),
            label: const Text('Nanti dulu'),
          ),
        ],
      ],
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        final desktop = constraints.maxWidth >= 800;
        return SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            desktop ? 36 : 20,
            20,
            desktop ? 36 : 20,
            32,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1180),
              child: desktop
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          flex: 10,
                          child: AspectRatio(
                            aspectRatio: .86,
                            child: artwork(),
                          ),
                        ),
                        const SizedBox(width: 40),
                        Expanded(flex: 11, child: details()),
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        AspectRatio(aspectRatio: 350 / 263, child: artwork()),
                        const SizedBox(height: 30),
                        details(),
                      ],
                    ),
            ),
          ),
        );
      },
    );
  }
}

class _PrepWordTag extends StatelessWidget {
  const _PrepWordTag(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(maxWidth: 135),
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(24),
      border: Border.all(
        color: ThemePalette.of(context).strokeTone(0x66FFFFFF),
      ),
    ),
    child: Text(
      text,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        color: ThemePalette.of(context).tone(0xFFFFFEFA),
        fontSize: 13,
        fontWeight: FontWeight.w600,
      ),
    ),
  );
}

class _PrepMetric extends StatelessWidget {
  const _PrepMetric(this.value, this.label);
  final String value;
  final String label;
  @override
  Widget build(BuildContext context) => Expanded(
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 13),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: ThemePalette.of(context).tone(0xFF0D514B),
              fontSize: 14,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              color: ThemePalette.of(context).mutedText,
              fontSize: 10,
            ),
          ),
        ],
      ),
    ),
  );
}

class _PrepInstruction extends StatelessWidget {
  const _PrepInstruction({
    required this.number,
    required this.text,
    required this.card,
  });
  final bool card;
  final String number;
  final String text;
  @override
  Widget build(BuildContext context) {
    final desktop = card;
    final symbol = Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: ThemePalette.of(context).fillTone(0xFFDCEEE5),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(
        number == '01'
            ? Icons.menu_book_outlined
            : number == '02'
            ? Icons.volume_up_outlined
            : Icons.check,
        color: ThemePalette.of(context).tone(0xFF176F63),
        size: 21,
      ),
    );
    final label = Text(
      text,
      style: TextStyle(
        color: ThemePalette.of(context).text,
        fontSize: 13,
        height: 1.4,
      ),
    );
    return Container(
      constraints: BoxConstraints(minHeight: desktop ? 170 : 66),
      padding: EdgeInsets.symmetric(horizontal: desktop ? 14 : 0, vertical: 14),
      decoration: BoxDecoration(
        border: desktop
            ? Border.all(color: ThemePalette.of(context).strokeTone(0xFFD7E1DE))
            : Border(
                top: BorderSide(
                  color: ThemePalette.of(context).strokeTone(0xFFD7E1DE),
                ),
              ),
        borderRadius: desktop
            ? const BorderRadius.only(
                topLeft: Radius.circular(18),
                topRight: Radius.circular(18),
                bottomRight: Radius.circular(18),
                bottomLeft: Radius.circular(6),
              )
            : null,
      ),
      child: desktop
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [symbol, const SizedBox(height: 14), label],
            )
          : Row(
              children: [
                symbol,
                const SizedBox(width: 12),
                Expanded(child: label),
              ],
            ),
    );
  }
}

class StudentExercisePage extends StatefulWidget {
  const StudentExercisePage({
    super.key,
    this.materialId,
    this.oralReadingOnly = false,
  });
  final int? materialId;
  final bool oralReadingOnly;

  @override
  State<StudentExercisePage> createState() => _StudentExercisePageState();
}

(AlphabetLetter, bool)? practiceAudioClip(Object? key) {
  // shortcut: bundled alphabet clips only, extend when new audio packs ship.
  if (key is! String) return null;
  final match = RegExp(r'^audio/alphabet/(letters|words)/([a-z])\.mp3$')
      .firstMatch(key);
  if (match == null) return null;
  return (alphabetLetters[match[2]!.codeUnitAt(0) - 97], match[1] == 'words');
}

class _PracticeAudioButton extends StatefulWidget {
  const _PracticeAudioButton({required this.clip, super.key});

  final (AlphabetLetter, bool) clip;

  @override
  State<_PracticeAudioButton> createState() => _PracticeAudioButtonState();
}

class _PracticeAudioButtonState extends State<_PracticeAudioButton>
    with WidgetsBindingObserver {
  final _audio = AlphabetAudioController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) _audio.stop();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _audio.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _audio,
    builder: (context, _) {
      final busy =
          _audio.state == AlphabetAudioState.loading ||
          _audio.state == AlphabetAudioState.playing;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Material(
            color: ThemePalette.of(context).exerciseAudioSurface,
            clipBehavior: Clip.antiAlias,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(24),
              topRight: Radius.circular(24),
              bottomRight: Radius.circular(24),
              bottomLeft: Radius.circular(8),
            ),
            child: InkWell(
              onTap: () async {
                if (busy) {
                  await _audio.stop();
                } else {
                  await _audio.play(widget.clip.$1, example: widget.clip.$2);
                }
              },
              child: Container(
                constraints: const BoxConstraints(minHeight: 108),
                padding: const EdgeInsets.symmetric(
                  horizontal: 17,
                  vertical: 15,
                ),
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(
                      color: ThemePalette.of(context).strokeTone(0xFF0D514B),
                      width: 5,
                    ),
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 54,
                      height: 54,
                      decoration: BoxDecoration(
                        color: ThemePalette.of(context).fillTone(0xFFFFFEFA),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        busy ? Icons.stop_rounded : Icons.play_arrow_rounded,
                        color: ThemePalette.of(context).tone(0xFF176F63),
                        size: 30,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'DENGARKAN',
                            style: TextStyle(
                              color: ThemePalette.of(context).tone(0xFFD5EEE6),
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            busy ? 'Sedang diputar' : 'Dengarkan bunyinya',
                            style: TextStyle(
                              color: ThemePalette.of(context).tone(0xFFFFFFFF),
                              fontWeight: FontWeight.w700,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            _audio.state == AlphabetAudioState.error
                                ? 'Bunyi gagal diputar. Coba lagi.'
                                : 'Tekan untuk memutar ulang',
                            style: TextStyle(
                              color: ThemePalette.of(context).tone(0xFFD5EEE6),
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (busy)
                      Icon(
                        Icons.graphic_eq_rounded,
                        color: ThemePalette.of(context).tone(0xFFF1B83B),
                        size: 27,
                      ),
                  ],
                ),
              ),
            ),
          ),
          if (_audio.state == AlphabetAudioState.error)
            Semantics(
              liveRegion: true,
              child: Text('Bunyi gagal diputar. Coba lagi.'),
            ),
        ],
      );
    },
  );
}

class _StudentExercisePageState extends State<StudentExercisePage> {
  late final DemoMaterial? _material;
  late List<DemoQuestion> _questions;
  final _stimulusClips = <int, (AlphabetLetter, bool)>{};
  int? _remoteId;
  bool _busy = false;
  bool _correctSelection = false;
  bool _resumedAnswer = false;
  bool _localOralSimulation = false;
  Future<void>? _loading;
  Future<void> _startRemote() async {
    final material = _material!;
    final result = await LearningSession.api.request(
      'siswa/latihan/mulai',
      body: {
        'materi_id': material.id,
        if (widget.oralReadingOnly) 'jenis_soal': 'baca_lisan',
      },
    );
    if (!mounted) return;
    final data = result['data'];
    _remoteId = data['hasil_id'];
    _questions = [
      for (final r in data['soal'])
        DemoQuestion(
          id: r['soal_id'],
          materialId: material.id,
          prompt: r['pertanyaan'],
          picture: studentStimulus(r['stimulus'], r['tipe']),
          aspect: material.aspect,
          level: material.level,
          type: structuredQuestionTypes[r['tipe']]?.$2 ?? 'Jenis belum dikenal',
          assessment: publicQuestionRules(r['penilaian']),
          response: r['jawaban'] as String?,
          targetText: r['teks_target'],
          choices: List<String>.from(r['opsi']),
          hint:
              TeacherDemoStore.instance.questions
                  .where((q) => q.id == r['soal_id'])
                  .firstOrNull
                  ?.hint ??
              '',
          correctFeedback: 'Bagus, jawabanmu tepat!',
        ),
    ];
    final rows = data['soal'] as List;
    for (final row in rows) {
      final clip = practiceAudioClip(row['stimulus_asset_key']);
      if (clip != null && row['tipe'] == 'multiple_choice') {
        _stimulusClips[row['soal_id'] as int] = clip;
      }
    }
    final next = rows.indexWhere((row) => row['terkirim'] != true);
    _questionIndex = next < 0 ? _questions.length - 1 : next;
    _selected = next < 0 ? 0 : null;
    _resumedAnswer = next < 0;
  }

  Future<void> _recordOral() async {
    final q = _questions[_questionIndex];
    if (_localOralSimulation) {
      final completed = await Navigator.pushNamed(
        context,
        '/siswa/rekaman',
        arguments: q,
      );
      if (completed == true && mounted) setState(() => _selected = 0);
      return;
    }
    final sent = await Navigator.pushNamed(
      context,
      '/siswa/rekaman',
      arguments: RecordingRequest(
        questionId: q.id,
        attemptId: _remoteId!,
        targetText: q.targetText ?? '',
      ),
    );
    if (sent == true && mounted) setState(() => _selected = 0);
  }

  Future<void> _choose(int index) async {
    if (_busy) return;
    if (LearningSession.enabled) {
      _busy = true;
      try {
        final q = _questions[_questionIndex];
        final result = await LearningSession.api.request(
          'siswa/latihan/$_remoteId/jawaban',
          body: {'soal_id': q.id, 'jawaban': q.choices[index]},
        );
        if (!mounted) return;
        _correctSelection = result['benar'] == true;
        if (result['benar'] is bool) {
          unawaited(
            MobileFeedback.instance.emit(
              result['benar'] == true
                  ? FeedbackCue.correct
                  : FeedbackCue.incorrect,
            ),
          );
        } else {
          unawaited(MobileFeedback.instance.emit(FeedbackCue.select));
        }
      } on ApiError catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(e.message)));
        }
        return;
      } finally {
        _busy = false;
      }
    }

    setState(() => _selected = index);
    if (!LearningSession.enabled) {
      unawaited(MobileFeedback.instance.emit(FeedbackCue.select));
    }
  }

  Future<void> _submitStructured(String response) async {
    final q = _questions[_questionIndex];
    final result = await LearningSession.api.request(
      'siswa/latihan/$_remoteId/jawaban',
      body: {'soal_id': q.id, 'jawaban': response},
    );
    if (mounted) {
      setState(() {
        _selected = 0;
        _correctSelection = result['benar'] == true;
      });
      if (result['benar'] is bool) {
        unawaited(
          MobileFeedback.instance.emit(
            result['benar'] == true
                ? FeedbackCue.correct
                : FeedbackCue.incorrect,
          ),
        );
      }
    }
  }

  bool get _isRight =>
      _selected != null &&
      (LearningSession.enabled
          ? _correctSelection
          : _selected == _questions[_questionIndex].correctAnswerIndex);

  late DateTime _startedAt;
  late String _completionToken;
  int? _recommendationId;
  int _questionIndex = 0;
  int _correct = 0;
  int? _selected;
  bool _finished = false;
  bool _waitingTeacher = false;
  PracticeAttempt? _attempt;
  final List<PracticeAnswerRecord> _answers = [];

  @override
  void initState() {
    super.initState();
    final store = TeacherDemoStore.instance;
    _material = widget.materialId == null
        ? null
        : store.materialById(widget.materialId!);
    final eligible = _material == null || _material.status != 'aktif'
        ? <DemoQuestion>[]
        : store
              .practiceQuestionsForMaterial(
                _material.id,
                questionType: widget.oralReadingOnly
                    ? 'Baca lisan'
                    : 'Pilihan ganda',
              )
              .toList();
    eligible.shuffle(Random());
    _questions = eligible
        .map((item) => item.copyWithIdAndStatus(item.id, item.status))
        .toList(growable: false);
    _localOralSimulation = LearningSession.isDemo && widget.oralReadingOnly;
    if (LearningSession.enabled && _material != null && !_localOralSimulation) {
      _loading = _startRemote();
    }
    _startedAt = DateTime.now();
    _completionToken = '${_startedAt.microsecondsSinceEpoch}-$hashCode';
    final recommendation = StudentDemoStore.instance.activeRecommendation;
    _recommendationId = recommendation?.materialId == _material?.id
        ? recommendation?.id
        : null;
  }

  @override
  Widget build(BuildContext context) {
    void leave() {
      final navigator = Navigator.of(context);
      if (navigator.canPop()) {
        navigator.pop();
      } else {
        navigator.pushReplacementNamed('/siswa/latihan');
      }
    }

    return Column(
      children: [
        SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 12),
            child: LayoutBuilder(
              builder: (context, bounds) {
                final back = IconButton(
                  tooltip: 'Kembali',
                  onPressed: leave,
                  icon: const Icon(Icons.chevron_left),
                  style: IconButton.styleFrom(
                    backgroundColor: ThemePalette.of(context).surface,
                    side: BorderSide(color: ThemePalette.of(context).outline),
                  ),
                );
                final heading = Text(
                  MediaQuery.sizeOf(context).width < 360
                      ? 'Latihan'
                      : _questions.isEmpty
                      ? 'Latihan membaca'
                      : 'Latihan ${_questionIndex + 1} dari ${_questions.length}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                  ),
                );
                final exit = TextButton(
                  onPressed: leave,
                  child: const Text('Keluar'),
                );
                if (bounds.maxWidth < 320 ||
                    MediaQuery.textScalerOf(context).scale(14) > 18) {
                  return Column(
                    children: [
                      if (_localOralSimulation) ...[
                        Container(
                          key: const ValueKey('oral-reading-demo-notice'),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: ThemePalette.of(context)
                                .fillTone(0xFFFFF4D6),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: ThemePalette.of(context)
                                  .strokeTone(0xFFE8C977),
                            ),
                          ),
                          child: const Text(
                            'Mode Demo \u2014 Rekaman hanya digunakan sementara di perangkat ini dan tidak dikirim ke server.',
                          ),
                        ),
                        const SizedBox(height: 14),
                      ],
                      Row(
                        children: [
                          back,
                          Expanded(child: heading),
                          const ThemeToggle(),
                        ],
                      ),
                      Align(
                        alignment: Alignment.centerRight,
                        child: Wrap(
                          spacing: 8,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [const AudioSettingsButton(), exit],
                        ),
                      ),
                    ],
                  );
                }
                return Row(
                  children: [
                    back,
                    Expanded(child: heading),
                    const AudioSettingsButton(),
                    const ThemeToggle(),
                    exit,
                  ],
                );
              },
            ),
          ),
        ),
        Expanded(child: _content(context)),
      ],
    );
  }

  Widget _content(BuildContext context) {
    if (_loading != null) {
      return FutureBuilder<void>(
        future: _loading,
        builder: (context, state) {
          if (state.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state.hasError) {
            return Center(
              child: StudentPanel(
                padding: const EdgeInsets.all(AppTokens.space20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.error_outline_rounded,
                      size: 40,
                      color: ThemePalette.of(context).error,
                    ),
                    const SizedBox(height: AppTokens.space12),
                    const Text(
                      'Gagal memuat latihan',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: AppTokens.space8),
                    Text(
                      studentRequestMessage(
                        state.error!,
                        action: 'memuat latihan',
                      ),
                      style: TextStyle(
                        fontSize: 13,
                        color: ThemePalette.of(context).mutedText,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: AppTokens.space16),
                    StudentAction(
                      label: 'Coba lagi',
                      icon: Icons.refresh_rounded,
                      onPressed: () =>
                          setState(() => _loading = _startRemote()),
                      expanded: false,
                    ),
                  ],
                ),
              ),
            );
          }
          return _exercise(context);
        },
      );
    }
    return _exercise(context);
  }

  Widget _exercise(BuildContext context) {
    final material = _material;
    if (material == null || material.status != 'aktif') {
      return const Center(
        child: StudentEmptyState(message: 'Materi ini belum tersedia.'),
      );
    }
    if (_questions.isEmpty) {
      return const Center(
        child: StudentEmptyState(
          message:
              'Latihan untuk materi ini belum tersedia. Coba materi lain ya!',
        ),
      );
    }
    if (_finished) return _result(context);

    final question = _questions[_questionIndex];
    final answered = _selected != null;
    return Column(
      children: [
        Expanded(
          child: LayoutBuilder(
            builder: (context, bounds) => SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                bounds.maxWidth > 760 ? 36 : 18,
                bounds.maxWidth > 760 ? 18 : 6,
                bounds.maxWidth > 760 ? 36 : 18,
                22,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1160),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              '${_questionIndex + 1} dari ${_questions.length}',
                              style: TextStyle(
                                fontSize: 13,
                                color: ThemePalette.of(context).text,
                              ),
                            ),
                          ),
                          Text(
                            '+${_correct * 10} bintang',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: ThemePalette.of(context).secondary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 9),
                      Row(
                        children: [
                          for (var i = 0; i < _questions.length; i++)
                            Expanded(
                              child: Text(
                                '${i + 1}',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: i == _questionIndex
                                      ? ThemePalette.of(context)
                                            .tone(0xFF173B40)
                                      : ThemePalette.of(context).mutedText,
                                ),
                              ),
                            ),
                        ],
                      ),
                      Row(
                        children: [
                          for (var i = 0; i < _questions.length; i++)
                            Expanded(
                              child: Container(
                                height: 7,
                                margin: EdgeInsets.only(
                                  right: i == _questions.length - 1 ? 0 : 7,
                                ),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(8),
                                  boxShadow: i == _questionIndex
                                      ? [
                                          BoxShadow(
                                            color: ThemePalette.of(context)
                                                .tone(0xFFFFF0B8),
                                            spreadRadius: 3,
                                          ),
                                        ]
                                      : null,
                                  color: i < _questionIndex
                                      ? ThemePalette.of(context)
                                            .fillTone(0xFF176F63)
                                      : i == _questionIndex
                                      ? ThemePalette.of(context)
                                            .fillTone(0xFFF1B83B)
                                      : ThemePalette.of(context)
                                            .fillTone(0xFFDCE8E3),
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      if (bounds.maxWidth >= 760)
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(flex: 9, child: _exercisePrompt(question)),
                            const SizedBox(width: 38),
                            Expanded(
                              flex: 11,
                              child: _exerciseAnswer(
                                context,
                                question,
                                answered,
                                bounds.maxWidth * .52,
                              ),
                            ),
                          ],
                        )
                      else ...[
                        _exercisePrompt(question),
                        const SizedBox(height: 8),
                        Divider(
                          height: 1,
                          color: ThemePalette.of(context).tone(0xFFD7E1DE),
                        ),
                        const SizedBox(height: 18),
                        _exerciseAnswer(
                          context,
                          question,
                          answered,
                          bounds.maxWidth - 36,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        Container(
          width: double.infinity,
          padding: EdgeInsets.fromLTRB(
            18,
            12,
            18,
            12 + MediaQuery.paddingOf(context).bottom,
          ),
          decoration: BoxDecoration(
            color: ThemePalette.of(context).dark
                ? Colors.transparent
                : ThemePalette.of(context).fillTone(0xFFFBF8F0),
            border: Border(
              top: BorderSide(
                color: ThemePalette.of(context).strokeTone(0xFFD7E1DE),
              ),
            ),
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1160),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final compact = constraints.maxWidth < 560;
                  final button = FilledButton(
                    key: const ValueKey('exercise-next'),
                    onPressed: answered ? _submitCurrentAnswer : null,
                    style: FilledButton.styleFrom(
                      foregroundColor: ThemePalette.of(context).dark
                          ? ThemePalette.of(context).background
                          : null,
                      backgroundColor: ThemePalette.of(context)
                          .actionFill(ThemePalette.of(context).primary),
                      disabledBackgroundColor: ThemePalette.of(context)
                          .actionFillTone(0xFF9AC7BC),
                      minimumSize: const Size.fromHeight(
                        AppTokens.studentButtonHeight,
                      ),
                    ),
                    child: Text(
                      _questionIndex == _questions.length - 1
                          ? 'Lihat hasil'
                          : 'Soal berikutnya',
                    ),
                  );
                  final status = Text(
                    answered
                        ? (_localOralSimulation
                              ? 'Rekaman demo siap dilanjutkan.'
                              : 'Jawaban siap diperiksa.')
                        : (_localOralSimulation
                              ? 'Rekam bacaanmu secara lokal untuk melanjutkan.'
                              : 'Pilih satu jawaban untuk melanjutkan.'),
                    textAlign: compact ? TextAlign.center : TextAlign.start,
                    style: TextStyle(
                      fontSize: 12,
                      color: ThemePalette.of(context).mutedText,
                    ),
                  );
                  return compact
                      ? Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [status, const SizedBox(height: 6), button],
                        )
                      : Row(
                          children: [
                            Expanded(child: status),
                            SizedBox(width: 230, child: button),
                          ],
                        );
                },
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _exercisePrompt(DemoQuestion question) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      ReferenceEyebrow(
        question.type == 'Baca lisan'
            ? (_localOralSimulation
                  ? 'BACA LISAN · DEMO LOKAL'
                  : 'BACA DAN REKAM')
            : _stimulusClips.containsKey(question.id)
            ? 'DENGARKAN DAN PILIH'
            : 'BACA DAN PILIH',
      ),
      const SizedBox(height: 7),
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              question.prompt,
              textAlign: TextAlign.left,
              style: TextStyle(
                fontSize: 31,
                height: 1.14,
                letterSpacing: -1.1,
                fontWeight: FontWeight.w600,
                color: ThemePalette.of(context).text,
              ),
            ),
          ),
          if (!_localOralSimulation &&
              (_stimulusClips.containsKey(question.id) ||
                  question.picture.isNotEmpty)) ...[
            const SizedBox(width: 8),
            LearningNarrationButton(
              key: ValueKey('exercise-instruction-audio-$_questionIndex'),
              autoPlay:
                  question.type != 'Baca lisan' &&
                  question.assessment['allow_audio_instruction'] != false,
              path: _remoteId == null
                  ? null
                  : 'learning-audio/practice/${question.id}/instruction?attempt=$_remoteId',
              label: 'Dengarkan instruksi',
              compact: true,
            ),
          ],
        ],
      ),
      if (!_localOralSimulation &&
          !_stimulusClips.containsKey(question.id)) ...[
        const SizedBox(height: 12),
        LearningNarrationButton(
          key: ValueKey('exercise-main-audio-$_questionIndex'),
          autoPlay:
              question.type != 'Baca lisan' &&
              question.picture.isEmpty &&
              question.assessment['allow_audio_instruction'] != false,
          path: _remoteId == null
              ? null
              : 'learning-audio/practice/${question.id}/${question.picture.isNotEmpty ? 'question' : 'instruction'}?attempt=$_remoteId',
          label: question.picture.isNotEmpty
              ? 'Dengarkan bunyinya'
              : 'Dengarkan instruksi',
          prominent: true,
          wide: true,
        ),
      ],
      if (!_localOralSimulation && _stimulusClips.containsKey(question.id)) ...[
        const SizedBox(height: 12),
        _PracticeAudioButton(
          key: ValueKey('exercise-audio-$_questionIndex'),
          clip: _stimulusClips[question.id]!,
        ),
      ],
      if ((LearningSession.enabled || _localOralSimulation) &&
          question.type == 'Baca lisan') ...[
        const SizedBox(height: 20),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: ThemePalette.of(context).fillTone(0xFFEDF6F0),
            border: Border(
              left: BorderSide(
                color: ThemePalette.of(context).strokeTone(0xFF176F63),
                width: 4,
              ),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _localOralSimulation ? 'TARGET BACAAN' : 'BACAANMU',
                style: TextStyle(
                  color: ThemePalette.of(context).tone(0xFF176F63),
                  fontWeight: FontWeight.w800,
                  fontSize: 11,
                  letterSpacing: 1,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                question.targetText ?? '',
                style: TextStyle(
                  fontSize: 29,
                  height: 1.25,
                  fontWeight: FontWeight.w700,
                  color: ThemePalette.of(context).text,
                ),
              ),
              const SizedBox(height: 12),
              if (_localOralSimulation) ...[
                Text(
                  'Rekaman hanya sementara di perangkat ini. Tidak ada nilai atau evaluasi guru.',
                  style: TextStyle(color: ThemePalette.of(context).mutedText),
                ),
                const SizedBox(height: 10),
              ],
              FilledButton.icon(
                onPressed: _selected == null ? _recordOral : null,
                icon: Icon(
                  _localOralSimulation
                      ? Icons.check_circle_outline_rounded
                      : Icons.mic_none_rounded,
                ),
                label: Text(
                  _localOralSimulation
                      ? (_selected != null
                            ? 'Rekaman demo siap'
                            : 'Rekam bacaan')
                      : (_selected != null
                            ? 'Rekaman terkirim'
                            : 'Rekam bacaan'),
                ),
              ),
            ],
          ),
        ),
      ],
    ],
  );

  Widget _exerciseAnswer(
    BuildContext context,
    DemoQuestion question,
    bool answered,
    double availableWidth,
  ) {
    if (LearningSession.enabled &&
        structuredAnswerTypes.contains(question.type)) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          QuestionAttachments(question: question),
          StructuredAnswer(
            key: ValueKey(question.id),
            question: question,
            submitted: answered,
            onSubmit: _submitStructured,
          ),
        ],
      );
    }
    final columns = question.choices.length == 3
        ? 3
        : question.choices.length < 2
        ? 1
        : 2;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        QuestionAttachments(question: question),
        if (question.picture.isNotEmpty) ...[
          Container(
            width: double.infinity,
            constraints: const BoxConstraints(minHeight: 96),
            padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
            decoration: BoxDecoration(
              color: ThemePalette.of(context).fillTone(0xFFFFF0B8),
              borderRadius: BorderRadius.all(Radius.circular(16)),
              border: Border.fromBorderSide(
                BorderSide(
                  color: ThemePalette.of(context).strokeTone(0xFFEBD78D),
                ),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'PETUNJUK SOAL',
                        style: TextStyle(
                          color: ThemePalette.of(context).tone(0xFF806116),
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1,
                        ),
                      ),
                      const SizedBox(height: 5),
                      if (!RegExp(
                        r'[\u{1F300}-\u{1FAFF}\u2600-\u27BF]',
                        unicode: true,
                      ).hasMatch(question.picture))
                        Text(
                          question.picture,
                          style: TextStyle(
                            color: ThemePalette.of(context).text,
                            fontSize: 18,
                            height: 1.2,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                isNeutralAudioInstruction(question.picture)
                    ? const SizedBox(
                        width: 90,
                        height: 90,
                        child: Icon(Icons.volume_up_rounded, size: 38),
                      )
                    : ReferenceQuestionPicture(question.picture),
              ],
            ),
          ),
        ],
        const SizedBox(height: 4),
        Text(
          question.type == 'Baca lisan'
              ? 'Siap mengirim bacaan?'
              : 'Pilih jawaban yang paling sesuai.',
          style: TextStyle(
            color: ThemePalette.of(context).text,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 4),
        if (question.choices.isNotEmpty)
          GridView.count(
            crossAxisCount: columns,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 9,
            crossAxisSpacing: 9,
            childAspectRatio: columns == 3
                ? availableWidth >= 500
                      ? 1.15
                      : 0.9
                : 1.45,
            children: [
              for (var i = 0; i < question.choices.length; i++)
                StudentChoiceTile(
                  key: ValueKey('exercise-answer-$i'),
                  text: question.choices[i],
                  selected: _selected == i,
                  correct: question.correctAnswerIndex == i,
                  enabled: !answered,
                  largeVisual: true,
                  marker:
                      RegExp(
                        r'^[a-z]$',
                        caseSensitive: false,
                      ).hasMatch(question.choices[i])
                      ? question.choices[i].toUpperCase()
                      : String.fromCharCode(65 + i),
                  onTap: () => _choose(i),
                ),
            ],
          ),
        if (answered && !_resumedAnswer && question.type != 'Baca lisan') ...[
          const SizedBox(height: 12),
          Text(
            _isRight
                ? question.correctFeedback
                : 'Tidak apa-apa. ${question.hint}',
            textAlign: TextAlign.left,
            style: TextStyle(
              fontSize: 13,
              height: 1.45,
              color: _isRight
                  ? ThemePalette.of(context).primary
                  : ThemePalette.of(context).coralDark,
            ),
          ),
        ],
      ],
    );
  }

  Future<void> _submitCurrentAnswer() async {
    final material = _material;
    if (material == null) return;
    final question = _questions[_questionIndex];
    if (_localOralSimulation) {
      if (_questionIndex == _questions.length - 1) {
        setState(() => _finished = true);
        unawaited(MobileFeedback.instance.emit(FeedbackCue.exercise));
      } else {
        setState(() {
          _questionIndex++;
          _selected = null;
          _resumedAnswer = false;
        });
      }
      return;
    }
    final selected = _selected!;
    if (LearningSession.enabled) {
      if (_busy) return;
      if (_questionIndex + 1 == _questions.length) {
        _busy = true;
        try {
          final finish = await LearningSession.api.request(
            'siswa/latihan/$_remoteId/selesai',
            body: {},
          );
          await LearningSession.refresh();
          if (!mounted) return;
          _waitingTeacher = finish['data']['status'] == 'waiting_teacher';
          _attempt = StudentDemoStore.instance.practiceHistory
              .where((a) => a.id == _remoteId)
              .firstOrNull;
          setState(() => _finished = true);
          if (!_waitingTeacher && _attempt != null) {
            unawaited(
              MobileFeedback.instance.emit(
                _attempt!.score >= 80
                    ? FeedbackCue.exercise
                    : FeedbackCue.notification,
              ),
            );
          }
        } on ApiError catch (e) {
          if (mounted) {
            ScaffoldMessenger.of(context)
                .showSnackBar(SnackBar(content: Text(e.message)));
          }
        } finally {
          _busy = false;
        }
        return;
      }
    } else {
      final answer = PracticeAnswerRecord(
        questionId: question.id,
        aspect: question.aspect,
        answer: question.choices[selected],
        correctAnswer: question.correctAnswer!,
        isCorrect: selected == question.correctAnswerIndex,
      );
      _answers.add(answer);
      if (answer.isCorrect) _correct++;
    }

    if (_questionIndex == _questions.length - 1) {
      _attempt = StudentDemoStore.instance.completePractice(
        materialId: material.id,
        title: material.title,
        aspect: material.aspect,
        availableQuestionCount: _questions.length,
        questionSnapshots: List.unmodifiable(_questions),
        answers: List.unmodifiable(_answers),
        startedAt: _startedAt,
        finishedAt: DateTime.now(),
        completionToken: _completionToken,
        recommendationId: _recommendationId,
      );
      setState(() => _finished = _attempt != null);
      if (_attempt != null) {
        unawaited(
          MobileFeedback.instance.emit(
            _attempt!.score >= 80
                ? FeedbackCue.exercise
                : FeedbackCue.notification,
          ),
        );
      }
      return;
    }

    setState(() {
      _questionIndex++;
      _selected = null;
      _resumedAnswer = false;
    });
  }

  Widget _result(BuildContext context) {
    if (_localOralSimulation) {
      return ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const SizedBox(height: 28),
          Icon(
            Icons.menu_book_rounded,
            size: 68,
            color: ThemePalette.of(context).primary,
          ),
          const SizedBox(height: 20),
          const StudentPageHeading(
            title: 'Latihan baca lisan selesai',
            subtitle: 'Kamu sudah berlatih membaca dengan suaramu sendiri.',
          ),
          const SizedBox(height: 14),
          const Text(
            'Rekaman sementara sudah dihapus. Tidak ada nilai atau penilaian guru yang dibuat.',
          ),
          const SizedBox(height: 24),
          StudentAction(
            label: 'Kembali ke latihan',
            icon: Icons.arrow_back,
            onPressed: () => Navigator.pop(context),
          ),
        ],
      );
    }
    if (_waitingTeacher) {
      return ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const SizedBox(height: 24),
          Icon(
            Icons.mark_email_read_outlined,
            size: 72,
            color: ThemePalette.of(context).primary,
          ),
          const SizedBox(height: 24),
          const StudentPageHeading(
            title: 'Rekaman terkirim',
            subtitle: 'Terima kasih sudah membaca dengan suaramu sendiri.',
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: ThemePalette.of(context)
                  .fill(ThemePalette.of(context).mint),
              borderRadius: BorderRadius.circular(24),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Menunggu penilaian guru',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
                ),
                SizedBox(height: 10),
                Text(
                  'Jawabanmu sudah tersimpan. Nilai dan catatan akan tersedia setelah guru selesai menilai.',
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          StudentAction(
            label: 'Kembali ke latihan',
            icon: Icons.arrow_back,
            onPressed: () => Navigator.pop(context),
          ),
        ],
      );
    }
    final attempt = _attempt;
    final score = attempt?.score ?? 0;
    final correct = attempt?.correctCount ?? 0;
    final total = attempt?.answeredQuestionCount ?? _questions.length;
    final stars = score >= 85
        ? 3
        : score >= 60
        ? 2
        : 0;
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppTokens.space16,
        AppTokens.space24,
        AppTokens.space16,
        AppTokens.space24,
      ),
      children: [
        TweenAnimationBuilder<double>(
          tween: Tween<double>(begin: .92, end: 1),
          duration: AppMotion.duration(context, AppMotion.entrance),
          builder: (context, scale, child) =>
              Transform.scale(scale: scale, child: child),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 38,
                height: 38,
                margin: const EdgeInsets.only(right: AppTokens.space10),
                decoration: BoxDecoration(
                  color: ThemePalette.of(context)
                      .fill(ThemePalette.of(context).mint),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  score >= 80
                      ? Icons.check_rounded
                      : score >= 60
                      ? Icons.trending_up_rounded
                      : Icons.menu_book_rounded,
                  color: ThemePalette.of(context).primary,
                  size: 23,
                ),
              ),
              for (var i = 0; i < 3; i++)
                Icon(
                  Icons.star_rounded,
                  size: 30,
                  color: i < stars
                      ? ThemePalette.of(context).accent
                      : ThemePalette.of(context).outline,
                ),
            ],
          ),
        ),
        const SizedBox(height: AppTokens.space16),
        Text(
          score >= 80
              ? 'Hebat, ${StudentDemoStore.instance.studentName.split(' ').first}!'
              : score >= 60
              ? 'Terus berkembang, ${StudentDemoStore.instance.studentName.split(' ').first}!'
              : 'Ayo belajar lagi, ${StudentDemoStore.instance.studentName.split(' ').first}!',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w600,
            color: ThemePalette.of(context).text,
          ),
        ),
        const SizedBox(height: AppTokens.space8),
        Text(
          'Kamu menyelesaikan latihan ${_material!.title}.',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 12.5,
            color: ThemePalette.of(context).mutedText,
          ),
        ),
        const SizedBox(height: AppTokens.space20),
        Container(
          padding: const EdgeInsets.all(AppTokens.space16),
          decoration: BoxDecoration(
            color: ThemePalette.of(context).dark
                ? ThemePalette.of(context).featuredSurface
                : ThemePalette.of(context)
                      .fill(ThemePalette.of(context).primary),
            borderRadius: BorderRadius.circular(AppTokens.radiusXLarge),
          ),
          child: Row(
            children: [
              SizedBox(
                width: 76,
                height: 76,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox(
                      width: 76,
                      height: 76,
                      child: CircularProgressIndicator(
                        value: score / 100,
                        strokeWidth: 6,
                        backgroundColor: ThemePalette.of(context)
                            .fill(Colors.white24),
                        color: ThemePalette.of(context).accent,
                      ),
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '$score%',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            color: ThemePalette.of(context).tone(0xFFFFFFFF),
                          ),
                        ),
                        Text(
                          'nilai',
                          style: TextStyle(
                            fontSize: 9,
                            color: ThemePalette.of(context)
                                .resolve(Colors.white70),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppTokens.space16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: ThemePalette.of(context)
                            .fill(ThemePalette.of(context).mint),
                        borderRadius: BorderRadius.circular(
                          AppTokens.radiusRound,
                        ),
                      ),
                      child: Text(
                        score >= 80 ? 'DIKUASAI' : 'TERUS BERLATIH',
                        style: TextStyle(
                          fontSize: 8.5,
                          letterSpacing: 0.6,
                          fontWeight: FontWeight.w900,
                          color: ThemePalette.of(context).primary,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppTokens.space6),
                    Text(
                      '$correct dari $total benar',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: ThemePalette.of(context).tone(0xFFFFFFFF),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Nilai ini berasal dari jawaban yang diperiksa pada latihan ini.',
                      style: TextStyle(
                        fontSize: 11.5,
                        height: 1.4,
                        color: ThemePalette.of(context).resolve(Colors.white70),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppTokens.space16),
        StudentAction(
          key: const ValueKey('exercise-see-progress'),
          label: 'Lihat kemajuanku',
          icon: Icons.show_chart_rounded,
          onPressed: () =>
              Navigator.pushReplacementNamed(context, '/siswa/perkembangan'),
        ),
        const SizedBox(height: AppTokens.space10),
        OutlinedButton(
          key: const ValueKey('exercise-home'),
          onPressed: () => Navigator.pushReplacementNamed(context, '/siswa'),
          style: OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(AppTokens.studentButtonHeight),
            side: BorderSide(color: ThemePalette.of(context).outline),
            foregroundColor: ThemePalette.of(context).primary,
          ),
          child: const Text('Kembali ke beranda'),
        ),
        Center(
          child: TextButton(
            key: const ValueKey('exercise-repeat'),
            onPressed: () => setState(() {
              if (LearningSession.enabled) _loading = _startRemote();
              _questionIndex = 0;
              _correct = 0;
              _selected = null;
              _answers.clear();
              _attempt = null;
              _startedAt = DateTime.now();
              _completionToken =
                  '${_startedAt.microsecondsSinceEpoch}-$hashCode';
              final recommendation =
                  StudentDemoStore.instance.activeRecommendation;
              _recommendationId =
                  recommendation != null &&
                      recommendation.materialId == _material.id
                  ? recommendation.id
                  : null;
              _finished = false;
            }),
            child: Text(
              'Ulangi latihan',
              style: TextStyle(
                fontSize: 12,
                color: ThemePalette.of(context).secondary,
              ),
            ),
          ),
        ),
        if (attempt != null) ...[
          const SizedBox(height: AppTokens.space8),
          StudentAction(
            key: const ValueKey('exercise-record-reading'),
            label: 'Baca dengan suara',
            icon: Icons.mic_none_rounded,
            color: ThemePalette.of(context).secondary,
            onPressed: () => Navigator.pushNamed(
              context,
              '/siswa/rekaman',
              arguments: _material.title,
            ),
          ),
        ],
      ],
    );
  }
}
