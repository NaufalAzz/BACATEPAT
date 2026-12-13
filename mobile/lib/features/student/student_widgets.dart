import '../../core/theme/theme_palette.dart';

import 'package:flutter/material.dart';

import '../../core/theme/app_tokens.dart';
import '../../core/components/reference_design.dart';
import '../../core/motion/app_motion.dart';
import 'dart:async';
import '../../core/feedback/feedback_manager.dart';

abstract final class StudentColors {
  static const mint = AppTokens.mint;
  static const sunshine = AppTokens.sunshine;
  static const peach = AppTokens.coralSoft;
  static const sky = AppTokens.sky;
}

/// Small uppercase label above a section title.
class StudentSectionLabel extends StatelessWidget {
  const StudentSectionLabel(
    this.label, {
    this.color = AppTokens.mutedText,
    super.key,
  });

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Text(
    label.toUpperCase(),
    style: TextStyle(
      fontSize: 10,
      height: 1.4,
      letterSpacing: 1.1,
      fontWeight: FontWeight.w900,
      color: ThemePalette.of(context).resolve(color),
    ),
  );
}

class StudentPageHeading extends StatelessWidget {
  const StudentPageHeading({
    super.key,
    required this.title,
    required this.subtitle,
    this.subtitleColor = AppTokens.mutedText,
  });

  final String title;
  final String subtitle;
  final Color subtitleColor;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: AppTokens.space20),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: Theme.of(context).textTheme.headlineSmall
              ?.copyWith(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: AppTokens.space8),
        Text(
          subtitle,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: ThemePalette.of(context).resolve(subtitleColor),
            height: 1.5,
          ),
        ),
      ],
    ),
  );
}

class StudentPanel extends StatelessWidget {
  const StudentPanel({
    super.key,
    required this.child,
    this.color,
    this.padding,
  });

  final Widget child;
  final Color? color;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: color == null
          ? ThemePalette.of(context).fill(ThemePalette.of(context).surface)
          : ThemePalette.of(context).fill(color!),
      borderRadius: ReferenceDesign.panelRadius,
      border: Border.all(color: ThemePalette.of(context).outline),
      boxShadow: AppTokens.cardShadow,
    ),
    // ListTile needs a Material ancestor to paint ink and its own background.
    child: Material(
      type: MaterialType.transparency,
      child: Padding(
        padding: padding ?? const EdgeInsets.all(AppTokens.space16),
        child: child,
      ),
    ),
  );
}

class StudentAction extends StatelessWidget {
  const StudentAction({
    super.key,
    required this.label,
    required this.icon,
    required this.onPressed,
    this.color = AppTokens.primary,
    this.iconColor,
    this.textColor,
    this.expanded = true,
  });

  final String label;
  final IconData icon;
  final VoidCallback onPressed;
  final Color color;
  final Color? iconColor;
  final Color? textColor;
  final bool expanded;

  @override
  Widget build(BuildContext context) => MotionPress(
    child: FilledButton.icon(
      onPressed: () {
        unawaited(MobileFeedback.instance.emit(FeedbackCue.click));
        onPressed();
      },
      icon: Icon(
        icon,
        color: ThemePalette.of(context).dark
            ? ThemePalette.of(context).onPrimaryAction
            : iconColor == null
            ? null
            : ThemePalette.of(context).resolve(iconColor!),
        size: 20,
      ),
      label: Text(
        label,
        style: Theme.of(context).textTheme.labelLarge?.copyWith(
          color: ThemePalette.of(context).dark
              ? ThemePalette.of(context).onPrimaryAction
              : textColor == null
              ? ThemePalette.of(context).surface
              : ThemePalette.of(context).resolve(textColor!),
          fontWeight: FontWeight.w700,
          fontSize: 14,
        ),
      ),
      style: FilledButton.styleFrom(
        minimumSize: Size(
          expanded ? double.infinity : AppTokens.minimumTouchTarget,
          AppTokens.studentButtonHeight,
        ),
        backgroundColor: ThemePalette.of(context).actionFill(color),
        foregroundColor: ThemePalette.of(context).dark
            ? ThemePalette.of(context).onPrimaryAction
            : textColor == null
            ? ThemePalette.of(context).onAccent
            : ThemePalette.of(context).resolve(textColor!),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTokens.radiusMedium),
        ),
        elevation: 0,
        padding: const EdgeInsets.symmetric(
          horizontal: AppTokens.space20,
          vertical: AppTokens.space12,
        ),
      ),
    ),
  );
}

class StudentEmptyState extends StatelessWidget {
  const StudentEmptyState({
    super.key,
    required this.message,
    this.icon = Icons.auto_stories_outlined,
    this.iconColor = AppTokens.primary,
    this.action,
  });

  final String message;
  final IconData icon;
  final Color iconColor;
  final Widget? action;

  @override
  Widget build(BuildContext context) => StudentPanel(
    padding: const EdgeInsets.symmetric(
      horizontal: AppTokens.space20,
      vertical: AppTokens.space28,
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          icon,
          size: 40,
          color: ThemePalette.of(context).resolve(iconColor),
        ),
        const SizedBox(height: AppTokens.space12),
        Text(
          message,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: ThemePalette.of(context).mutedText,
            height: 1.5,
          ),
        ),
        if (action != null) ...[
          const SizedBox(height: AppTokens.space16),
          action!,
        ],
      ],
    ),
  );
}

/// Answer option drawn as a square tile, as in the question designs.
class StudentChoiceTile extends StatelessWidget {
  const StudentChoiceTile({
    super.key,
    required this.text,
    required this.selected,
    required this.correct,
    required this.onTap,
    this.enabled = true,
    this.largeVisual = false,
    this.marker,
    this.preview = false,
  });

  final String text;
  final bool selected;
  final bool correct;
  final VoidCallback? onTap;
  final bool enabled;
  final bool largeVisual;
  final String? marker;
  final bool preview;

  @override
  Widget build(BuildContext context) {
    final background = !selected
        ? ThemePalette.of(context).surface
        : preview
        ? ThemePalette.of(context).primaryLight
        : correct
        ? StudentColors.mint
        : StudentColors.peach;
    final border = !selected
        ? ThemePalette.of(context).outline
        : preview
        ? ThemePalette.of(context).primary
        : correct
        ? ThemePalette.of(context).primary
        : ThemePalette.of(context).coral;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: largeVisual
            ? const BorderRadius.only(
                topLeft: Radius.circular(22),
                topRight: Radius.circular(22),
                bottomRight: Radius.circular(22),
                bottomLeft: Radius.circular(8),
              )
            : BorderRadius.circular(AppTokens.radiusLarge),
        child: AnimatedContainer(
          duration: AppMotion.duration(context, AppMotion.quick),
          height: largeVisual ? 122 : 80,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: ThemePalette.of(context).fill(background),
            boxShadow: largeVisual
                ? [
                    BoxShadow(
                      color: selected
                          ? border
                          : ThemePalette.of(context).tone(0xFFCBDAD5),
                      offset: const Offset(0, 4),
                    ),
                  ]
                : null,
            borderRadius: largeVisual
                ? const BorderRadius.only(
                    topLeft: Radius.circular(22),
                    topRight: Radius.circular(22),
                    bottomRight: Radius.circular(22),
                    bottomLeft: Radius.circular(8),
                  )
                : BorderRadius.circular(AppTokens.radiusLarge),
            border: Border.all(color: border, width: selected ? 1.5 : 1),
          ),
          child: largeVisual
              ? Stack(
                  children: [
                    if (marker != null)
                      Positioned(
                        top: 7,
                        left: 8,
                        child: Container(
                          constraints: const BoxConstraints(minWidth: 22),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 5,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: ThemePalette.of(context)
                                .fillTone(0xFFF8F6EF),
                            borderRadius: BorderRadius.all(Radius.circular(7)),
                          ),
                          child: Text(
                            marker!,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 10,
                              color: ThemePalette.of(context).mutedText,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                    Positioned(
                      top: 7,
                      right: 8,
                      child: Container(
                        width: 21,
                        height: 21,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: selected
                                ? ThemePalette.of(context).primary
                                : ThemePalette.of(context).outline,
                            width: selected ? 5 : 1,
                          ),
                        ),
                      ),
                    ),
                    Center(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(6, 17, 6, 4),
                        child: Text(
                          text,
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: text.length <= 2 ? 48 : 21,
                            height: 1.1,
                            fontWeight: FontWeight.w800,
                            color: ThemePalette.of(context).text,
                          ),
                        ),
                      ),
                    ),
                  ],
                )
              : Text(
                  text,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: ThemePalette.of(context).text,
                  ),
                ),
        ),
      ),
    );
  }
}

class StudentProgressBar extends StatelessWidget {
  const StudentProgressBar({
    super.key,
    required this.label,
    required this.value,
    this.max = 100,
    this.height = 8,
    this.showPercent = true,
  });

  final String label;
  final int value;
  final int max;
  final double height;
  final bool showPercent;

  Color _progressColor(BuildContext context) {
    if (value < 60) return ThemePalette.of(context).coral;
    if (value < 80) return ThemePalette.of(context).accent;
    return ThemePalette.of(context).primary;
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: AppTokens.space6),
    child: Row(
      children: [
        Expanded(
          flex: 3,
          child: Text(
            label,
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: ThemePalette.of(context).text),
          ),
        ),
        Expanded(
          flex: 7,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppTokens.radiusRound),
            child: TweenAnimationBuilder<double>(
              tween: Tween(end: max > 0 ? (value / max).clamp(0.0, 1.0) : 0),
              duration: AppMotion.duration(context, AppMotion.entrance),
              curve: AppMotion.curve,
              builder: (context, progress, _) => LinearProgressIndicator(
                value: progress,
                minHeight: height,
                backgroundColor: ThemePalette.of(context).fillTone(0xFFE9EEEC),
                color: _progressColor(context),
              ),
            ),
          ),
        ),
        if (showPercent) ...[
          const SizedBox(width: AppTokens.space12),
          SizedBox(
            width: 32,
            child: Text(
              '$value',
              textAlign: TextAlign.end,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: ThemePalette.of(context).text,
              ),
            ),
          ),
        ],
      ],
    ),
  );
}

class StudentChip extends StatelessWidget {
  const StudentChip({
    required this.label,
    this.icon,
    this.color = AppTokens.primary,
    this.backgroundColor,
    this.selected = false,
    this.onTap,
    super.key,
  });

  final String label;
  final IconData? icon;
  final Color color;
  final Color? backgroundColor;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(AppTokens.radiusRound),
    child: Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTokens.space14,
        vertical: AppTokens.space8,
      ),
      decoration: BoxDecoration(
        color:
            (backgroundColor == null
                ? null
                : ThemePalette.of(context).fill(backgroundColor!)) ??
            (selected
                ? ThemePalette.of(context).fill(ThemePalette.of(context).text)
                : ThemePalette.of(context)
                      .fill(ThemePalette.of(context).surface)),
        borderRadius: BorderRadius.circular(AppTokens.radiusRound),
        border: Border.all(
          color: selected
              ? ThemePalette.of(context).text
              : ThemePalette.of(context).outline,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(
              icon,
              size: 15,
              color: selected
                  ? ThemePalette.of(context).tone(0xFFFFFFFF)
                  : ThemePalette.of(context).resolve(color),
            ),
            const SizedBox(width: AppTokens.space6),
          ],
          Text(
            label,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: selected
                  ? ThemePalette.of(context).tone(0xFFFFFFFF)
                  : ThemePalette.of(context).resolve(color),
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    ),
  );
}

class StudentAvatar extends StatelessWidget {
  const StudentAvatar({
    required this.name,
    this.radius = 24,
    this.backgroundColor,
    super.key,
  });

  final String name;
  final double radius;
  final Color? backgroundColor;

  @override
  Widget build(BuildContext context) => CircleAvatar(
    radius: radius,
    backgroundColor:
        backgroundColor ??
        ThemePalette.of(context).fill(ThemePalette.of(context).sunshine),
    child: Text(
      name.characters.first.toUpperCase(),
      style: TextStyle(
        fontSize: radius * 0.6,
        fontWeight: FontWeight.w800,
        color: backgroundColor != null
            ? ThemePalette.of(context).tone(0xFFFFFFFF)
            : ThemePalette.of(context).text,
      ),
    ),
  );
}
