import '../../core/theme/theme_palette.dart';

import 'package:flutter/material.dart';

import '../../core/theme/app_tokens.dart';
import '../../core/components/reference_design.dart';

class TeacherPageHeading extends StatelessWidget {
  const TeacherPageHeading({
    required this.title,
    required this.subtitle,
    this.section,
    this.action,
    this.onBack,
    this.titleSize = 30,
    super.key,
  });

  final String title;
  final String subtitle;
  final String? section;
  final Widget? action;
  final VoidCallback? onBack;
  final double titleSize;

  @override
  Widget build(BuildContext context) {
    final text = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (section != null) ...[
          Text(
            section!.toUpperCase(),
            style: TextStyle(
              fontSize: 11,
              letterSpacing: 1.1,
              fontWeight: FontWeight.w800,
              color: ThemePalette.of(context).resolve(ReferenceDesign.teacher),
            ),
          ),
          const SizedBox(height: 7),
        ],
        Text(
          title,
          style: TextStyle(
            fontSize: titleSize,
            letterSpacing: -1.1,
            height: 1.2,
            color: ThemePalette.of(context).text,
          ),
        ),
        if (subtitle.isNotEmpty) const SizedBox(height: 7),
        if (subtitle.isNotEmpty)
          Text(
            subtitle,
            style: TextStyle(
              fontSize: 13,
              height: 1.45,
              color: ThemePalette.of(context)
                  .resolve(ReferenceDesign.teacherBody),
            ),
          ),
        if (action != null) ...[
          const SizedBox(height: 16),
          Align(alignment: Alignment.centerLeft, child: action!),
        ],
      ],
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: AppTokens.space16),
      child: onBack == null
          ? text
          : Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 42,
                  height: 42,
                  margin: const EdgeInsets.only(top: 2, right: 12),
                  decoration: BoxDecoration(
                    color: ThemePalette.of(context)
                        .fill(ThemePalette.of(context).surface),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: ThemePalette.of(context)
                          .stroke(ReferenceDesign.teacherHairline),
                    ),
                  ),
                  child: IconButton(
                    padding: EdgeInsets.zero,
                    onPressed: onBack,
                    icon: const Icon(Icons.chevron_left_rounded, size: 22),
                    tooltip: 'Kembali',
                  ),
                ),
                Expanded(child: text),
              ],
            ),
    );
  }
}

class TeacherPanel extends StatelessWidget {
  const TeacherPanel({
    required this.child,
    this.title,
    this.eyebrow,
    this.trailing,
    this.color,
    this.padding,
    super.key,
  });

  final Widget child;
  final String? title;
  final String? eyebrow;
  final Widget? trailing;
  final Color? color;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: color == null
          ? ThemePalette.of(context).fill(ThemePalette.of(context).surface)
          : ThemePalette.of(context).fill(color!),
      borderRadius: ReferenceDesign.panelRadius,
      border: Border.all(
        color: ThemePalette.of(context)
            .stroke(ReferenceDesign.teacherHairline),
      ),
    ),
    // ListTile needs a Material ancestor to paint ink and its own background.
    child: Material(
      type: MaterialType.transparency,
      child: Padding(
        padding: padding ?? const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (title != null) ...[
              if (eyebrow != null) ...[
                Text(
                  eyebrow!.toUpperCase(),
                  style: TextStyle(
                    fontSize: 10,
                    letterSpacing: 1.1,
                    fontWeight: FontWeight.w900,
                    color: ThemePalette.of(context)
                        .resolve(ReferenceDesign.teacherBody),
                  ),
                ),
                const SizedBox(height: 2),
              ],
              Row(
                children: [
                  Expanded(
                    child: Text(
                      title!,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: ThemePalette.of(context).text,
                      ),
                    ),
                  ),
                  ?trailing,
                ],
              ),
              const SizedBox(height: AppTokens.space12),
            ],
            child,
          ],
        ),
      ),
    ),
  );
}

/// Form card used by every create/edit screen.
class TeacherFormPanel extends StatelessWidget {
  const TeacherFormPanel({
    required this.sections,
    required this.saveLabel,
    required this.onSave,
    required this.onCancel,
    super.key,
  });

  final List<Widget> sections;
  final String saveLabel;
  final VoidCallback onSave;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: ThemePalette.of(context).fill(ThemePalette.of(context).surface),
      borderRadius: ReferenceDesign.tileRadius,
      border: Border.all(
        color: ThemePalette.of(context)
            .stroke(ReferenceDesign.teacherHairline),
      ),
    ),
    clipBehavior: Clip.antiAlias,
    child: Column(
      children: [
        for (var i = 0; i < sections.length; i++) ...[
          Padding(
            padding: const EdgeInsets.all(AppTokens.space16),
            child: sections[i],
          ),
          if (i < sections.length - 1)
            Divider(
              height: 1,
              color: ThemePalette.of(context)
                  .resolve(ReferenceDesign.teacherHairline),
            ),
        ],
        Container(
          width: double.infinity,
          color: ThemePalette.of(context).fill(ReferenceDesign.teacherCanvas),
          padding: const EdgeInsets.fromLTRB(16, 10, 12, 10),
          child: Wrap(
            alignment: WrapAlignment.end,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppTokens.space8,
            runSpacing: AppTokens.space6,
            children: [
              TextButton(
                onPressed: onCancel,
                style: TextButton.styleFrom(
                  foregroundColor: ThemePalette.of(context).text,
                  minimumSize: const Size(0, 40),
                ),
                child: const Text(
                  'Batal',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                ),
              ),
              FilledButton(
                onPressed: onSave,
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 40),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  textStyle: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                child: Text(saveLabel),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

/// Dark teal guidance card shown beside reference create/edit forms.
class TeacherInfoCard extends StatelessWidget {
  const TeacherInfoCard({
    required this.eyebrow,
    required this.title,
    required this.body,
    super.key,
  });

  final String eyebrow;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.fromLTRB(20, 22, 22, 24),
    decoration: BoxDecoration(
      color: ThemePalette.of(context).fill(ReferenceDesign.teacherDeep),
      borderRadius: BorderRadius.only(
        topLeft: Radius.circular(8),
        topRight: Radius.circular(34),
        bottomLeft: Radius.circular(8),
        bottomRight: Radius.circular(8),
      ),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          eyebrow.toUpperCase(),
          style: TextStyle(
            fontSize: 10,
            letterSpacing: 1,
            fontWeight: FontWeight.w800,
            color: ThemePalette.of(context).resolve(ReferenceDesign.orange),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          title,
          style: TextStyle(
            fontSize: 21,
            height: 1.32,
            letterSpacing: -0.4,
            fontWeight: FontWeight.w500,
            color: ThemePalette.of(context).tone(0xFFFFFFFF),
          ),
        ),
        const SizedBox(height: 14),
        Text(
          body,
          style: TextStyle(
            fontSize: 13,
            height: 1.55,
            color: ThemePalette.of(context)
                .resolve(ReferenceDesign.teacherTint),
          ),
        ),
      ],
    ),
  );
}

/// White panel wrapper for reference create/edit forms.
class TeacherFormSheet extends StatelessWidget {
  const TeacherFormSheet({required this.children, this.footer, super.key});

  final List<Widget> children;
  final Widget? footer;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.fromLTRB(20, 22, 20, 18),
    decoration: BoxDecoration(
      color: ThemePalette.of(context).fill(ThemePalette.of(context).surface),
      borderRadius: ReferenceDesign.tileRadius,
      border: Border.all(
        color: ThemePalette.of(context)
            .stroke(ReferenceDesign.teacherHairline),
      ),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < children.length; i++) ...[
          if (i > 0) const SizedBox(height: 18),
          children[i],
        ],
        if (footer != null) ...[
          const SizedBox(height: 18),
          Divider(
            height: 1,
            color: ThemePalette.of(context)
                .resolve(ReferenceDesign.teacherHairline),
          ),
          const SizedBox(height: 16),
          footer!,
        ],
      ],
    ),
  );
}

/// Right-aligned cancel + save row matching the reference footers.
class TeacherFormFooter extends StatelessWidget {
  const TeacherFormFooter({
    required this.onCancel,
    required this.onSave,
    required this.saveLabel,
    this.saveKey,
    super.key,
  });

  final VoidCallback onCancel;
  final VoidCallback onSave;
  final String saveLabel;
  final Key? saveKey;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.end,
    children: [
      Flexible(
        child: OutlinedButton(
          onPressed: onCancel,
          style: OutlinedButton.styleFrom(
            foregroundColor: ThemePalette.of(context)
                .resolve(ReferenceDesign.teacherDeep),
            side: BorderSide(
              color: ThemePalette.of(context)
                  .stroke(ReferenceDesign.teacherHairline),
            ),
            minimumSize: const Size(0, 46),
            padding: const EdgeInsets.symmetric(horizontal: 18),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          child: const Text(
            'Batal',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
          ),
        ),
      ),
      const SizedBox(width: 10),
      Flexible(
        flex: 2,
        child: FilledButton.icon(
          key: saveKey,
          onPressed: onSave,
          icon: const Icon(Icons.check_rounded, size: 18),
          label: Text(
            saveLabel,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
          ),
          style: FilledButton.styleFrom(
            foregroundColor: ThemePalette.of(context).dark
                ? ThemePalette.of(context).background
                : null,
            backgroundColor: ThemePalette.of(context)
                .actionFill(ReferenceDesign.teacher),
            minimumSize: const Size(0, 46),
            padding: const EdgeInsets.symmetric(horizontal: 16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        ),
      ),
    ],
  );
}

class TeacherFormSection extends StatelessWidget {
  const TeacherFormSection({
    required this.title,
    required this.children,
    this.description,
    super.key,
  });

  final String title;
  final String? description;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        title,
        style: TextStyle(
          fontSize: 17,
          fontWeight: FontWeight.w400,
          color: ThemePalette.of(context).text,
        ),
      ),
      if (description != null) ...[
        const SizedBox(height: 2),
        Text(
          description!,
          style: TextStyle(
            fontSize: 11.5,
            color: ThemePalette.of(context)
                .resolve(ReferenceDesign.teacherBody),
          ),
        ),
      ],
      const SizedBox(height: AppTokens.space16),
      for (var i = 0; i < children.length; i++) ...[
        if (i > 0) const SizedBox(height: AppTokens.space12),
        children[i],
      ],
    ],
  );
}

class MetricTile extends StatelessWidget {
  const MetricTile({
    required this.label,
    required this.value,
    required this.icon,
    this.tint = ReferenceDesign.teacher,
    this.subtitle,
    super.key,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color tint;
  final String? subtitle;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final iconTile = Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          color: tint.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(AppTokens.radiusMedium),
        ),
        child: Icon(
          icon,
          color: ThemePalette.of(context).resolve(tint),
          size: 24,
        ),
      );
      final texts = Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label.toUpperCase(),
            style: TextStyle(
              fontSize: 9.5,
              letterSpacing: 0.8,
              color: ThemePalette.of(context)
                  .resolve(ReferenceDesign.teacherBody),
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: TextStyle(
              fontSize: 26,
              height: 1.2,
              fontWeight: FontWeight.w700,
              color: ThemePalette.of(context).text,
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 2),
            Text(
              subtitle!,
              style: TextStyle(
                fontSize: 11.5,
                color: ThemePalette.of(context)
                    .resolve(ReferenceDesign.teacherBody),
              ),
            ),
          ],
        ],
      );
      return Container(
        decoration: BoxDecoration(
          color: ThemePalette.of(context)
              .fill(ThemePalette.of(context).surface),
          borderRadius: BorderRadius.circular(AppTokens.radiusXLarge),
          border: Border.all(
            color: ThemePalette.of(context)
                .stroke(ReferenceDesign.teacherHairline),
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: ThemePalette.of(context).text.withValues(alpha: 0.04),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        padding: const EdgeInsets.all(AppTokens.space14),
        // Narrow tiles stack so long labels never force a cramped column.
        child: constraints.maxWidth < 240
            ? Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  iconTile,
                  const SizedBox(height: AppTokens.space12),
                  texts,
                ],
              )
            : Row(
                children: [
                  iconTile,
                  const SizedBox(width: AppTokens.space16),
                  Expanded(child: texts),
                ],
              ),
      );
    },
  );
}

class StatusBadge extends StatelessWidget {
  const StatusBadge({
    required this.label,
    this.variant = StatusVariant.neutral,
    super.key,
  });

  final String label;
  final StatusVariant variant;

  @override
  Widget build(BuildContext context) {
    Color bgColor;
    Color fgColor;

    switch (variant) {
      case StatusVariant.success:
        bgColor = ThemePalette.of(context).success.withValues(alpha: 0.12);
        fgColor = ThemePalette.of(context).success;
        break;
      case StatusVariant.warning:
        bgColor = ThemePalette.of(context).warning.withValues(alpha: 0.12);
        fgColor = ThemePalette.of(context).warning;
        break;
      case StatusVariant.error:
        bgColor = ThemePalette.of(context).error.withValues(alpha: 0.12);
        fgColor = ThemePalette.of(context).error;
        break;
      case StatusVariant.info:
        bgColor = ThemePalette.of(context).secondary.withValues(alpha: 0.12);
        fgColor = ThemePalette.of(context).secondary;
        break;
      case StatusVariant.active:
        bgColor = ThemePalette.of(context)
            .resolve(ReferenceDesign.teacher)
            .withValues(alpha: 0.12);
        fgColor = ThemePalette.of(context).resolve(ReferenceDesign.teacher);
        break;
      case StatusVariant.pending:
        bgColor = ThemePalette.of(context).accent.withValues(alpha: 0.12);
        fgColor = ThemePalette.of(context).accent;
        break;
      default:
        bgColor = ThemePalette.of(context)
            .resolve(ReferenceDesign.teacherHairline)
            .withValues(alpha: 0.2);
        fgColor = ThemePalette.of(context).resolve(ReferenceDesign.teacherBody);
    }

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTokens.space12,
        vertical: AppTokens.space6,
      ),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(AppTokens.radiusRound),
        border: Border.all(color: fgColor.withValues(alpha: 0.3), width: 1),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelMedium
            ?.copyWith(color: fgColor, fontWeight: FontWeight.w700),
      ),
    );
  }
}

enum StatusVariant { neutral, success, warning, error, info, active, pending }

class EmptyState extends StatelessWidget {
  const EmptyState({
    required this.message,
    this.icon = Icons.inbox_outlined,
    this.iconColor = ReferenceDesign.teacherBody,
    this.action,
    super.key,
  });

  final String message;
  final IconData icon;
  final Color iconColor;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(
      horizontal: AppTokens.space24,
      vertical: AppTokens.space32,
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          icon,
          size: 56,
          color: ThemePalette.of(context).resolve(iconColor),
        ),
        const SizedBox(height: AppTokens.space16),
        Text(
          message,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyLarge
              ?.copyWith(color: ThemePalette.of(context).text, height: 1.5),
        ),
        if (action != null) ...[
          const SizedBox(height: AppTokens.space20),
          action!,
        ],
      ],
    ),
  );
}

class TeacherChip extends StatelessWidget {
  const TeacherChip({
    required this.label,
    this.icon,
    this.color = ReferenceDesign.teacher,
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
  Widget build(BuildContext context) {
    final color = ThemePalette.of(context).resolve(this.color);
    final bgColor =
        (backgroundColor == null
            ? null
            : ThemePalette.of(context).fill(backgroundColor!)) ??
        color.withValues(alpha: selected ? 0.15 : 0.08);
    final fgColor = selected ? color : color.withValues(alpha: 0.8);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppTokens.radiusRound),
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppTokens.space16,
          vertical: AppTokens.space8,
        ),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(AppTokens.radiusRound),
          border: Border.all(
            color: selected ? color : Colors.transparent,
            width: 1.5,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 16, color: fgColor),
              const SizedBox(width: AppTokens.space8),
            ],
            Text(
              label,
              style: Theme.of(context).textTheme.labelMedium
                  ?.copyWith(color: fgColor, fontWeight: FontWeight.w700),
            ),
          ],
        ),
      ),
    );
  }
}

class TeacherAvatar extends StatelessWidget {
  const TeacherAvatar({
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
        ThemePalette.of(context)
            .fill(ThemePalette.of(context).secondary)
            .withValues(alpha: 0.12),
    child: Text(
      name.characters.first.toUpperCase(),
      style: TextStyle(
        fontSize: radius * 0.65,
        fontWeight: FontWeight.w800,
        color: backgroundColor != null
            ? ThemePalette.of(context).tone(0xFFFFFFFF)
            : ThemePalette.of(context).secondary,
      ),
    ),
  );
}
