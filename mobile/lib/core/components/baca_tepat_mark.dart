import 'package:flutter/material.dart';

import '../theme/theme_palette.dart';

class BacaTepatMark extends StatelessWidget {
  const BacaTepatMark({this.size = 38, this.teacher, super.key});
  final double size;
  final bool? teacher;
  @override
  Widget build(BuildContext context) {
    final isTeacher = teacher ?? ThemePalette.of(context).teacher;
    return Image.asset(
      'assets/images/reference/mark-${isTeacher ? 'teacher' : 'student'}.png',
      width: size,
      height: size * 49 / 44,
      scale: 2,
      filterQuality: FilterQuality.high,
      semanticLabel: 'Logo BACATEPAT',
    );
  }
}
