import '../../../core/theme/theme_palette.dart';

import 'package:flutter/material.dart';

import '../../../core/theme/app_tokens.dart';
import '../mastery_history_chart.dart';

const studentAspectColors = {
  'huruf': AppTokens.primary,
  'suku_kata': Color(0xFF94641B),
  'kata': AppTokens.coralDark,
  'kalimat': AppTokens.secondary,
};

String studentChartDate(DateTime date, {bool year = false, bool time = false}) {
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];
  final stamp =
      '${date.day} ${months[date.month - 1]}${year ? ' ${date.year}' : ''}';
  return time
      ? '$stamp · ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}'
      : stamp;
}

List<MasteryPoint> studentChartPoints(List<MasteryPoint> points) {
  final indexed =
      points.indexed
          .where((entry) => entry.$2.score >= 0 && entry.$2.score <= 100)
          .toList()
        ..sort((a, b) {
          final time = a.$2.recordedAt.compareTo(b.$2.recordedAt);
          return time == 0 ? a.$1.compareTo(b.$1) : time;
        });
  return indexed.map((entry) => entry.$2).toList(growable: false);
}

class StudentProgressChart extends StatelessWidget {
  const StudentProgressChart({
    required this.points,
    required this.aspectLabel,
    required this.color,
    super.key,
  });

  final List<MasteryPoint> points;
  final String aspectLabel;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final color = ThemePalette.of(context).resolve(this.color);
    final ordered = studentChartPoints(points);
    if (ordered.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 30),
        child: Column(
          children: [
            Icon(Icons.auto_stories_outlined, size: 38, color: color),
            const SizedBox(height: 16),
            Text(
              'Belum ada hasil $aspectLabel',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Text(
              'Hasil belajar yang sudah dinilai akan muncul di sini.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: ThemePalette.of(context).mutedText,
                height: 1.5,
              ),
            ),
          ],
        ),
      );
    }
    final first = ordered.first.recordedAt, last = ordered.last.recordedAt;
    final sameTime = first.isAtSameMomentAs(last);
    final sameDay =
        first.year == last.year &&
        first.month == last.month &&
        first.day == last.day;
    final axisWidth = 42 * MediaQuery.textScalerOf(context).scale(11) / 11;
    String axisDate(DateTime date) => sameDay && !sameTime
        ? '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}${last.difference(first).inMinutes == 0 ? ':${date.second.toString().padLeft(2, '0')}' : ''}'
        : studentChartDate(date, year: first.year != last.year);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          label:
              '$aspectLabel, ${ordered.length} hasil belajar. Skala 0 sampai 100 persen. Hasil terakhir ${ordered.last.score} persen. Rincian tersedia di bawah grafik.',
          image: true,
          child: ExcludeSemantics(
            child: SizedBox(
              height: 200,
              child: Row(
                children: [
                  SizedBox(
                    width: axisWidth,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '100%',
                          style: TextStyle(
                            fontSize: 11,
                            color: ThemePalette.of(context).mutedText,
                          ),
                        ),
                        Text(
                          '50%',
                          style: TextStyle(
                            fontSize: 11,
                            color: ThemePalette.of(context).mutedText,
                          ),
                        ),
                        Text(
                          '0%',
                          style: TextStyle(
                            fontSize: 11,
                            color: ThemePalette.of(context).mutedText,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: SizedBox.expand(
                        child: CustomPaint(
                          key: const ValueKey('student-mastery-history-chart'),
                          painter: _StudentProgressPainter(
                            ordered,
                            color,
                            ThemePalette.of(context),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        Padding(
          padding: EdgeInsets.only(left: axisWidth, top: 7),
          child: sameTime
              ? Text(
                  studentChartDate(first, year: true),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 11,
                    color: ThemePalette.of(context).mutedText,
                  ),
                )
              : Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        axisDate(first),
                        style: TextStyle(
                          fontSize: 11,
                          color: ThemePalette.of(context).mutedText,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        axisDate(last),
                        textAlign: TextAlign.right,
                        style: TextStyle(
                          fontSize: 11,
                          color: ThemePalette.of(context).mutedText,
                        ),
                      ),
                    ),
                  ],
                ),
        ),
        const SizedBox(height: 16),
        Text(
          ordered.length == 1
              ? 'Baru satu hasil tercatat. Garis muncul setelah ada hasil pada waktu berikutnya.'
              : sameTime
              ? 'Hasil ini dicatat pada waktu yang sama; belum menunjukkan perubahan dari waktu ke waktu.'
              : 'Titik menunjukkan hasil yang tercatat. Jarak mendatar mengikuti waktu belajar.',
          style: TextStyle(
            fontSize: 12,
            height: 1.6,
            color: ThemePalette.of(context).mutedText,
          ),
        ),
        const SizedBox(height: 10),
        ExpansionTile(
          tilePadding: EdgeInsets.zero,
          childrenPadding: const EdgeInsets.only(bottom: 8),
          title: Text(
            'Lihat ${ordered.length} hasil belajar',
            style: TextStyle(
              fontSize: 13,
              color: color,
              fontWeight: FontWeight.w600,
            ),
          ),
          children: [
            for (final point in ordered)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        studentChartDate(
                          point.recordedAt,
                          year: true,
                          time: true,
                        ),
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      '${point.score}%',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _StudentProgressPainter extends CustomPainter {
  const _StudentProgressPainter(this.points, this.color, this.palette);
  final List<MasteryPoint> points;
  final Color color;

  final ThemePalette palette;
  @override
  void paint(Canvas canvas, Size size) {
    final grid = Paint()
      ..color = palette.outline
      ..strokeWidth = 1;
    for (final fraction in [0.0, .5, 1.0]) {
      canvas.drawLine(
        Offset(0, size.height * fraction),
        Offset(size.width, size.height * fraction),
        grid,
      );
    }
    final duration = points.last.recordedAt
        .difference(points.first.recordedAt)
        .inMicroseconds;
    final positions = points
        .map(
          (point) => Offset(
            size.width *
                (duration == 0
                    ? .5
                    : .04 +
                          .92 *
                              point.recordedAt
                                  .difference(points.first.recordedAt)
                                  .inMicroseconds /
                              duration),
            size.height * (100 - point.score) / 100,
          ),
        )
        .toList();
    if (duration > 0) {
      final line = Path()..moveTo(positions.first.dx, positions.first.dy);
      for (final position in positions.skip(1)) {
        line.lineTo(position.dx, position.dy);
      }
      canvas.drawPath(
        line,
        Paint()
          ..color = color
          ..strokeWidth = 2.5
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..style = PaintingStyle.stroke,
      );
    }
    for (final position in positions) {
      canvas.drawCircle(position, 5, Paint()..color = color);
      canvas.drawCircle(position, 2.5, Paint()..color = palette.surface);
    }
  }

  @override
  bool shouldRepaint(covariant _StudentProgressPainter oldDelegate) =>
      oldDelegate.palette.surface != palette.surface ||
      oldDelegate.palette.primary != palette.primary ||
      oldDelegate.color != color ||
      oldDelegate.points != points;
}
