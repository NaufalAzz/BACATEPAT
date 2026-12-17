import '../core/components/theme_toggle.dart';
import '../core/theme/theme_palette.dart';

import 'package:flutter/material.dart';

import '../core/components/reference_design.dart';

class RoleSelectionPage extends StatefulWidget {
  const RoleSelectionPage({
    super.key,
    this.brandAnchor,
    this.introductionActive = false,
  });
  final GlobalKey? brandAnchor;
  final bool introductionActive;
  @override
  State<RoleSelectionPage> createState() => _RoleSelectionPageState();
}

class _RoleSelectionPageState extends State<RoleSelectionPage> {
  void _open(bool teacher) {
    if (!mounted) return;
    Navigator.pushReplacementNamed(
      context,
      teacher ? '/guru/login' : '/siswa/login',
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.transparent,
    body: Stack(
      fit: StackFit.expand,
      children: [
        if (!ThemePalette.of(context).dark)
          Positioned(
            top: -90,
            right: -80,
            child: ExcludeSemantics(
              child: Container(
                width: 180,
                height: 180,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: ThemePalette.of(context).fillTone(0xFFFFF2BF),
                ),
              ),
            ),
          ),
        SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) => SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: IntrinsicHeight(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(24, 34, 24, 22),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SizedBox(
                          height: (constraints.maxHeight * .25).clamp(
                            148.0,
                            224.0,
                          ),
                          child: Semantics(
                            image: true,
                            label: 'Ilustrasi suku kata ba dan ca',
                            child: CustomPaint(
                              painter: _WelcomeSyllables(
                                ThemePalette.of(context),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        Center(
                          child: Opacity(
                            opacity: widget.introductionActive ? 0 : 1,
                            child: ReferenceBrand(
                              key: widget.brandAnchor,
                              size: 44,
                            ),
                          ),
                        ),
                        const SizedBox(height: 28),
                        Text(
                          'Belajar membaca, setahap demi setahap',
                          style: TextStyle(
                            fontSize: 12,
                            letterSpacing: 1.6,
                            fontWeight: FontWeight.w700,
                            color: ThemePalette.of(context).primary,
                          ),
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'Bunyi menjadi kata.\nKata menjadi cerita.',
                          style: TextStyle(
                            fontSize: 36,
                            height: 1.15,
                            letterSpacing: -1.5,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'BACATEPAT menemani setiap kemajuan membaca dengan cara yang hangat dan terarah.',
                          style: TextStyle(
                            fontSize: 16,
                            height: 1.5,
                            color: ThemePalette.of(context).mutedText,
                          ),
                        ),
                        const Spacer(),
                        const SizedBox(height: 32),
                        ReferenceAction(
                          key: const ValueKey('welcome-skip'),
                          label: 'Saya Siswa',
                          onPressed: () => _open(false),
                        ),
                        const SizedBox(height: 10),
                        ReferenceAction(
                          label: 'Saya Guru',
                          secondary: true,
                          onPressed: () => _open(true),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          'Akses demo interaktif · Data hanya contoh',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: ThemePalette.of(context).mutedText,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        const Positioned(
          top: 16,
          right: 18,
          child: SafeArea(child: ThemeToggle()),
        ),
      ],
    ),
  );
}

class _WelcomeSyllables extends CustomPainter {
  const _WelcomeSyllables(this.palette);
  final ThemePalette palette;

  @override
  void paint(Canvas canvas, Size size) {
    final side = size.height.clamp(148.0, 224.0);
    canvas.save();
    canvas.translate((size.width - side) / 2, (size.height - side) / 2);
    canvas.scale(side / 220);
    final line = palette.dark
        ? palette.controlOutline
        : const Color(0xFFCEE0D9);
    for (final radius in [87.0, 109.0]) {
      canvas.drawCircle(
        const Offset(110, 110),
        radius,
        Paint()
          ..color = line.withValues(alpha: palette.dark ? .48 : .8)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2,
      );
    }
    canvas.drawCircle(
      const Offset(37, 112),
      5,
      Paint()..color = palette.featuredGold,
    );
    canvas.drawCircle(
      const Offset(181, 65),
      5,
      Paint()..color = palette.featuredGold,
    );
    final cards = [
      (
        const Rect.fromLTWH(35, 77, 80, 82),
        palette.dark ? const Color(0xFF356F67) : const Color(0xFF197668),
        'ba',
      ),
      (
        const Rect.fromLTWH(108, 68, 80, 82),
        palette.dark ? const Color(0xFF214A50) : const Color(0xFF183C41),
        'ca',
      ),
    ];
    for (final (rect, color, label) in cards) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(14)),
        Paint()..color = color,
      );
      final text = TextPainter(
        text: TextSpan(
          text: label,
          style: TextStyle(
            color: palette.dark ? palette.text : const Color(0xFFF8F7EF),
            fontSize: 37,
            fontWeight: FontWeight.w700,
            fontFamily: 'Arimo',
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      text.paint(
        canvas,
        Offset(
          rect.center.dx - text.width / 2,
          rect.center.dy - text.height / 2,
        ),
      );
      text.dispose();
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_WelcomeSyllables old) => old.palette != palette;
}
