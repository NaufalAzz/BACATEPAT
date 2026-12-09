import '../../core/theme/theme_palette.dart';

import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';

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
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        iconAlignment: IconAlignment.end,
        onPressed: onPressed,
        icon: Icon(icon ?? Icons.arrow_forward_rounded, size: 22),
        label: Text(label),
        style: ElevatedButton.styleFrom(
          backgroundColor: ThemePalette.of(context).dark
              ? ThemePalette.of(context).primaryFill
              : Theme.of(context).colorScheme.primary,
          foregroundColor: ThemePalette.of(context).onPrimaryAction,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          minimumSize: const Size(
            AppTokens.minimumTouchTarget,
            AppTokens.buttonHeight,
          ),
        ),
      ),
    );
  }
}
