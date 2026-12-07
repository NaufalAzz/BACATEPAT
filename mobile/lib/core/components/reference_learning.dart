import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';
import 'reference_design.dart';

class ReferenceLearningTile extends StatelessWidget {
  const ReferenceLearningTile({
    required this.title,
    required this.subtitle,
    required this.glyph,
    required this.onTap,
    this.eyebrow,
    this.tint = AppTokens.mint,
    this.progress,
    this.trailing,
    this.teacher = false,
    super.key,
  });
  final String title, subtitle, glyph;
  final String? eyebrow;
  final VoidCallback onTap;
  final Color tint;
  final double? progress;
  final Widget? trailing;
  final bool teacher;
  @override
  Widget build(BuildContext context) => Material(
    color: teacher ? Colors.transparent : AppTokens.surface,
    shape: teacher
        ? const Border(
            bottom: BorderSide(color: ReferenceDesign.teacherHairline),
          )
        : RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: const BorderSide(color: AppTokens.outline),
          ),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: EdgeInsets.all(teacher ? 16 : 13),
        child: Row(
          children: [
            Container(
              width: teacher ? 54 : 66,
              height: teacher ? 58 : 72,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: tint,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(10),
                  topRight: Radius.circular(26),
                  bottomLeft: Radius.circular(10),
                  bottomRight: Radius.circular(10),
                ),
              ),
              child: Text(
                glyph,
                style: const TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (eyebrow != null) ...[
                    Text(
                      eyebrow!.toUpperCase(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 9.5,
                        letterSpacing: 0.9,
                        fontWeight: FontWeight.w700,
                        color: ReferenceDesign.teacherBody,
                      ),
                    ),
                    const SizedBox(height: 5),
                  ],
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 13,
                      color: ReferenceDesign.teacherBody,
                    ),
                  ),
                  if (progress != null) ...[
                    const SizedBox(height: 10),
                    LinearProgressIndicator(
                      value: progress!.clamp(0, 1),
                      minHeight: 4,
                      color: AppTokens.primary,
                      backgroundColor: AppTokens.outline,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 9),
            trailing ??
                const Icon(
                  Icons.arrow_forward,
                  color: AppTokens.mutedText,
                  size: 20,
                ),
          ],
        ),
      ),
    ),
  );
}

class ReferenceLetterFeature extends StatelessWidget {
  const ReferenceLetterFeature({
    required this.onTap,
    this.home = false,
    super.key,
  });
  final VoidCallback onTap;
  final bool home;
  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.only(right: home ? 6 : 0, bottom: home ? 6 : 0),
    decoration: BoxDecoration(
      color: home ? AppTokens.accent : AppTokens.primaryDark,
      borderRadius: ReferenceDesign.panelRadius,
    ),
    child: Material(
      color: home ? AppTokens.primary : AppTokens.primaryDark,
      borderRadius: ReferenceDesign.panelRadius,
      child: InkWell(
        onTap: onTap,
        borderRadius: ReferenceDesign.panelRadius,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: !home
              ? const _PracticeFeatureBody()
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: ReferenceEyebrow(
                            home ? 'Langkah berikutnya' : 'Pengalaman utama',
                            color: home
                                ? const Color(0xFFFFEAA7)
                                : AppTokens.accent,
                            fontSize: 10,
                          ),
                        ),
                        if (home)
                          const Text(
                            '01',
                            style: TextStyle(
                              color: Color(0xFFFFEAA7),
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 22),
                    Text(
                      home ? 'Kenali bunyi dan bentuk huruf.' : 'Kenali Huruf',
                      style: TextStyle(
                        fontSize: home ? 30 : 23,
                        height: 1.2,
                        letterSpacing: -1,
                        color: AppTokens.surface,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      home
                          ? 'Mulai dengan huruf A, lalu dengarkan contoh katanya.'
                          : 'Jelajahi A–Z dengan bunyi dan contoh kata',
                      style: const TextStyle(
                        fontSize: 16,
                        color: Color(0xFFD7EFEB),
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 22),
                    if (home)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 20),
                        child: Row(
                          children: [
                            for (var i = 0; i < 4; i++)
                              Container(
                                width: 22,
                                height: 3,
                                margin: const EdgeInsets.only(right: 6),
                                color: i == 0
                                    ? AppTokens.accent
                                    : const Color(0xFF4F9B8E),
                              ),
                          ],
                        ),
                      ),
                    if (home)
                      ReferenceAction(
                        label: 'Mulai Kenali Huruf',
                        minimumHeight: 54,
                        backgroundColor: AppTokens.surface,
                        secondary: true,
                        onPressed: onTap,
                      )
                    else
                      const Icon(Icons.arrow_forward, color: AppTokens.surface),
                  ],
                ),
        ),
      ),
    ),
  );
}

class _PracticeFeatureBody extends StatelessWidget {
  const _PracticeFeatureBody();
  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(minHeight: 194),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Row(
          children: [
            Icon(
              Icons.auto_awesome_outlined,
              size: 18,
              color: AppTokens.accent,
            ),
            SizedBox(width: 8),
            Expanded(
              child: ReferenceEyebrow(
                'Pengalaman utama',
                color: AppTokens.accent,
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Expanded(
              child: Text(
                'Kenali Huruf',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 21,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: 16),
            SizedBox(
              width: 47,
              child: Text(
                'Jelajahi A\u2013Z dengan bunyi dan contoh kata',
                style: TextStyle(
                  color: Color(0xFFD7EFEB),
                  fontSize: 12.7,
                  height: 1.5,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        const Align(
          alignment: Alignment.centerLeft,
          child: Icon(Icons.arrow_forward, color: Colors.white),
        ),
      ],
    ),
  );
}
