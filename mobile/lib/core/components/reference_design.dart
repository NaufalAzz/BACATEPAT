import '../../core/theme/theme_palette.dart';

import 'package:flutter/material.dart';

import '../theme/theme_storage.dart';
import '../motion/app_motion.dart';

abstract final class ReferenceDesign {
  static const teacher = Color(0xFF315F8F);
  static const teacherDeep = Color(0xFF193B57);
  static const teacherCanvas = Color(0xFFF5F8FC);
  static const teacherBar = Color(0xFFF8FAFF);
  static const teacherTint = Color(0xFFEEF4FA);
  static const teacherTile = Color(0xFFDCE9F4);
  static const teacherHairline = Color(0xFFD8E1EB);
  static const teacherBody = Color(0xFF58718D);
  static const orange = Color(0xFFF49A43);
  static const panelRadius = BorderRadius.only(
    topLeft: Radius.circular(8),
    topRight: Radius.circular(28),
    bottomLeft: Radius.circular(8),
    bottomRight: Radius.circular(8),
  );
  static const tileRadius = BorderRadius.only(
    topLeft: Radius.circular(10),
    topRight: Radius.circular(30),
    bottomLeft: Radius.circular(10),
    bottomRight: Radius.circular(10),
  );
  static const pagePadding = EdgeInsets.fromLTRB(20, 18, 20, 32);
}

class ReadingPreferences extends ChangeNotifier {
  static final instance = ReadingPreferences();
  bool teacherLargerText = false;
  bool reducedMotion = false;
  Future<void> _saving = Future.value();
  Future<void> load() async {
    try {
      reducedMotion = await readReducedMotion();
    } catch (_) {
      reducedMotion = false;
    }
    notifyListeners();
  }

  void setTeacherLargerText(bool value) {
    teacherLargerText = value;
    notifyListeners();
  }

  void setReducedMotion(bool value) {
    if (reducedMotion == value) return;
    reducedMotion = value;
    notifyListeners();
    _saving = _saving.then((_) async {
      try {
        await writeReducedMotion(value);
      } catch (_) {
        // The visible preference still works if local storage is unavailable.
      }
    });
  }

  Future<void> get saved => _saving;
}

class ReferenceBrand extends StatelessWidget {
  const ReferenceBrand({
    this.teacher = false,
    this.section,
    this.size = 38,
    super.key,
  });
  final bool teacher;
  final String? section;
  final double size;
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Flexible(
        flex: 3,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: ThemePalette.of(context).brandBackdrop,
            borderRadius: BorderRadius.circular(6),
          ),
          child: Image.asset(
            'assets/images/reference/brand-${teacher ? 'teacher' : 'student'}${ThemePalette.of(context).dark ? '-dark' : ''}.png',
            width: size * 174 / 44,
            height: size * 49 / 44,
            fit: BoxFit.contain,
            alignment: Alignment.centerLeft,
            scale: 2,
            filterQuality: FilterQuality.high,
            semanticLabel: 'BACATEPAT',
          ),
        ),
      ),
      if (section != null && section!.isNotEmpty) ...[
        Container(
          height: 28,
          width: 1,
          margin: const EdgeInsets.symmetric(horizontal: 12),
          color: ThemePalette.of(context).outline,
        ),
        Flexible(
          flex: section!.length >= 10 ? 2 : 1,
          child: Text(
            section!,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: MediaQuery.sizeOf(context).width < 430 ? 14 : 18,
              fontWeight: FontWeight.w400,
            ),
          ),
        ),
      ],
    ],
  );
}

class ReferenceEyebrow extends StatelessWidget {
  const ReferenceEyebrow(
    this.text, {
    this.teacher = false,
    this.color,
    this.fontSize = 12,
    super.key,
  });
  final String text;
  final bool teacher;
  final Color? color;
  final double fontSize;
  @override
  Widget build(BuildContext context) => Text(
    text.toUpperCase(),
    style: TextStyle(
      fontSize: fontSize,
      fontWeight: FontWeight.w800,
      letterSpacing: 1.3,
      color:
          color ??
          (teacher
              ? ThemePalette.of(context).resolve(ReferenceDesign.teacher)
              : ThemePalette.of(context).primary),
    ),
  );
}

class ReferencePanel extends StatelessWidget {
  const ReferencePanel({
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.color,
    super.key,
  });
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? color;
  @override
  Widget build(BuildContext context) => Material(
    color: color == null
        ? ThemePalette.of(context).fill(ThemePalette.of(context).surface)
        : ThemePalette.of(context).fill(color!),
    shape: RoundedRectangleBorder(
      side: BorderSide(color: ThemePalette.of(context).outline),
      borderRadius: ReferenceDesign.panelRadius,
    ),
    child: Padding(padding: padding, child: child),
  );
}

class ReferenceFieldLabel extends StatelessWidget {
  const ReferenceFieldLabel(this.label, {this.compact = false, super.key});
  final String label;
  final bool compact;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(
      label,
      style: TextStyle(
        fontSize: compact ? 13.5 : 16,
        fontWeight: compact ? FontWeight.w700 : FontWeight.w800,
        color: ThemePalette.of(context).text,
      ),
    ),
  );
}

class ReferenceAction extends StatelessWidget {
  const ReferenceAction({
    required this.label,
    required this.onPressed,
    this.teacher = false,
    this.secondary = false,
    this.arrow = true,
    this.minimumHeight = 56,
    this.backgroundColor,
    super.key,
  });
  final String label;
  final VoidCallback? onPressed;
  final bool teacher, secondary, arrow;
  final double minimumHeight;
  final Color? backgroundColor;
  @override
  Widget build(BuildContext context) {
    final color = teacher
        ? ThemePalette.of(context).resolve(ReferenceDesign.teacher)
        : ThemePalette.of(context).primary;
    return MotionPress(
      enabled: onPressed != null,
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          boxShadow: secondary || ThemePalette.of(context).dark
              ? null
              : [
                  BoxShadow(
                    color: ThemePalette.of(context).shadow(
                      teacher
                          ? ThemePalette.of(context)
                                .resolve(ReferenceDesign.teacherDeep)
                          : ThemePalette.of(context).primaryDark,
                    ),
                    offset: const Offset(0, 4),
                  ),
                ],
        ),
        child: FilledButton(
          onPressed: onPressed,
          style: FilledButton.styleFrom(
            minimumSize: Size(48, minimumHeight),
            backgroundColor:
                !secondary &&
                    backgroundColor == null &&
                    ThemePalette.of(context).dark
                ? ThemePalette.of(context).primaryFill
                : ThemePalette.of(context).fill(
                    backgroundColor ??
                        (secondary
                            ? ThemePalette.of(context).background
                            : color),
                  ),
            foregroundColor: secondary
                ? color
                : ThemePalette.of(context).onPrimaryAction,
            side: secondary ? BorderSide(color: color) : null,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (arrow) const Icon(Icons.arrow_forward, size: 21),
            ],
          ),
        ),
      ),
    );
  }
}

class ReferenceFilter extends StatelessWidget {
  const ReferenceFilter({
    required this.label,
    required this.selected,
    required this.onTap,
    this.teacher = false,
    super.key,
  });
  final String label;
  final bool selected, teacher;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Semantics(
    selected: selected,
    child: OutlinedButton(
      onPressed: onTap,
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(44, 44),
        backgroundColor: selected
            ? ThemePalette.of(context).fill(ThemePalette.of(context).text)
            : ThemePalette.of(context).fillTone(0xFFFFFFFF),
        foregroundColor: selected
            ? ThemePalette.of(context).tone(0xFFFFFFFF)
            : ThemePalette.of(context).text,
        side: BorderSide(
          color: selected
              ? ThemePalette.of(context).text
              : ThemePalette.of(context).outline,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 15),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(7)),
      ),
      child: Text(
        label,
        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
      ),
    ),
  );
}
