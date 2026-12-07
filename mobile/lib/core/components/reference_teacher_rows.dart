import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';
import 'reference_design.dart';

class ReferencePersonRow extends StatelessWidget {
  const ReferencePersonRow({
    required this.name,
    required this.subtitle,
    required this.onTap,
    required this.onEdit,
    required this.onStatus,
    required this.active,
    this.support = false,
    super.key,
  });
  final String name, subtitle;
  final bool active, support;
  final VoidCallback onTap, onEdit, onStatus;
  @override
  Widget build(BuildContext context) => Material(
    color: AppTokens.surface,
    borderRadius: BorderRadius.zero,
    child: InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 20, 0, 20),
        decoration: const BoxDecoration(
          border: Border(
            bottom: BorderSide(color: AppTokens.outline),
            left: BorderSide(color: AppTokens.outline),
            right: BorderSide(color: AppTokens.outline),
          ),
        ),
        child: Row(
          children: [
            CircleAvatar(
              radius: 21,
              backgroundColor: support
                  ? AppTokens.coralSoft
                  : const Color(0xFFE1EDF3),
              child: Text(
                name.split(' ').map((p) => p.characters.first).take(2).join(),
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppTokens.mutedText,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 3),
              color: support ? AppTokens.coralSoft : const Color(0xFFE6EFF8),
              child: Text(
                !active
                    ? 'Nonaktif'
                    : support
                    ? 'Perlu bimbingan'
                    : 'Stabil',
                style: TextStyle(
                  fontSize: 10,
                  color: support
                      ? AppTokens.coralDark
                      : ReferenceDesign.teacher,
                ),
              ),
            ),
            PopupMenuButton<String>(
              tooltip: 'Aksi siswa',
              padding: EdgeInsets.zero,
              iconSize: 17,
              icon: const Icon(Icons.arrow_forward, size: 17),
              onSelected: (value) => value == 'edit' ? onEdit() : onStatus(),
              itemBuilder: (_) => [
                const PopupMenuItem(value: 'edit', child: Text('Ubah data')),
                PopupMenuItem(
                  value: 'status',
                  child: Text(active ? 'Nonaktifkan' : 'Aktifkan'),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

class ReferenceClassRow extends StatelessWidget {
  const ReferenceClassRow({
    required this.name,
    required this.count,
    required this.score,
    required this.onTap,
    required this.onEdit,
    required this.onDelete,
    super.key,
  });
  final String name;
  final int count, score;
  final VoidCallback onTap, onEdit, onDelete;
  @override
  Widget build(BuildContext context) => Material(
    color: ReferenceDesign.teacherCanvas,
    shape: const Border(bottom: BorderSide(color: Color(0xFFD8E1EB))),
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(0, 16, 0, 16),
        child: Row(
          children: [
            Container(
              width: 60,
              height: 65,
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                color: Color(0xFFDCE9F4),
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(8),
                  topRight: Radius.circular(28),
                  bottomLeft: Radius.circular(8),
                  bottomRight: Radius.circular(8),
                ),
              ),
              child: Semantics(
                label: name,
                child: ExcludeSemantics(
                  child: Text(
                    _classMark(name),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Kelas $name',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '$count siswa · Rata-rata $score%',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppTokens.mutedText,
                    ),
                  ),
                  const SizedBox(height: 10),
                  LinearProgressIndicator(
                    value: score / 100,
                    minHeight: 3,
                    color: ReferenceDesign.teacher,
                    backgroundColor: Colors.white,
                  ),
                ],
              ),
            ),
            PopupMenuButton<String>(
              tooltip: 'Aksi kelas',
              icon: const Icon(Icons.arrow_forward, size: 18),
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
