import 'package:flutter/material.dart';

import '../../../core/motion/app_motion.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/theme/theme_palette.dart';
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

String studentChartPointLabel(int number, MasteryPoint point) {
  const months = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];
  final date = point.recordedAt;
  final hour = date.hour.toString().padLeft(2, '0');
  final minute = date.minute.toString().padLeft(2, '0');
  return 'Percobaan ke-$number · Nilai ${point.score}% · ${date.day} ${months[date.month - 1]} ${date.year}, $hour.$minute';
}

List<int> studentChartLabelIndices(int count, double width) {
  if (count <= 0) return [];
  if (count == 1) return [0];
  final target = (width / 52).floor().clamp(2, count);
  return {
    for (var i = 0; i < target; i++) ((count - 1) * i / (target - 1)).round(),
  }.toList()..sort();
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

List<Offset> studentChartPositions(List<MasteryPoint> points) => [
  for (var index = 0; index < points.length; index++)
    Offset(
      points.length == 1 ? .5 : .04 + .92 * index / (points.length - 1),
      1 - points[index].score / 100,
    ),
];

List<MasteryPoint> studentChartPeriod(
  List<MasteryPoint> points,
  String period,
  DateTime now,
) {
  if (period == 'all') return points;
  final days = period == '7' ? 7 : 30;
  final start = DateTime(
    now.year,
    now.month,
    now.day,
  ).subtract(Duration(days: days - 1));
  return points
      .where(
        (point) =>
            !point.recordedAt.isBefore(start) && !point.recordedAt.isAfter(now),
      )
      .toList();
}

class StudentProgressChart extends StatefulWidget {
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
  State<StudentProgressChart> createState() => _StudentProgressChartState();
}

class _StudentProgressChartState extends State<StudentProgressChart> {
  String period = 'all';
  int? selected;

  @override
  void didUpdateWidget(covariant StudentProgressChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.points != widget.points ||
        oldWidget.aspectLabel != widget.aspectLabel) {
      selected = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = ThemePalette.of(context),
        color = palette.resolve(widget.color);
    final axisWidth =
        39.0 *
        MediaQuery.textScalerOf(context).scale(11).clamp(11.0, 22.0) /
        11.0;
    final ordered = studentChartPeriod(
      studentChartPoints(widget.points),
      period,
      DateTime.now(),
    );
    final visible = ordered.length > 24
        ? ordered.sublist(ordered.length - 24)
        : ordered;
    final periodControls = Wrap(
      spacing: 7,
      runSpacing: 7,
      children: [
        for (final entry in const [
          ('7', '7 Hari'),
          ('30', '30 Hari'),
          ('all', 'Semua Periode'),
        ])
          ChoiceChip(
            label: Text(entry.$2),
            selected: period == entry.$1,
            onSelected: (_) => setState(() {
              period = entry.$1;
              selected = null;
            }),
            selectedColor: color.withValues(alpha: .16),
            labelStyle: TextStyle(
              color: period == entry.$1 ? color : palette.text,
              fontSize: 12,
              fontWeight: period == entry.$1
                  ? FontWeight.w700
                  : FontWeight.w500,
            ),
            side: BorderSide(
              color: period == entry.$1 ? color : palette.outline,
            ),
          ),
      ],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        periodControls,
        const SizedBox(height: 15),
        if (ordered.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 20),
            child: Column(
              children: [
                Icon(Icons.auto_graph_rounded, size: 44, color: color),
                const SizedBox(height: 12),
                Text(
                  'Belum ada hasil ${widget.aspectLabel}',
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  'Hasil yang sudah dinilai akan muncul di sini. Penilaian yang masih menunggu tidak dihitung sebagai 0%.',
                  style: TextStyle(color: palette.mutedText, height: 1.5),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 10),
                TextButton.icon(
                  onPressed: () =>
                      Navigator.pushNamed(context, '/siswa/latihan'),
                  icon: const Icon(Icons.arrow_forward_rounded),
                  label: const Text('Mulai latihan'),
                ),
              ],
            ),
          )
        else if (ordered.length == 1)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: color.withValues(alpha: .1),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(18),
                topRight: Radius.circular(30),
                bottomLeft: Radius.circular(18),
                bottomRight: Radius.circular(18),
              ),
            ),
            child: Row(
              children: [
                SizedBox(
                  width: 105,
                  height: 105,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      SizedBox.expand(
                        child: CircularProgressIndicator(
                          value: ordered.single.score / 100,
                          strokeWidth: 9,
                          backgroundColor: palette.outline,
                          color: color,
                          strokeCap: StrokeCap.round,
                        ),
                      ),
                      Text(
                        '${ordered.single.score}%',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          color: color,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 17),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Hasil pertama',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        studentChartDate(ordered.single.recordedAt, year: true),
                        style: TextStyle(
                          color: palette.mutedText,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 7),
                      Text(
                        'Baru satu hasil tercatat. Ayo lanjut berlatih.',
                        style: TextStyle(
                          color: palette.mutedText,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          )
        else ...[
          Text(
            'Nilai ${widget.aspectLabel} · skala 0–100%',
            style: TextStyle(fontSize: 12, color: palette.mutedText),
          ),
          const SizedBox(height: 12),
          Semantics(
            label:
                '${widget.aspectLabel}, ${ordered.length} hasil belajar. Sumbu mendatar urutan percobaan, sumbu tegak 0 sampai 100 persen. Hasil terakhir ${ordered.last.score} persen.',
            child: SizedBox(
              height: 194,
              child: Row(
                children: [
                  SizedBox(
                    width: axisWidth,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (final label in ['100%', '50%', '0%'])
                          Text(
                            label,
                            style: TextStyle(
                              fontSize: 11,
                              color: palette.mutedText,
                            ),
                          ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final positions = studentChartPositions(visible);
                        void inspect(Offset local) {
                          final ratio = (local.dx / constraints.maxWidth).clamp(
                            0.0,
                            1.0,
                          );
                          var closest = 0;
                          for (var i = 1; i < positions.length; i++) {
                            if ((positions[i].dx - ratio).abs() <
                                (positions[closest].dx - ratio).abs()) {
                              closest = i;
                            }
                          }
                          if (selected != closest) {
                            setState(() => selected = closest);
                          }
                        }

                        return MouseRegion(
                          onHover: (event) => inspect(event.localPosition),
                          child: GestureDetector(
                            onTapDown: (event) => inspect(event.localPosition),
                            behavior: HitTestBehavior.opaque,
                            child: SizedBox.expand(
                              child: CustomPaint(
                                key: const ValueKey(
                                  'student-mastery-history-chart',
                                ),
                                painter: _StudentProgressPainter(
                                  visible,
                                  color,
                                  palette,
                                  selected,
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.only(left: axisWidth, top: 7),
            child: LayoutBuilder(
              builder: (context, constraints) {
                const labelWidth = 48.0;
                final positions = studentChartPositions(visible);
                return SizedBox(
                  height: 20,
                  child: Stack(
                    children: [
                      for (final index in studentChartLabelIndices(
                        visible.length,
                        constraints.maxWidth,
                      ))
                        Positioned(
                          left:
                              (constraints.maxWidth * positions[index].dx -
                                      labelWidth / 2)
                                  .clamp(
                                    0.0,
                                    constraints.maxWidth - labelWidth,
                                  ),
                          width: labelWidth,
                          child: Text(
                            'Ke-${ordered.length - visible.length + index + 1}',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 11, color: palette.text),
                          ),
                        ),
                    ],
                  ),
                );
              },
            ),
          ),
          Padding(
            padding: EdgeInsets.only(left: axisWidth, top: 9),
            child: Wrap(
              spacing: 14,
              runSpacing: 4,
              children: [
                Text(
                  'Urutan latihan',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: palette.text,
                  ),
                ),
                Text(
                  'Total: ${ordered.length} percobaan latihan',
                  style: TextStyle(fontSize: 11, color: palette.mutedText),
                ),
                if (ordered.length > visible.length)
                  Text(
                    'Ditampilkan ke-${ordered.length - visible.length + 1}?${ordered.length}',
                    style: TextStyle(fontSize: 11, color: palette.mutedText),
                  ),
              ],
            ),
          ),
          AnimatedSwitcher(
            duration: AppMotion.duration(context, AppMotion.quick),
            child: selected != null && selected! < visible.length
                ? Padding(
                    key: ValueKey(selected),
                    padding: const EdgeInsets.only(top: 12),
                    child: Text(
                      studentChartPointLabel(
                        ordered.length - visible.length + selected! + 1,
                        visible[selected!],
                      ),
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: palette.text,
                      ),
                    ),
                  )
                : const SizedBox.shrink(),
          ),
        ],
        const SizedBox(height: 12),
        ExpansionTile(
          tilePadding: EdgeInsets.zero,
          title: Text(
            'Lihat ${ordered.length} hasil belajar',
            style: TextStyle(
              fontSize: 13,
              color: color,
              fontWeight: FontWeight.w600,
            ),
          ),
          children: [
            for (final entry in ordered.indexed)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Row(
                  children: [
                    Text(
                      '${entry.$1 + 1}',
                      style: TextStyle(fontSize: 12, color: palette.mutedText),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        studentChartDate(
                          entry.$2.recordedAt,
                          year: true,
                          time: true,
                        ),
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                    Text(
                      '${entry.$2.score}%',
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
  const _StudentProgressPainter(
    this.points,
    this.color,
    this.palette,
    this.selected,
  );
  final List<MasteryPoint> points;
  final Color color;
  final ThemePalette palette;
  final int? selected;

  @override
  void paint(Canvas canvas, Size size) {
    final grid = Paint()
      ..color = palette.outline.withValues(alpha: .75)
      ..strokeWidth = 1;
    for (final fraction in [0.0, .5, 1.0]) {
      final y = 7 + (size.height - 14) * fraction;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }
    final positions = studentChartPositions(points)
        .map(
          (fraction) => Offset(
            size.width * fraction.dx,
            7 + (size.height - 14) * fraction.dy,
          ),
        )
        .toList();
    final area = Path()
      ..moveTo(positions.first.dx, size.height - 7)
      ..lineTo(positions.first.dx, positions.first.dy);
    for (final point in positions.skip(1)) {
      area.lineTo(point.dx, point.dy);
    }
    area
      ..lineTo(positions.last.dx, size.height - 7)
      ..close();
    canvas.drawPath(area, Paint()..color = color.withValues(alpha: .1));
    final line = Path()..moveTo(positions.first.dx, positions.first.dy);
    for (final point in positions.skip(1)) {
      line.lineTo(point.dx, point.dy);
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
    for (var i = 0; i < positions.length; i++) {
      canvas.drawCircle(
        positions[i],
        i == selected ? 7 : 5,
        Paint()..color = palette.surface,
      );
      canvas.drawCircle(
        positions[i],
        i == selected ? 5 : 3.5,
        Paint()..color = color,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _StudentProgressPainter old) =>
      old.points != points ||
      old.color != color ||
      old.palette != palette ||
      old.selected != selected;
}
