import '../../../core/theme/theme_palette.dart';

import 'package:flutter/material.dart';

import '../../../core/api/learning_session.dart';
import '../../teacher/teacher_demo_store.dart';
import '../student_widgets.dart';
import '../practice/reading_practice_request.dart';

class StudentVoiceReadingListPage extends StatelessWidget {
  const StudentVoiceReadingListPage({super.key});

  @override
  Widget build(BuildContext context) {
    if (!LearningSession.enabled) {
      return const _ReadingUnavailable(
        message: 'Daftar bacaan dan pengiriman rekaman memerlukan koneksi ke akun belajar BACATEPAT.',
      );
    }

    final store = TeacherDemoStore.instance;
    final eligible = store.questions.where(
      (question) =>
          question.type == 'Baca lisan' &&
          question.status == 'disetujui' &&
          question.usage != 'diagnostik' &&
          question.materialId != null,
    );
    final grouped = <int, List<DemoQuestion>>{};
    for (final question in eligible) {
      final material = store.materialById(question.materialId!);
      if (material == null || material.status != 'aktif') continue;
      grouped.putIfAbsent(material.id, () => []).add(question);
    }
    final entries = grouped.entries.toList()
      ..sort(
        (a, b) => store
            .materialById(a.key)!
            .title
            .compareTo(store.materialById(b.key)!.title),
      );

    return LayoutBuilder(
      builder: (context, constraints) {
        final desktop = constraints.maxWidth >= 820;
        return ListView(
          padding: EdgeInsets.fromLTRB(
            desktop ? 36 : 20,
            18,
            desktop ? 36 : 20,
            36,
          ),
          children: [
            _ReadingHero(count: entries.length, desktop: desktop),
            const SizedBox(height: 30),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      StudentSectionLabel(
                        'Tersedia untukmu',
                        color: ThemePalette.of(context).primary,
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Latihan membaca',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  '${entries.length} materi',
                  style: TextStyle(
                    color: ThemePalette.of(context).mutedText,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            if (entries.isEmpty)
              const StudentEmptyState(
                icon: Icons.menu_book_outlined,
                message: 'Belum ada latihan baca lisan yang disetujui Guru untuk kelasmu.',
              )
            else
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: entries.length,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: desktop
                      ? (constraints.maxWidth > 1120 ? 3 : 2)
                      : 1,
                  mainAxisExtent: desktop ? 218 : 190,
                  crossAxisSpacing: 14,
                  mainAxisSpacing: 14,
                ),
                itemBuilder: (context, index) {
                  final entry = entries[index];
                  final material = store.materialById(entry.key)!;
                  final question = entry.value.first;
                  return _ReadingMaterialTile(
                    title: material.title,
                    aspect: aspectLabel(material.aspect),
                    level: material.level,
                    target: question.targetText ?? '',
                    questionCount: entry.value.length,
                    onTap: () => Navigator.pushNamed(
                      context,
                      '/siswa/latihan/materi',
                      arguments: ReadingPracticeRequest(material.id),
                    ),
                  );
                },
              ),
          ],
        );
      },
    );
  }
}

class _ReadingHero extends StatelessWidget {
  const _ReadingHero({required this.count, required this.desktop});
  final int count;
  final bool desktop;

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: ThemePalette.of(context).dark
          ? ThemePalette.of(context).featuredSurface
          : ThemePalette.of(context).fillTone(0xFF176F63),
      borderRadius: BorderRadius.only(
        topLeft: Radius.circular(14),
        topRight: Radius.circular(54),
        bottomLeft: Radius.circular(14),
        bottomRight: Radius.circular(14),
      ),
      boxShadow: [
        BoxShadow(
          color: ThemePalette.of(context).tone(0xFFF1B83B),
          offset: Offset(6, 6),
        ),
      ],
    ),
    padding: EdgeInsets.fromLTRB(
      desktop ? 34 : 22,
      desktop ? 30 : 24,
      desktop ? 30 : 22,
      desktop ? 30 : 24,
    ),
    child: Flex(
      direction: desktop ? Axis.horizontal : Axis.vertical,
      crossAxisAlignment: desktop
          ? CrossAxisAlignment.center
          : CrossAxisAlignment.start,
      children: [
        if (desktop)
          Expanded(child: _heroText(context, desktop))
        else
          _heroText(context, desktop),
        if (desktop) const SizedBox(width: 28) else const SizedBox(height: 20),
        Align(
          alignment: desktop ? Alignment.center : Alignment.centerRight,
          child: Container(
            width: 104,
            height: 122,
            decoration: BoxDecoration(
              color: ThemePalette.of(context).fillTone(0xFFFFFEFA),
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(56),
                topRight: Radius.circular(56),
                bottomLeft: Radius.circular(24),
                bottomRight: Radius.circular(24),
              ),
            ),
            child: Icon(
              Icons.mic_none_rounded,
              color: ThemePalette.of(context).tone(0xFF176F63),
              size: 38,
            ),
          ),
        ),
      ],
    ),
  );

  Widget _heroText(BuildContext context, bool desktop) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        'LATIHAN MEMBACA NYARING',
        style: TextStyle(
          color: ThemePalette.of(context).tone(0xFFFFF0B8),
          fontSize: 11,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.2,
        ),
      ),
      const SizedBox(height: 12),
      Text(
        'Suaramu membuat cerita hidup.',
        style: TextStyle(
          color: ThemePalette.of(context).tone(0xFFFFFFFF),
          fontSize: desktop ? 38 : 30,
          height: 1.12,
          fontWeight: FontWeight.w600,
          letterSpacing: -1.1,
        ),
      ),
      const SizedBox(height: 10),
      Text(
        'Pilih bacaan dari Gurumu, lalu rekam dengan suara yang jelas dan nyaman.',
        style: TextStyle(
          color: ThemePalette.of(context).tone(0xFFE1F0EB),
          fontSize: 14,
          height: 1.45,
        ),
      ),
      const SizedBox(height: 12),
      Text(
        '$count materi tersedia',
        style: TextStyle(
          color: ThemePalette.of(context).tone(0xFFFFF0B8),
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    ],
  );
}

class _ReadingMaterialTile extends StatelessWidget {
  const _ReadingMaterialTile({
    required this.title,
    required this.aspect,
    required this.level,
    required this.target,
    required this.questionCount,
    required this.onTap,
  });
  final String title;
  final String aspect;
  final int level;
  final String target;
  final int questionCount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: ThemePalette.of(context).fillTone(0xFFF0F7F2),
    shape: RoundedRectangleBorder(
      side: BorderSide(color: ThemePalette.of(context).strokeTone(0xFFB8D3C8)),
      borderRadius: const BorderRadius.only(
        topLeft: Radius.circular(22),
        topRight: Radius.circular(22),
        bottomLeft: Radius.circular(8),
        bottomRight: Radius.circular(22),
      ),
    ),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 54,
                  height: 54,
                  decoration: BoxDecoration(
                    color: ThemePalette.of(context).fillTone(0xFFDCEEE5),
                    borderRadius: BorderRadius.only(
                      topLeft: Radius.circular(28),
                      topRight: Radius.circular(28),
                      bottomRight: Radius.circular(16),
                      bottomLeft: Radius.circular(8),
                    ),
                  ),
                  child: Icon(
                    Icons.menu_book_rounded,
                    color: ThemePalette.of(context).tone(0xFF176F63),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: ThemePalette.of(context).text,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              target,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 15,
                height: 1.35,
                fontWeight: FontWeight.w600,
                color: ThemePalette.of(context).tone(0xFF173B40),
              ),
            ),
            const Spacer(),
            Row(
              children: [
                Expanded(
                  child: Text(
                    '$aspect · Tingkat $level · $questionCount bacaan',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      color: ThemePalette.of(context).mutedText,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  Icons.arrow_forward_rounded,
                  color: ThemePalette.of(context).tone(0xFF176F63),
                  size: 21,
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

class _ReadingUnavailable extends StatelessWidget {
  const _ReadingUnavailable({required this.message});
  final String message;
  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: StudentEmptyState(
        icon: Icons.cloud_off_outlined,
        message: message,
      ),
    ),
  );
}
