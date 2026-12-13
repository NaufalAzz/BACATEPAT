import '../../core/theme/theme_palette.dart';

import 'package:flutter/material.dart';

import 'reference_design.dart';
import '../motion/app_motion.dart';

class ReferencePersonRow extends StatelessWidget {
  const ReferencePersonRow({
    required this.name,
    required this.subtitle,
    required this.onTap,
    required this.onEdit,
    required this.onStatus,
    required this.active,
    this.support = false,
    this.score,
    super.key,
  });
  final String name, subtitle;
  final bool active, support;
  final int? score;
  final VoidCallback onTap, onEdit, onStatus;
  @override
  Widget build(BuildContext context) => MotionPress(
    child: Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: ThemePalette.of(context).fill(ThemePalette.of(context).surface),
        borderRadius: ReferenceDesign.tileRadius,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 8, 16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  radius: 20,
                  backgroundColor: support
                      ? ThemePalette.of(context)
                            .fill(ThemePalette.of(context).coralSoft)
                      : ThemePalette.of(context)
                            .fill(ReferenceDesign.teacherTile),
                  child: Text(
                    name
                        .split(' ')
                        .map((p) => p.characters.first)
                        .take(2)
                        .join(),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: ThemePalette.of(context)
                          .resolve(ReferenceDesign.teacherDeep),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              name,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          PopupMenuButton<String>(
                            tooltip: 'Aksi siswa',
                            padding: EdgeInsets.zero,
                            iconSize: 18,
                            icon: Icon(
                              Icons.arrow_forward,
                              size: 18,
                              color: ThemePalette.of(context)
                                  .resolve(ReferenceDesign.teacher),
                            ),
                            onSelected: (value) =>
                                value == 'edit' ? onEdit() : onStatus(),
                            itemBuilder: (_) => [
                              const PopupMenuItem(
                                value: 'edit',
                                child: Text('Ubah data'),
                              ),
                              PopupMenuItem(
                                value: 'status',
                                child: Text(
                                  active ? 'Nonaktifkan' : 'Aktifkan',
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      Text(
                        support ? '$subtitle · perlu pendampingan' : subtitle,
                        style: TextStyle(
                          fontSize: 12.5,
                          color: ThemePalette.of(context)
                              .resolve(ReferenceDesign.teacherBody),
                        ),
                      ),
                      if (score != null) ...[
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(3),
                                child: LinearProgressIndicator(
                                  value: score! / 100,
                                  minHeight: 4,
                                  color: ThemePalette.of(context)
                                      .resolve(ReferenceDesign.teacher),
                                  backgroundColor: ThemePalette.of(context)
                                      .fill(ReferenceDesign.teacherCanvas),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Text(
                              '$score%',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: ThemePalette.of(context)
                                    .resolve(ReferenceDesign.teacherBody),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class ReferenceClassRow extends StatelessWidget {
  const ReferenceClassRow({
    required this.name,
    required this.count,
    required this.year,
    required this.onTap,
    required this.onEdit,
    required this.onDelete,
    super.key,
  });
  final String name, year;
  final int count;
  final VoidCallback onTap, onEdit, onDelete;
  @override
  Widget build(BuildContext context) => Material(
    color: Colors.transparent,
    child: InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: ThemePalette.of(context)
                  .stroke(ReferenceDesign.teacherHairline),
            ),
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 58,
              height: 62,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: ThemePalette.of(context)
                    .fill(ReferenceDesign.teacherTile),
                borderRadius: ReferenceDesign.tileRadius,
              ),
              child: Semantics(
                label: name,
                child: ExcludeSemantics(
                  child: Text(
                    _classMark(name),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                      color: ThemePalette.of(context).text,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    year,
                    style: TextStyle(
                      fontSize: 11,
                      color: ThemePalette.of(context)
                          .resolve(ReferenceDesign.teacherBody),
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    name,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '$count siswa',
                    style: TextStyle(
                      fontSize: 12,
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
              icon: Icon(
                Icons.arrow_forward,
                size: 18,
                color: ThemePalette.of(context)
                    .resolve(ReferenceDesign.teacher),
              ),
              onSelected: (value) => value == 'edit' ? onEdit() : onDelete(),
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'edit', child: Text('Ubah kelas')),
                PopupMenuItem(value: 'delete', child: Text('Hapus kelas')),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

String _classMark(String name) {
  final value = name.trim();
  if (value.length <= 4) return value;
  final label = value.replaceFirst(
    RegExp(r'^kelas\s+', caseSensitive: false),
    '',
  );
  final words = label.split(RegExp(r'\s+'));
  if (words.first.length <= 4) return words.first.toUpperCase();
  if (words.length > 1) {
    return words.take(3).map((word) => word[0]).join().toUpperCase();
  }
  return value.characters.take(3).toString().toUpperCase();
}
