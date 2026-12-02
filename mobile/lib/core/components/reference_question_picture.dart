import 'package:flutter/material.dart';

import '../../features/student/alphabet/alphabet_illustration.dart';

class ReferenceQuestionPicture extends StatelessWidget {
  const ReferenceQuestionPicture(this.picture, {super.key});
  final String picture;
  @override
  Widget build(BuildContext context) => Center(
    child: SizedBox(
      width: 90,
      height: 90,
      child: switch (picture) {
        '📚' || '📖' => const AlphabetIllustration(letterId: 'b', word: 'buku'),
        '🐟' => const AlphabetIllustration(letterId: 'i', word: 'ikan'),
        '⚽' || '👕' || '👩‍🍳' => Semantics(
          image: true,
          label: switch (picture) {
            '⚽' => 'Bola',
            '👕' => 'Baju',
            '👩‍🍳' => 'Memasak',
            _ => 'Gambar petunjuk',
          },
          child: CustomPaint(painter: _PicturePainter(picture)),
        ),
        _ => Text(
          picture,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 60),
        ),
      },
    ),
  );
}

class _PicturePainter extends CustomPainter {
  const _PicturePainter(this.picture);
  final String picture;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 90, size.height / 90);
    final paint = Paint()..color = const Color(0xFF197468);
    if (picture == '👕') {
      canvas.drawPath(
        Path()
          ..moveTo(27, 15)
          ..lineTo(11, 25)
          ..lineTo(4, 45)
          ..lineTo(22, 52)
          ..lineTo(26, 41)
          ..lineTo(26, 80)
          ..lineTo(67, 80)
          ..lineTo(67, 41)
          ..lineTo(72, 52)
          ..lineTo(87, 45)
          ..lineTo(79, 25)
          ..lineTo(63, 15)
          ..quadraticBezierTo(45, 35, 27, 15),
        paint,
      );
    } else if (picture == '👩‍🍳') {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(14, 36, 62, 36),
          const Radius.circular(8),
        ),
        paint,
      );
      canvas.drawLine(
        const Offset(4, 40),
        const Offset(85, 40),
        Paint()
          ..color = const Color(0xFF193E44)
          ..strokeWidth = 5,
      );
      for (final x in [30.0, 46.0, 62.0]) {
        canvas.drawPath(
          Path()
            ..moveTo(x, 30)
            ..quadraticBezierTo(x - 9, 20, x, 10),
          Paint()
            ..color = const Color(0xFF688085)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3,
        );
      }
    } else {
      canvas.drawCircle(
        const Offset(45, 45),
        34,
        Paint()..color = const Color(0xFFF4B934),
      );
      canvas.drawPath(
        Path()
          ..moveTo(45, 27)
          ..lineTo(62, 40)
          ..lineTo(55, 59)
          ..lineTo(35, 59)
          ..lineTo(28, 40)
          ..close(),
        paint,
      );
      canvas.drawCircle(
        const Offset(45, 45),
        34,
        Paint()
          ..color = const Color(0xFF193E44)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    }
  }

  @override
  bool shouldRepaint(_PicturePainter oldDelegate) =>
      oldDelegate.picture != picture;
}
