import '../../core/theme/theme_palette.dart';

import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';
import '../motion/app_motion.dart';

class BacaButton extends StatelessWidget {
  const BacaButton({
    required this.label,
    required this.onPressed,
    this.icon,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final palette = ThemePalette.of(context);
    return MotionPress(
      enabled: onPressed != null,
      child: SizedBox(
        width: double.infinity,
        child: ElevatedButton.icon(
          iconAlignment: IconAlignment.end,
          onPressed: onPressed,
          icon: Icon(icon ?? Icons.arrow_forward_rounded, size: 22),
          label: Text(label),
          style:
              ElevatedButton.styleFrom(
                backgroundColor: palette.dark
                    ? palette.primaryFill
                    : Theme.of(context).colorScheme.primary,
                foregroundColor: palette.onPrimaryAction,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                minimumSize: const Size(
                  AppTokens.minimumTouchTarget,
                  AppTokens.buttonHeight,
                ),
              ).copyWith(
                backgroundColor: palette.dark
                    ? WidgetStateProperty.resolveWith<Color?>((states) {
                        if (states.contains(WidgetState.disabled)) {
                          return palette.disabledFill;
                        }
                        if (states.contains(WidgetState.pressed)) {
                          return palette.primaryPressed;
                        }
                        if (states.contains(WidgetState.hovered)) {
                          return palette.primaryHover;
                        }
                        return palette.primaryFill;
                      })
                    : null,
                foregroundColor: palette.dark
                    ? WidgetStateProperty.resolveWith<Color?>(
                        (states) => states.contains(WidgetState.disabled)
                            ? palette.disabledInk
                            : palette.onPrimaryAction,
                      )
                    : null,
              ),
        ),
      ),
    );
  }
}
