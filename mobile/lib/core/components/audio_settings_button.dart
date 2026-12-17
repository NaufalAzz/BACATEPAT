import '../../core/theme/theme_palette.dart';

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../audio/audio_preferences.dart';

const audioSettingsRoute = 'bacatepat.audio-settings';
const _curve = BorderRadius.only(
  topLeft: Radius.circular(30),
  topRight: Radius.circular(14),
  bottomRight: Radius.circular(30),
  bottomLeft: Radius.circular(14),
);

class AudioSettingsButton extends StatelessWidget {
  const AudioSettingsButton({super.key, this.preferences});
  final AudioPreferences? preferences;
  void _open(BuildContext context) {
    final prefs = preferences ?? AudioPreferences.instance;
    unawaited(prefs.load());
    final media = MediaQuery.of(context);
    final reduced = media.disableAnimations;
    final box = context.findRenderObject()! as RenderBox;
    final anchor = box.localToGlobal(Offset.zero) & box.size;
    if (media.size.width < 640) {
      showModalBottomSheet<void>(
        context: context,
        routeSettings: const RouteSettings(name: audioSettingsRoute),
        isScrollControlled: true,
        useSafeArea: true,
        backgroundColor: Colors.transparent,
        barrierColor: ThemePalette.of(context).primaryDark
            .withValues(alpha: .10),
        sheetAnimationStyle: reduced
            ? AnimationStyle.noAnimation
            : const AnimationStyle(
                duration: Duration(milliseconds: 180),
                reverseDuration: Duration(milliseconds: 120),
              ),
        builder: (context) =>
            _AudioSettingsPanel(preferences: prefs, sheet: true),
      );
    } else {
      showGeneralDialog<void>(
        context: context,
        routeSettings: const RouteSettings(name: audioSettingsRoute),
        barrierDismissible: true,
        barrierLabel: 'Tutup pengaturan suara',
        barrierColor: ThemePalette.of(context).primaryDark
            .withValues(alpha: .10),
        transitionDuration: reduced
            ? Duration.zero
            : const Duration(milliseconds: 160),
        transitionBuilder: (context, animation, secondary, child) =>
            FadeTransition(
              opacity: animation,
              child: SlideTransition(
                position: Tween(
                  begin: const Offset(0, .02),
                  end: Offset.zero,
                ).animate(animation),
                child: child,
              ),
            ),
        pageBuilder: (context, animation, secondary) => LayoutBuilder(
          builder: (context, constraints) {
            final width = math.min(386.0, constraints.maxWidth - 32);
            final left = (anchor.right - width).clamp(
              16.0,
              constraints.maxWidth - width - 16,
            );
            final top = math.max(
              16.0,
              math.min(anchor.bottom + 10, constraints.maxHeight - 500),
            );
            return Stack(
              children: [
                Positioned(
                  left: left,
                  top: top,
                  width: width,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxHeight: constraints.maxHeight - top - 16,
                    ),
                    child: _AudioSettingsPanel(preferences: prefs),
                  ),
                ),
              ],
            );
          },
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) => Tooltip(
    message: 'Pengaturan suara',
    child: TextButton(
      onPressed: () => _open(context),
      style: TextButton.styleFrom(
        foregroundColor: ThemePalette.of(context).primaryDark,
        backgroundColor: ThemePalette.of(context).fillTone(0xFFF3F5EB),
        minimumSize: const Size(44, 44),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        padding: const EdgeInsets.symmetric(horizontal: 11),
        side: BorderSide(
          color: ThemePalette.of(context).strokeTone(0xFFC5D9CF),
        ),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(18),
            topRight: Radius.circular(18),
            bottomLeft: Radius.circular(18),
            bottomRight: Radius.circular(8),
          ),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.volume_up_outlined, size: 21),
          const SizedBox(width: 6),
          const Text('Audio'),
        ],
      ),
    ),
  );
}

class _AudioSettingsPanel extends StatelessWidget {
  const _AudioSettingsPanel({required this.preferences, this.sheet = false});
  final AudioPreferences preferences;
  final bool sheet;
  static const labels = [
    'Pelan sekali',
    'Lebih pelan',
    'Biasa',
    'Lebih cepat',
    'Cepat',
  ];
  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: preferences,
    builder: (context, _) {
      final percent = (preferences.effectiveVolume * 100).round();
      final reduced = MediaQuery.disableAnimationsOf(context);
      return Material(
        color: ThemePalette.of(context).fill(ThemePalette.of(context).surface),
        shape: RoundedRectangleBorder(
          side: BorderSide(
            color: ThemePalette.of(context).strokeTone(0xFFC5D9CF),
          ),
          borderRadius: sheet
              ? const BorderRadius.only(
                  topLeft: Radius.circular(32),
                  topRight: Radius.circular(18),
                )
              : _curve,
        ),
        clipBehavior: Clip.antiAlias,
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(22, sheet ? 12 : 24, 22, 22),
            child: DefaultTextStyle(
              style: Theme.of(context).textTheme.bodyMedium!
                  .copyWith(color: ThemePalette.of(context).text),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (sheet) ...[
                    Center(
                      child: Container(
                        width: 36,
                        height: 4,
                        decoration: BoxDecoration(
                          color: ThemePalette.of(context).fillTone(0xFFBCCFC4),
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                  ],
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'SESUAIKAN UNTUKMU',
                              style: TextStyle(
                                fontSize: 9,
                                letterSpacing: 1.6,
                                fontWeight: FontWeight.w700,
                                color: ThemePalette.of(context).mutedText,
                              ),
                            ),
                            SizedBox(height: 6),
                            Text(
                              'Atur suara',
                              style: TextStyle(
                                fontSize: 25,
                                height: 1.2,
                                letterSpacing: -.7,
                                fontWeight: FontWeight.w700,
                                color: ThemePalette.of(context).primaryDark,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Tutup pengaturan suara',
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.close_rounded, size: 21),
                        style: IconButton.styleFrom(
                          backgroundColor: ThemePalette.of(context)
                              .fill(ThemePalette.of(context).background),
                          minimumSize: const Size(44, 44),
                          side: BorderSide(
                            color: ThemePalette.of(context).outline,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Pilih suara yang nyaman untukmu.',
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.5,
                      color: ThemePalette.of(context).mutedText,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Volume',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        '$percent%',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: ThemePalette.of(context).primaryDark,
                        ),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      IconButton(
                        tooltip: percent == 0
                            ? 'Aktifkan suara'
                            : 'Matikan suara',
                        isSelected: percent == 0,
                        onPressed: preferences.toggleMute,
                        icon: Icon(
                          percent == 0
                              ? Icons.volume_off_outlined
                              : Icons.volume_down_outlined,
                        ),
                        style: IconButton.styleFrom(
                          foregroundColor: ThemePalette.of(context).primaryDark,
                          backgroundColor: ThemePalette.of(context)
                              .fillTone(0xFFE8F0E4),
                          minimumSize: const Size(44, 44),
                          shape: const RoundedRectangleBorder(
                            borderRadius: BorderRadius.only(
                              topLeft: Radius.circular(15),
                              topRight: Radius.circular(15),
                              bottomLeft: Radius.circular(15),
                              bottomRight: Radius.circular(6),
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: SliderTheme(
                          data: SliderTheme.of(context).copyWith(
                            trackHeight: 6,
                            activeTrackColor: ThemePalette.of(context).primary,
                            inactiveTrackColor: ThemePalette.of(context)
                                .outline,
                            thumbColor: ThemePalette.of(context).primary,
                            overlayColor: ThemePalette.of(context).mint,
                            thumbShape: const RoundSliderThumbShape(
                              enabledThumbRadius: 10,
                              elevation: 0,
                              pressedElevation: 0,
                            ),
                            overlayShape: const RoundSliderOverlayShape(
                              overlayRadius: 18,
                            ),
                          ),
                          child: Slider(
                            value: preferences.effectiveVolume,
                            onChanged: (v) =>
                                preferences.update(volume: v, muted: false),
                            semanticFormatterCallback: (v) =>
                                '${(v * 100).round()} persen',
                            label: '$percent%',
                          ),
                        ),
                      ),
                      Icon(
                        Icons.volume_up_outlined,
                        color: ThemePalette.of(context).mutedText,
                        size: 20,
                      ),
                    ],
                  ),
                  Padding(
                    padding: const EdgeInsets.only(left: 54),
                    child: Text(
                      percent == 0 ? 'Suara dimatikan' : 'Suara aktif',
                      style: TextStyle(
                        fontSize: 11,
                        color: ThemePalette.of(context).mutedText,
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Divider(height: 1, color: ThemePalette.of(context).outline),
                  const SizedBox(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Flexible(
                        child: Text(
                          'Kecepatan membaca',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      Text(
                        labels[AudioPreferences.speeds.indexOf(
                          preferences.speed,
                        )],
                        style: TextStyle(
                          fontSize: 11,
                          color: ThemePalette.of(context).mutedText,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: List.generate(5, (i) {
                      final value = AudioPreferences.speeds[i],
                          selected = value == preferences.speed;
                      return Expanded(
                        child: Padding(
                          padding: EdgeInsets.only(right: i == 4 ? 0 : 4),
                          child: Semantics(
                            selected: selected,
                            button: true,
                            onTap: () => preferences.update(speed: value),
                            label:
                                '${value.toString().replaceAll('.0', '')} kali, ${labels[i]}',
                            child: ExcludeSemantics(
                              child: InkWell(
                                borderRadius: const BorderRadius.only(
                                  topLeft: Radius.circular(17),
                                  topRight: Radius.circular(17),
                                  bottomLeft: Radius.circular(17),
                                  bottomRight: Radius.circular(6),
                                ),
                                onTap: () => preferences.update(speed: value),
                                child: AnimatedContainer(
                                  duration: reduced
                                      ? Duration.zero
                                      : const Duration(milliseconds: 150),
                                  padding: const EdgeInsets.fromLTRB(
                                    1,
                                    10,
                                    1,
                                    4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: selected
                                        ? ThemePalette.of(
                                            context,
                                          ).fill(ThemePalette.of(context).mint)
                                        : Colors.transparent,
                                    borderRadius: const BorderRadius.only(
                                      topLeft: Radius.circular(17),
                                      topRight: Radius.circular(17),
                                      bottomLeft: Radius.circular(17),
                                      bottomRight: Radius.circular(6),
                                    ),
                                    border: Border(
                                      bottom: BorderSide(
                                        color: selected
                                            ? ThemePalette.of(context).primary
                                            : Colors.transparent,
                                        width: 3,
                                      ),
                                    ),
                                  ),
                                  child: Column(
                                    children: [
                                      Text(
                                        '${value.toString().replaceAll('.0', '')}\u00d7',
                                        style: TextStyle(
                                          fontSize: 17,
                                          fontWeight: FontWeight.w700,
                                          color: ThemePalette.of(context)
                                              .primaryDark,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      SizedBox(
                                        height: MediaQuery.textScalerOf(context)
                                            .scale(32),
                                        width: 48,
                                        child: Text(
                                          labels[i],
                                          textAlign: TextAlign.center,
                                          style: TextStyle(
                                            fontSize: 11,
                                            height: 1.3,
                                            color: ThemePalette.of(context)
                                                .mutedText,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Icon(
                                        Icons.check_rounded,
                                        size: 12,
                                        color: selected
                                            ? ThemePalette.of(context)
                                                  .primaryDark
                                            : Colors.transparent,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 16),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Baca soal otomatis'),
                    subtitle: const Text('Satu kali saat soal ditampilkan.'),
                    value: preferences.autoReadQuestions,
                    onChanged: (value) =>
                        preferences.update(autoReadQuestions: value),
                  ),
                  Divider(height: 1, color: ThemePalette.of(context).outline),
                  const SizedBox(height: 8),
                  TextButton.icon(
                    onPressed: preferences.reset,
                    icon: const Icon(Icons.restart_alt_rounded, size: 21),
                    label: const Text(
                      'Kembalikan ke default',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    style: TextButton.styleFrom(
                      foregroundColor: ThemePalette.of(context).primaryDark,
                      minimumSize: const Size(44, 44),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Rekamanmu tetap memakai suara asli.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 10,
                      color: ThemePalette.of(context).mutedText,
                    ),
                  ),
                  if (preferences.error.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        preferences.error,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 11,
                          color: ThemePalette.of(context).error,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );
}
