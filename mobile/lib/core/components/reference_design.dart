import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';

abstract final class ReferenceDesign {
  // Teacher surfaces follow the cream/teal reference set, same family as the
  // student app so the two roles read as one product.
  static const teacher = Color(0xFF1C6C62);
  static const teacherDeep = Color(0xFF14544C);
  static const teacherCanvas = Color(0xFFF5F2E9);
  static const teacherBar = Color(0xFFF9F7EF);
  static const teacherTile = Color(0xFFD9E7E0);
  static const teacherHairline = Color(0xFFE2DCCC);
  static const teacherBody = Color(0xFF3E5A55);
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
  void setTeacherLargerText(bool value) {
    teacherLargerText = value;
    notifyListeners();
  }

  void setReducedMotion(bool value) {
    reducedMotion = value;
    notifyListeners();
  }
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
        child: Image.asset(
          'assets/images/reference/brand-${teacher ? 'teacher' : 'student'}.png',
          width: size * 174 / 44,
          height: size * 49 / 44,
          fit: BoxFit.contain,
          alignment: Alignment.centerLeft,
          filterQuality: FilterQuality.high,
          semanticLabel: 'BACATEPAT',
        ),
      ),
      if (section != null && section!.isNotEmpty) ...[
        Container(
          height: 28,
          width: 1,
          margin: const EdgeInsets.symmetric(horizontal: 12),
          color: AppTokens.outline,
        ),
        Flexible(
          flex: section!.length >= 10 ? 2 : 1,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              section!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w400),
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
      color: color ?? (teacher ? ReferenceDesign.teacher : AppTokens.primary),
    ),
  );
}

class ReferencePanel extends StatelessWidget {
  const ReferencePanel({
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.color = AppTokens.surface,
    super.key,
  });
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color color;
  @override
  Widget build(BuildContext context) => Material(
    color: color,
    shape: const RoundedRectangleBorder(
      side: BorderSide(color: AppTokens.outline),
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
        color: AppTokens.text,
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
    final color = teacher ? ReferenceDesign.teacher : AppTokens.primary;
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        boxShadow: secondary
            ? null
            : [
                BoxShadow(
                  color: teacher
                      ? ReferenceDesign.teacherDeep
                      : AppTokens.primaryDark,
                  offset: const Offset(0, 4),
                ),
              ],
      ),
      child: FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          minimumSize: Size(48, minimumHeight),
          backgroundColor:
              backgroundColor ?? (secondary ? AppTokens.background : color),
          foregroundColor: secondary ? color : Colors.white,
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
        backgroundColor: selected ? AppTokens.text : Colors.white,
        foregroundColor: selected ? Colors.white : AppTokens.text,
        side: BorderSide(color: selected ? AppTokens.text : AppTokens.outline),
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
