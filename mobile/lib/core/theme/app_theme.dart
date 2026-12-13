import 'package:flutter/material.dart';

import 'app_tokens.dart';
import 'theme_palette.dart';
import '../components/reference_design.dart';
import '../motion/app_motion.dart';

abstract final class AppTheme {
  static ThemeData get light => forMode(false);
  static ThemeData forMode(bool dark, {bool teacher = false}) {
    final palette = ThemePalette(dark: dark, teacher: teacher);
    final colorScheme = ColorScheme(
      brightness: dark ? Brightness.dark : Brightness.light,
      primary: palette.primary,
      onPrimary: dark ? palette.onPrimaryAction : palette.onAccent,
      primaryContainer: palette.mint,
      onPrimaryContainer: palette.text,
      secondary: palette.secondary,
      onSecondary: dark ? palette.onPrimaryAction : palette.onAccent,
      secondaryContainer: palette.sky,
      onSecondaryContainer: palette.text,
      tertiary: palette.accent,
      onTertiary: dark ? palette.background : palette.text,
      error: palette.error,
      onError: dark ? palette.background : palette.surface,
      surface: palette.surface,
      onSurface: palette.text,
      surfaceContainerHighest: palette.sky,
      surfaceContainerLowest: dark ? palette.background : null,
      surfaceContainerLow: dark ? palette.surfaceField : null,
      surfaceContainer: dark ? palette.surface : null,
      surfaceContainerHigh: dark ? palette.surfaceRaised : null,
      onSurfaceVariant: dark ? palette.mutedText : null,
      outlineVariant: dark ? palette.outline : null,
      outline: palette.outline,
      surfaceTint: Colors.transparent,
    );

    final baseTextTheme = TextTheme(
      displayLarge: TextStyle(
        color: palette.text,
        fontSize: 56,
        fontWeight: FontWeight.w800,
        height: 1.1,
        letterSpacing: -1.5,
      ),
      displayMedium: TextStyle(
        color: palette.text,
        fontSize: 44,
        fontWeight: FontWeight.w800,
        height: 1.15,
        letterSpacing: -1,
      ),
      displaySmall: TextStyle(
        color: palette.text,
        fontSize: 36,
        fontWeight: FontWeight.w700,
        height: 1.2,
        letterSpacing: -0.5,
      ),
      headlineLarge: TextStyle(
        color: palette.text,
        fontSize: 30,
        fontWeight: FontWeight.w700,
        height: 1.25,
        letterSpacing: -0.25,
      ),
      headlineMedium: TextStyle(
        color: palette.text,
        fontSize: 24,
        fontWeight: FontWeight.w700,
        height: 1.3,
      ),
      headlineSmall: TextStyle(
        color: palette.text,
        fontSize: 20,
        fontWeight: FontWeight.w600,
        height: 1.35,
      ),
      titleLarge: TextStyle(
        color: palette.text,
        fontSize: 18,
        fontWeight: FontWeight.w600,
        height: 1.4,
      ),
      titleMedium: TextStyle(
        color: palette.text,
        fontSize: 16,
        fontWeight: FontWeight.w600,
        height: 1.4,
      ),
      titleSmall: TextStyle(
        color: palette.text,
        fontSize: 14,
        fontWeight: FontWeight.w600,
        height: 1.4,
      ),
      bodyLarge: TextStyle(color: palette.text, fontSize: 16, height: 1.5),
      bodyMedium: TextStyle(color: palette.text, fontSize: 14, height: 1.5),
      bodySmall: TextStyle(color: palette.mutedText, fontSize: 12, height: 1.4),
      labelLarge: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w700,
        height: 1.3,
      ),
      labelMedium: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        height: 1.3,
      ),
      labelSmall: TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w600,
        height: 1.3,
      ),
    );

    final primaryBackground = dark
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
        : null;
    final primaryForeground = dark
        ? WidgetStateProperty.resolveWith<Color?>(
            (states) => states.contains(WidgetState.disabled)
                ? palette.disabledInk
                : palette.onPrimaryAction,
          )
        : null;
    final secondaryBackground = dark
        ? WidgetStateProperty.resolveWith<Color?>((states) {
            if (states.contains(WidgetState.disabled)) {
              return palette.disabledFill;
            }
            if (states.contains(WidgetState.pressed)) {
              return palette.interactivePressed;
            }
            if (states.contains(WidgetState.hovered)) {
              return palette.interactiveHover;
            }
            return null;
          })
        : null;

    return ThemeData(
      useMaterial3: true,
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: AppPageTransitions(),
          TargetPlatform.iOS: AppPageTransitions(),
          TargetPlatform.windows: AppPageTransitions(),
          TargetPlatform.macOS: AppPageTransitions(),
          TargetPlatform.linux: AppPageTransitions(),
        },
      ),
      extensions: [palette],
      visualDensity: VisualDensity.standard,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: palette.fill(palette.background),
      switchTheme: SwitchThemeData(
        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
        thumbColor: WidgetStateProperty.resolveWith(
          (states) => !dark
              ? Colors.white
              : states.contains(WidgetState.selected)
              ? palette.background
              : palette.mutedText,
        ),
        trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? palette.primary
              : dark
              ? palette.mint
              : const Color(0xFFCFDAD6),
        ),
      ),
      fontFamily: 'Arimo',
      textTheme: baseTextTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: palette.fill(palette.surface),
        foregroundColor: palette.text,
        centerTitle: false,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        titleTextStyle: baseTextTheme.titleLarge?.copyWith(
          fontWeight: FontWeight.w800,
          fontSize: 18,
        ),
      ),
      cardTheme: CardThemeData(
        color: palette.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: ReferenceDesign.panelRadius,
          side: BorderSide(color: palette.outline, width: 1),
        ),
        surfaceTintColor: Colors.transparent,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style:
            ElevatedButton.styleFrom(
              minimumSize: Size(
                AppTokens.minimumTouchTarget,
                AppTokens.buttonHeight,
              ),
              padding: const EdgeInsets.symmetric(
                horizontal: AppTokens.space24,
                vertical: AppTokens.space12,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppTokens.radiusMedium),
              ),
              textStyle: baseTextTheme.labelLarge,
              elevation: 0,
            ).copyWith(
              backgroundColor: primaryBackground,
              foregroundColor: primaryForeground,
            ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style:
            FilledButton.styleFrom(
              minimumSize: Size(
                AppTokens.minimumTouchTarget,
                AppTokens.buttonHeight,
              ),
              padding: const EdgeInsets.symmetric(
                horizontal: AppTokens.space20,
                vertical: AppTokens.space12,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppTokens.radiusMedium),
              ),
              textStyle: baseTextTheme.labelLarge?.copyWith(fontSize: 14),
              backgroundColor: palette.primaryFill,
              foregroundColor: palette.onPrimaryAction,
              elevation: 0,
            ).copyWith(
              backgroundColor: primaryBackground,
              foregroundColor: primaryForeground,
            ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style:
            OutlinedButton.styleFrom(
              minimumSize: Size(
                AppTokens.minimumTouchTarget,
                AppTokens.buttonHeight,
              ),
              padding: const EdgeInsets.symmetric(
                horizontal: AppTokens.space20,
                vertical: AppTokens.space12,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppTokens.radiusMedium),
              ),
              textStyle: baseTextTheme.labelLarge,
              side: BorderSide(color: palette.controlOutline, width: 1.5),
              foregroundColor: palette.primary,
            ).copyWith(
              backgroundColor: secondaryBackground,
              foregroundColor: dark
                  ? WidgetStateProperty.resolveWith<Color?>(
                      (states) => states.contains(WidgetState.disabled)
                          ? palette.disabledInk
                          : states.contains(WidgetState.hovered)
                          ? palette.interactiveAccent
                          : palette.primary,
                    )
                  : null,
            ),
      ),
      textButtonTheme: TextButtonThemeData(
        style:
            TextButton.styleFrom(
              minimumSize: Size(AppTokens.minimumTouchTarget, 40),
              padding: const EdgeInsets.symmetric(
                horizontal: AppTokens.space12,
                vertical: AppTokens.space8,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppTokens.radiusSmall),
              ),
              textStyle: baseTextTheme.labelLarge,
              foregroundColor: palette.primary,
            ).copyWith(
              backgroundColor: secondaryBackground,
              foregroundColor: dark
                  ? WidgetStateProperty.resolveWith<Color?>(
                      (states) => states.contains(WidgetState.disabled)
                          ? palette.disabledInk
                          : states.contains(WidgetState.hovered)
                          ? palette.interactiveAccent
                          : palette.primary,
                    )
                  : null,
            ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 72,
        backgroundColor: palette.fill(palette.surface),
        surfaceTintColor: Colors.transparent,
        elevation: AppTokens.elevationNavBar,
        shadowColor: palette.text.withValues(alpha: 0.08),
        labelTextStyle: WidgetStatePropertyAll(
          baseTextTheme.labelSmall?.copyWith(fontWeight: FontWeight.w600),
        ),
        indicatorColor: dark ? palette.mint : palette.primary.withValues(alpha: 0.1),
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: palette.fill(palette.surface),
        elevation: AppTokens.elevationNavBar,
        selectedItemColor: palette.primary,
        unselectedItemColor: palette.mutedText,
        type: BottomNavigationBarType.fixed,
        selectedLabelStyle: baseTextTheme.labelSmall?.copyWith(
          fontWeight: FontWeight.w700,
        ),
        unselectedLabelStyle: baseTextTheme.labelSmall?.copyWith(
          fontWeight: FontWeight.w500,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: palette.surfaceField,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppTokens.space14,
          vertical: 15,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppTokens.radiusMedium),
          borderSide: BorderSide(color: palette.controlOutline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppTokens.radiusMedium),
          borderSide: BorderSide(color: palette.controlOutline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppTokens.radiusMedium),
          borderSide: BorderSide(color: palette.primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppTokens.radiusMedium),
          borderSide: BorderSide(color: palette.error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppTokens.radiusMedium),
          borderSide: BorderSide(color: palette.error, width: 1.5),
        ),
        labelStyle: baseTextTheme.bodyMedium?.copyWith(
          color: palette.mutedText,
        ),
        hintStyle: baseTextTheme.bodyMedium?.copyWith(color: palette.mutedText),
        errorStyle: baseTextTheme.bodySmall?.copyWith(color: palette.error),
        floatingLabelBehavior: FloatingLabelBehavior.auto,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: palette.fill(palette.surface),
        selectedColor: dark
            ? palette.mint
            : palette.fill(palette.primary).withValues(alpha: 0.12),
        disabledColor: palette.outline.withValues(alpha: 0.3),
        labelStyle: baseTextTheme.labelMedium?.copyWith(color: palette.text),
        secondaryLabelStyle: baseTextTheme.labelMedium?.copyWith(
          color: palette.primary,
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: AppTokens.space12,
          vertical: AppTokens.space8,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTokens.radiusRound),
          side: BorderSide(color: palette.outline, width: 1),
        ),
        showCheckmark: false,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: palette.surfaceRaised,
        elevation: AppTokens.elevationModal,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTokens.radiusXLarge),
        ),
        surfaceTintColor: Colors.transparent,
        titleTextStyle: baseTextTheme.headlineSmall?.copyWith(
          fontWeight: FontWeight.w800,
        ),
        contentTextStyle: baseTextTheme.bodyMedium,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: palette.surfaceRaised,
        elevation: AppTokens.elevationModal,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppTokens.radiusXLarge),
          ),
        ),
        surfaceTintColor: Colors.transparent,
        modalBackgroundColor: palette.surfaceRaised,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: palette.fill(palette.text).withValues(alpha: 0.92),
        contentTextStyle: baseTextTheme.bodyMedium?.copyWith(
          color: palette.onAccent,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTokens.radiusMedium),
        ),
        actionTextColor: palette.accent,
      ),
      dividerTheme: DividerThemeData(
        color: palette.outline,
        thickness: 1,
        space: 1,
      ),
      listTileTheme: ListTileThemeData(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppTokens.space16,
          vertical: AppTokens.space8,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTokens.radiusMedium),
        ),
        titleTextStyle: baseTextTheme.titleMedium,
        subtitleTextStyle: baseTextTheme.bodySmall,
        leadingAndTrailingTextStyle: baseTextTheme.bodyMedium,
        iconColor: palette.mutedText,
        textColor: palette.text,
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: palette.primaryFill,
        foregroundColor: palette.onPrimaryAction,
        elevation: AppTokens.elevationRaised,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTokens.radiusXLarge),
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: palette.primary,
        linearTrackColor: palette.outline,
        circularTrackColor: palette.outline,
      ),
      tabBarTheme: TabBarThemeData(
        labelStyle: baseTextTheme.labelLarge?.copyWith(
          fontWeight: FontWeight.w700,
        ),
        unselectedLabelStyle: baseTextTheme.labelLarge?.copyWith(
          fontWeight: FontWeight.w500,
        ),
        labelColor: palette.primary,
        unselectedLabelColor: palette.mutedText,
        indicatorColor: palette.primary,
        indicatorSize: TabBarIndicatorSize.label,
        dividerColor: Colors.transparent,
        overlayColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.hovered)) {
            return palette.primary.withValues(alpha: 0.08);
          }
          return Colors.transparent;
        }),
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: palette.fill(palette.text).withValues(alpha: 0.9),
          borderRadius: BorderRadius.circular(AppTokens.radiusSmall),
        ),
        textStyle: baseTextTheme.bodySmall?.copyWith(color: palette.surface),
        padding: const EdgeInsets.symmetric(
          horizontal: AppTokens.space12,
          vertical: AppTokens.space8,
        ),
      ),
    );
  }
}
