import '../core/components/theme_toggle.dart';
import '../core/theme/theme_palette.dart';

import 'dart:async';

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
  Timer? _finish;
  @override
  void initState() {
    super.initState();
    if (!widget.introductionActive) _startTimer();
  }

  void _startTimer() {
    _finish?.cancel();
    _finish = Timer(const Duration(seconds: 5), () => _open(false));
  }

  @override
  void didUpdateWidget(RoleSelectionPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.introductionActive && !widget.introductionActive) {
      _startTimer();
    }
  }

  void _open(bool teacher) {
    if (!mounted) return;
    _finish?.cancel();
    Navigator.pushReplacementNamed(
      context,
      teacher ? '/guru/login' : '/siswa/login',
    );
  }

  @override
  void dispose() {
    _finish?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: ThemePalette.of(context)
        .fill(ThemePalette.of(context).background),
    body: Stack(
      fit: StackFit.expand,
      children: [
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
                    padding: const EdgeInsets.fromLTRB(24, 58, 24, 22),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SizedBox(
                          height: (constraints.maxHeight * .33).clamp(
                            220.0,
                            290.0,
                          ),
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: ThemePalette.of(context)
                                  .illustrationBackdrop,
                            ),
                            child: Image.asset(
                              'assets/images/reference/welcome-books.png',
                              fit: BoxFit.contain,
                              semanticLabel: 'Buku ba dan ca',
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
