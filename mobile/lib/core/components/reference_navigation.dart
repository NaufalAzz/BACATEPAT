import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';
import 'reference_design.dart';

class ReferenceNavigation extends StatelessWidget {
  const ReferenceNavigation({
    required this.labels,
    required this.icons,
    required this.selected,
    required this.onTap,
    this.teacher = false,
    this.itemKeys,
    super.key,
  });
  final List<String> labels;
  final List<IconData> icons;
  final int selected;
  final ValueChanged<int> onTap;
  final bool teacher;
  final List<Key>? itemKeys;
  @override
  Widget build(BuildContext context) => Material(
    color: AppTokens.surface,
    child: SafeArea(
      top: false,
      child: Container(
        height: 80,
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: AppTokens.outline)),
        ),
        child: Row(
          children: [
            for (var i = 0; i < labels.length; i++)
              Expanded(
                child: Semantics(
                  selected: selected == i,
                  button: true,
                  child: InkWell(
                    key: itemKeys?[i],
                    onTap: () => onTap(i),
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        if (selected == i)
                          Positioned(
                            top: 0,
                            child: Container(
                              width: 32,
                              height: 3,
                              decoration: BoxDecoration(
                                color: teacher
                                    ? ReferenceDesign.orange
                                    : AppTokens.accent,
                                borderRadius: const BorderRadius.vertical(
                                  bottom: Radius.circular(3),
                                ),
                              ),
                            ),
                          ),
                        Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Image.asset(
                              'assets/images/reference/${teacher ? 'guru' : 'siswa'}-nav-${(teacher ? ['home', 'students', 'classes', 'book', 'more'] : ['home', 'book', 'progress', 'profile'])[i]}.png',
                              width: 22,
                              height: 24,
                              color: selected == i
                                  ? (teacher
                                        ? ReferenceDesign.teacher
                                        : AppTokens.primary)
                                  : const Color(0xFF758888),
                              colorBlendMode: BlendMode.srcIn,
                              excludeFromSemantics: true,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              labels[i],
                              maxLines: 1,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: selected == i
                                    ? FontWeight.w800
                                    : FontWeight.w400,
                                color: selected == i
                                    ? (teacher
                                          ? ReferenceDesign.teacher
                                          : AppTokens.primary)
                                    : AppTokens.mutedText,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    ),
  );
}
