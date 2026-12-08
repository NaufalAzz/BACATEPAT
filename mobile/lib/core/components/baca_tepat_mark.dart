import 'package:flutter/material.dart';

class BacaTepatMark extends StatelessWidget {
  const BacaTepatMark({this.size = 38, this.teacher, super.key});
  final double size;
  final bool? teacher;
  @override
  Widget build(BuildContext context) {
    final isTeacher =
        teacher ??
        Theme.of(context).colorScheme.primary == const Color(0xFF315F8F);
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
