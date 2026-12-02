import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme/app_tokens.dart';

class AlphabetIllustration extends StatelessWidget {
  const AlphabetIllustration({
    required this.letterId,
    required this.word,
    super.key,
  });
  final String letterId;
  final String word;

  @override
  Widget build(BuildContext context) => Semantics(
    image: true,
    label: 'Ilustrasi $word',
    child: CustomPaint(
      painter: _WordPainter(letterId),
      size: const Size(160, 160),
    ),
  );
}

class _WordPainter extends CustomPainter {
  const _WordPainter(this.id);
  final String id;
  static const ink = AppTokens.text;
  static const green = Color(0xFF4D8D66);
  static const orange = Color(0xFFED9C4E);
  static const red = Color(0xFFD86858);
  static const yellow = Color(0xFFF2CE65);
  static const blue = Color(0xFF8DBCCA);
  static const cream = Color(0xFFFFE6BD);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 160, size.height / 160);
    void oval(double x, double y, double w, double h, Color color) =>
        canvas.drawOval(Rect.fromLTWH(x, y, w, h), Paint()..color = color);
    void dot(double x, double y, [double r = 3, Color color = ink]) =>
        canvas.drawCircle(Offset(x, y), r, Paint()..color = color);
    void line(List<Offset> points, Color color, [double width = 5]) {
      final path = Path()..addPolygon(points, false);
      canvas.drawPath(
        path,
        Paint()
          ..color = color
          ..strokeWidth = width
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..style = PaintingStyle.stroke,
      );
    }

    void shape(List<Offset> points, Color color) => canvas.drawPath(
      Path()..addPolygon(points, true),
      Paint()..color = color,
    );
    void box(
      double x,
      double y,
      double w,
      double h,
      Color color, [
      double radius = 10,
    ]) => canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(x, y, w, h),
        Radius.circular(radius),
      ),
      Paint()..color = color,
    );
    void leaf(double x, double y) {
      oval(x, y, 30, 14, green);
      line(
        [Offset(x + 4, y + 10), Offset(x + 20, y + 4)],
        const Color(0xFF23583A),
        2,
      );
    }

    void eyes(double x, double y, double gap) {
      dot(x, y);
      dot(x + gap, y);
    }

    void book() {
      shape(const [
        Offset(25, 64),
        Offset(75, 72),
        Offset(75, 127),
        Offset(25, 117),
      ], blue);
      shape(const [
        Offset(85, 72),
        Offset(135, 64),
        Offset(135, 117),
        Offset(85, 127),
      ], green);
      line(const [Offset(80, 75), Offset(80, 128)], ink, 4);
      for (var i = 0; i < 3; i++) {
        line(
          [Offset(35, 80 + i * 10), Offset(63, 85 + i * 10)],
          Colors.white,
          3,
        );
        line(
          [Offset(97, 85 + i * 10), Offset(125, 80 + i * 10)],
          Colors.white,
          3,
        );
      }
    }

    oval(27, 133, 106, 13, const Color(0x18245645));
    switch (id) {
      case 'a':
        oval(34, 53, 62, 78, red);
        oval(68, 53, 60, 78, red);
        line(const [Offset(79, 61), Offset(82, 34)], ink, 6);
        leaf(85, 29);
        oval(47, 68, 9, 27, const Color(0xFFFFB1A1));
      case 'b':
        book();
      case 'c':
        final tail = Path()
          ..moveTo(81, 106)
          ..quadraticBezierTo(135, 142, 130, 100);
        canvas.drawPath(
          tail,
          Paint()
            ..color = green
            ..strokeWidth = 12
            ..strokeCap = StrokeCap.round
            ..style = PaintingStyle.stroke,
        );
        oval(59, 62, 38, 64, green);
        oval(52, 35, 52, 45, green);
        for (final y in [73.0, 99.0]) {
          line([Offset(66, y), Offset(39, y - 8), Offset(31, y + 4)], green, 8);
          line(
            [Offset(93, y), Offset(118, y - 8), Offset(129, y + 4)],
            green,
            8,
          );
        }
        eyes(66, 48, 26);
      case 'd':
        box(35, 34, 92, 96, red, 18);
        for (final p in const [
          Offset(56, 55),
          Offset(106, 55),
          Offset(81, 82),
          Offset(56, 107),
          Offset(106, 107),
        ]) {
          dot(p.dx, p.dy, 7, Colors.white);
        }
      case 'e':
        final handle = Path()
          ..moveTo(44, 63)
          ..cubicTo(32, 8, 131, 8, 119, 63);
        canvas.drawPath(
          handle,
          Paint()
            ..color = ink
            ..strokeWidth = 5
            ..style = PaintingStyle.stroke,
        );
        shape(const [
          Offset(33, 60),
          Offset(129, 60),
          Offset(115, 128),
          Offset(48, 128),
        ], blue);
        oval(33, 52, 96, 18, const Color(0xFF548BA0));
        line(const [Offset(53, 78), Offset(59, 111)], Colors.white, 6);
      case 'f':
        box(27, 37, 108, 91, cream, 8);
        box(35, 45, 92, 65, blue, 4);
        dot(106, 60, 10, yellow);
        shape(const [
          Offset(35, 110),
          Offset(68, 70),
          Offset(94, 106),
          Offset(110, 87),
          Offset(127, 110),
        ], green);
        box(67, 117, 27, 4, ink, 2);
      case 'g':
        oval(31, 55, 99, 67, blue);
        oval(27, 73, 41, 47, const Color(0xFF69A0AD));
        box(37, 105, 18, 30, blue);
        box(103, 103, 18, 32, blue);
        final trunk = Path()
          ..moveTo(124, 84)
          ..cubicTo(150, 139, 113, 145, 113, 124);
        canvas.drawPath(
          trunk,
          Paint()
            ..color = blue
            ..strokeWidth = 17
            ..strokeCap = StrokeCap.round
            ..style = PaintingStyle.stroke,
        );
        dot(109, 77, 4);
        oval(101, 89, 13, 8, cream);
      case 'h':
        for (final p in const [
          Offset(51, 46),
          Offset(79, 34),
          Offset(104, 47),
        ]) {
          dot(p.dx, p.dy, 24, blue);
        }
        box(29, 48, 98, 24, blue);
        for (final p in const [
          Offset(40, 88),
          Offset(76, 105),
          Offset(111, 85),
          Offset(50, 124),
          Offset(111, 123),
        ]) {
          line([p, p + const Offset(-6, 12)], AppTokens.secondary, 5);
        }
      case 'i':
        shape(const [
          Offset(116, 79),
          Offset(145, 48),
          Offset(145, 112),
        ], orange);
        oval(24, 45, 106, 72, orange);
        dot(48, 75, 5);
        oval(69, 66, 24, 35, yellow);
        line(const [Offset(37, 91), Offset(46, 94)], ink, 2);
      case 'j':
        dot(81, 86, 46, orange);
        line(const [Offset(81, 42), Offset(83, 30)], ink, 4);
        leaf(85, 24);
        oval(47, 60, 10, 28, const Color(0xFFFFD696));
      case 'k':
        shape(const [Offset(37, 69), Offset(39, 26), Offset(69, 49)], orange);
        shape(const [Offset(92, 49), Offset(124, 26), Offset(126, 69)], orange);
        oval(34, 47, 95, 83, orange);
        eyes(61, 82, 40);
        shape(const [Offset(74, 94), Offset(88, 94), Offset(81, 103)], red);
        for (final y in [99.0, 109.0]) {
          line([Offset(58, y), Offset(24, y - 4)], ink, 2);
          line([Offset(104, y), Offset(139, y - 4)], ink, 2);
        }
      case 'l':
        oval(45, 27, 72, 80, yellow);
        box(63, 102, 36, 26, blue, 5);
        for (final y in [111.0, 119.0]) {
          line([Offset(68, y), Offset(94, y)], ink, 3);
        }
        for (var i = 0; i < 5; i++) {
          final a = math.pi + (i * math.pi / 4);
          final p = Offset(81 + 53 * math.cos(a), 65 + 48 * math.sin(a));
          line([p, p + Offset(10 * math.cos(a), 10 * math.sin(a))], orange, 4);
        }
      case 'm':
        final mango = Path()
          ..moveTo(80, 46)
          ..cubicTo(136, 24, 143, 108, 86, 130)
          ..cubicTo(24, 139, 24, 67, 80, 46);
        canvas.drawPath(mango, Paint()..color = yellow);
        leaf(75, 30);
        oval(49, 74, 10, 27, cream);
      case 'n':
        for (final p in const [
          Offset(81, 57),
          Offset(61, 60),
          Offset(101, 60),
        ]) {
          shape([
            p,
            p + const Offset(-15, -35),
            p + const Offset(6, -19),
            p + const Offset(15, -35),
          ], green);
        }
        oval(42, 53, 79, 82, yellow);
        for (final y in [72.0, 91.0, 110.0]) {
          for (final x in [60.0, 80.0, 100.0]) {
            line(
              [Offset(x - 4, y - 3), Offset(x, y + 2), Offset(x + 4, y - 3)],
              orange,
              2,
            );
          }
        }
      case 'o':
        canvas.save();
        canvas.translate(80, 80);
        canvas.rotate(-.6);
        box(-24, -57, 48, 114, Colors.white, 24);
        box(-24, -57, 48, 57, red, 24);
        box(-24, -28, 48, 28, red, 0);
        line(const [Offset(-23, 0), Offset(23, 0)], ink, 2);
        canvas.restore();
      case 'p':
        final banana = Path()
          ..moveTo(35, 51)
          ..cubicTo(57, 115, 103, 113, 129, 46)
          ..cubicTo(137, 145, 47, 163, 35, 51);
        canvas.drawPath(banana, Paint()..color = yellow);
        line(const [Offset(35, 51), Offset(33, 38)], ink, 7);
        line(const [Offset(129, 46), Offset(132, 35)], ink, 6);
      case 'q':
        dot(80, 45, 24, cream);
        box(56, 19, 48, 14, Colors.white, 7);
        box(46, 68, 68, 63, green, 22);
        book();
        eyes(72, 46, 16);
      case 'r':
        box(33, 56, 95, 78, cream, 13);
        oval(27, 28, 108, 67, orange);
        oval(38, 38, 86, 45, cream);
        box(44, 70, 72, 51, cream, 0);
        for (final p in const [
          Offset(58, 62),
          Offset(92, 69),
          Offset(77, 101),
        ]) {
          dot(p.dx, p.dy, 3, orange);
        }
      case 's':
        oval(24, 36, 42, 31, cream);
        oval(98, 36, 42, 31, cream);
        box(49, 24, 10, 31, orange);
        box(103, 24, 10, 31, orange);
        oval(41, 38, 80, 91, Colors.white);
        oval(47, 49, 29, 33, ink);
        eyes(63, 79, 37);
        oval(49, 93, 67, 36, const Color(0xFFECA99B));
        eyes(69, 109, 28);
      case 't':
        final hat = Path()
          ..moveTo(43, 102)
          ..lineTo(53, 38)
          ..quadraticBezierTo(80, 18, 107, 38)
          ..lineTo(120, 102)
          ..close();
        canvas.drawPath(hat, Paint()..color = blue);
        box(43, 86, 77, 14, AppTokens.secondary, 1);
        oval(20, 97, 124, 27, blue);
      case 'u':
        final snake = Path()
          ..moveTo(33, 118)
          ..cubicTo(150, 155, 128, 72, 77, 93)
          ..cubicTo(12, 118, 29, 49, 83, 50);
        canvas.drawPath(
          snake,
          Paint()
            ..color = green
            ..strokeWidth = 25
            ..strokeCap = StrokeCap.round
            ..style = PaintingStyle.stroke,
        );
        oval(64, 32, 51, 36, green);
        eyes(88, 43, 13);
        line(const [Offset(111, 55), Offset(131, 55), Offset(137, 48)], red, 3);
      case 'v':
        line(const [Offset(80, 62), Offset(80, 28)], green, 5);
        for (final p in const [
          Offset(63, 29),
          Offset(82, 18),
          Offset(99, 29),
        ]) {
          dot(p.dx, p.dy, 13, red);
        }
        dot(81, 31, 11, yellow);
        final vase = Path()
          ..moveTo(57, 60)
          ..lineTo(102, 60)
          ..cubicTo(84, 92, 139, 133, 81, 136)
          ..cubicTo(23, 133, 76, 92, 57, 60);
        canvas.drawPath(vase, Paint()..color = blue);
        line(const [Offset(56, 110), Offset(105, 110)], cream, 7);
      case 'w':
        for (final p in const [
          Offset(83, 54),
          Offset(94, 59),
          Offset(108, 66),
        ]) {
          line([p, p + const Offset(17, -34)], green, 8);
        }
        shape(const [Offset(50, 132), Offset(57, 56), Offset(105, 79)], orange);
        line(const [Offset(63, 83), Offset(76, 91)], red, 3);
        line(const [Offset(58, 105), Offset(68, 111)], red, 3);
      case 'x':
        for (var i = 0; i < 6; i++) {
          final color = [
            red,
            orange,
            yellow,
            green,
            blue,
            AppTokens.secondary,
          ][i];
          box(22 + i * 19, 43 + i * 5, 16, 85 - i * 8, color, 5);
          dot(30 + i * 19, 57 + i * 5, 2, Colors.white);
        }
        line(const [Offset(33, 143), Offset(115, 33)], ink, 4);
        dot(116, 31, 9, cream);
      case 'y':
        final string = Path()
          ..moveTo(85, 79)
          ..cubicTo(16, 31, 139, 13, 99, 58);
        canvas.drawPath(
          string,
          Paint()
            ..color = ink
            ..strokeWidth = 3
            ..style = PaintingStyle.stroke,
        );
        oval(49, 70, 77, 64, red);
        oval(39, 67, 72, 66, orange);
        dot(76, 100, 16, yellow);
        dot(76, 100, 5, ink);
      case 'z':
        shape(const [
          Offset(49, 54),
          Offset(43, 20),
          Offset(66, 47),
          Offset(101, 47),
          Offset(119, 20),
          Offset(114, 62),
        ], cream);
        oval(43, 48, 78, 81, Colors.white);
        eyes(62, 80, 39);
        for (final y in [57.0, 72.0, 88.0]) {
          line([Offset(46, y), Offset(65, y + 6)], ink, 5);
          line([Offset(114, y), Offset(96, y + 6)], ink, 5);
        }
        oval(45, 103, 76, 30, ink);
        dot(65, 114, 3, Colors.white);
        dot(101, 114, 3, Colors.white);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _WordPainter oldDelegate) =>
      oldDelegate.id != id;
}
