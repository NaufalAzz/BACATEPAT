import '../../core/theme/theme_palette.dart';

import 'package:flutter/material.dart';

import 'reference_design.dart';
import '../motion/app_motion.dart';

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
    color: ThemePalette.of(context).fill(ThemePalette.of(context).surface),
    child: SafeArea(
      top: false,
      child: Container(
        height: 80,
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(color: ThemePalette.of(context).outline),
          ),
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
                        if (selected == i && ThemePalette.of(context).dark)
                          Positioned.fill(
                            top: 8,
                            bottom: 8,
                            left: 4,
                            right: 4,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: ThemePalette.of(context).mint,
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                          ),
                        if (selected == i && !teacher)
                          Positioned(
                            top: 0,
                            child: Container(
                              width: 32,
                              height: 3,
                              decoration: BoxDecoration(
                                color: ThemePalette.of(context)
                                    .fill(ThemePalette.of(context).accent),
                                borderRadius: const BorderRadius.vertical(
                                  bottom: Radius.circular(3),
                                ),
                              ),
                            ),
                          ),
                        AnimatedScale(
                          scale:
                              selected == i &&
                                  !MediaQuery.disableAnimationsOf(context)
                              ? 1.045
                              : 1,
                          duration: AppMotion.duration(
                            context,
                            AppMotion.standard,
                          ),
                          curve: AppMotion.curve,
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Image.asset(
                                'assets/images/reference/${teacher ? 'guru' : 'siswa'}-nav-${(teacher ? ['home', 'students', 'classes', 'book', 'more'] : ['home', 'book', 'book', 'progress', 'profile'])[i]}.png',
                                width: 22,
                                height: 24,
                                color: selected == i
                                    ? (teacher
                                          ? ThemePalette.of(
                                              context,
                                            ).resolve(ReferenceDesign.teacher)
                                          : ThemePalette.of(context).primary)
                                    : ThemePalette.of(context).tone(0xFF758888),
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
                                            ? ThemePalette.of(
                                                context,
                                              ).resolve(ReferenceDesign.teacher)
                                            : ThemePalette.of(context).primary)
                                      : ThemePalette.of(context).mutedText,
                                ),
                              ),
                            ],
                          ),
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
