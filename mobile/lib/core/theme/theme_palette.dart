import 'package:flutter/material.dart';

import 'app_tokens.dart';

@immutable
class ThemePalette extends ThemeExtension<ThemePalette> {
  const ThemePalette({this.dark = false, this.teacher = false});
  final bool dark, teacher;
  static ThemePalette of(BuildContext context) =>
      Theme.of(context).extension<ThemePalette>() ?? const ThemePalette();
  Color get background => dark
      ? Color(teacher ? 0xFF0F172A : 0xFF111827)
      : teacher
      ? const Color(0xFFF5F8FC)
      : AppTokens.background;
  Color get surface =>
      dark ? Color(teacher ? 0xFF1E293B : 0xFF1B2430) : AppTokens.surface;
  Color get surfaceRaised =>
      dark ? Color(teacher ? 0xFF2D3E55 : 0xFF2B3B4E) : surface;
  Color get surfaceField =>
      dark ? Color(teacher ? 0xFF162235 : 0xFF15202E) : surface;
  Color get controlOutline => dark ? const Color(0xFF7B8C9E) : outline;
  Color get text =>
      dark ? Color(teacher ? 0xFFF8FAFC : 0xFFF3F4F6) : AppTokens.text;
  Color get mutedText =>
      dark ? Color(teacher ? 0xFFCBD5E1 : 0xFFC7D2DA) : AppTokens.mutedText;
  Color get primary => dark
      ? Color(teacher ? 0xFF7BA9E0 : 0xFF7CC6B6)
      : teacher
      ? const Color(0xFF315F8F)
      : AppTokens.primary;
  Color get primaryDark => dark ? text : AppTokens.primaryDark;
  Color get primaryFill => dark ? primary : fill(primary);
  Color get onPrimaryAction => dark ? background : surface;
  Color get primaryHover =>
      dark ? Color(teacher ? 0xFF92B9E8 : 0xFF91D0C2) : primaryFill;
  Color get primaryPressed =>
      dark ? Color(teacher ? 0xFF6D99CB : 0xFF6AB4A5) : primaryFill;
  Color get interactiveHover =>
      dark ? Color(teacher ? 0xFF344A64 : 0xFF304354) : surface;
  Color get interactivePressed =>
      dark ? Color(teacher ? 0xFF293E56 : 0xFF263849) : surface;
  Color get interactiveAccent =>
      dark ? Color(teacher ? 0xFF98C1EC : 0xFF8AD1C1) : primary;
  Color get disabledFill =>
      dark ? Color(teacher ? 0xFF27364A : 0xFF263440) : surface;
  Color get disabledInk =>
      dark ? Color(teacher ? 0xFFAFBED0 : 0xFFAAB7C4) : mutedText;
  Color get primaryLight => resolve(AppTokens.primaryLight);
  Color get secondary => resolve(AppTokens.secondary);
  Color get accent => resolve(AppTokens.accent);
  Color get coral => resolve(AppTokens.coral);
  Color get coralLight => resolve(AppTokens.coralLight);
  Color get outline =>
      dark ? Color(teacher ? 0xFF334155 : 0xFF334155) : AppTokens.outline;
  Color get mint =>
      dark ? Color(teacher ? 0xFF26364A : 0xFF243140) : AppTokens.mint;
  Color get sky => dark ? const Color(0xFF283B52) : AppTokens.sky;
  Color get sunshine => dark ? const Color(0xFF3C3527) : AppTokens.sunshine;
  Color get coralSoft => dark ? const Color(0xFF412C31) : AppTokens.coralSoft;
  Color get coralDark => resolve(AppTokens.coralDark);
  Color get success => dark ? const Color(0xFF7CC6B6) : AppTokens.success;
  Color get error => resolve(AppTokens.error);
  Color get warning => resolve(AppTokens.warning);
  Color get onAccent => dark ? text : surface;
  Color get brandBackdrop => Colors.transparent;
  Color get illustrationBackdrop =>
      dark ? AppTokens.background : Colors.transparent;
  Color shadow(Color color) =>
      dark ? const Color(0xFF071319).withValues(alpha: color.a) : color;
  Color actionFill(Color color) {
    if (!dark || color.a == 0) return color;
    final hsl = HSLColor.fromColor(color);
    if (hsl.lightness > .95) return surface;
    if (color == success) return success;
    if (hsl.saturation > .2 && (hsl.hue < 25 || hsl.hue > 330)) return error;
    if (hsl.saturation > .2 && hsl.hue > 25 && hsl.hue < 70) return warning;
    return primary;
  }

  Color stroke(Color color) {
    if (!dark || color.a == 0) return color;
    final hsl = HSLColor.fromColor(color);
    return (hsl.lightness > .8 ? outline : resolve(color)).withValues(
      alpha: color.a,
    );
  }

  Color strokeTone(int value) => stroke(Color(value));
  Color actionFillTone(int value) => actionFill(Color(value));
  Color fillTone(int value) => fill(Color(value));
  Color fill(Color color) {
    if (!dark || color.a == 0) return color;
    final rgb = color.toARGB32() & 0xffffff;
    if ({
      0x0f172a,
      0x111827,
      0x1e293b,
      0x1b2430,
      0x26364a,
      0x243140,
      0x283b52,
      0x3c3527,
      0x412c31,
      0x293c46,
      0x2a3b51,
      0x614a26,
      0x5c3034,
    }.contains(rgb)) {
      return color;
    }
    final hsl = HSLColor.fromColor(color), h = hsl.hue, l = hsl.lightness;
    Color result;
    if ([0xfbf8f0, 0xf5f8fc].contains(rgb)) {
      result = background;
    } else if (l > .95) {
      result = surface;
    } else if (color == success) {
      result = const Color(0xFF293C46);
    } else if (hsl.saturation > .2 && l < .84 && (h < 25 || h > 330)) {
      result = const Color(0xFF5C3034);
    } else if (hsl.saturation > .2 && l < .84 && h > 25 && h <= 70) {
      result = const Color(0xFF614A26);
    } else if (l < .4 || color == primary || color == text) {
      result = Color(
        h > 70 && h < 280 || color == text
            ? (teacher ? 0xFF2A3B51 : 0xFF293C46)
            : h > 25 && h <= 70
            ? 0xFF614A26
            : hsl.saturation > .2
            ? 0xFF5C3034
            : background.toARGB32(),
      );
    } else if (l > .78) {
      result = Color(
        h > 70 && h < 190
            ? (teacher ? 0xFF26364A : 0xFF243140)
            : h >= 190 && h < 280
            ? 0xFF283B52
            : h > 25 && h <= 70
            ? 0xFF3C3527
            : 0xFF412C31,
      );
    } else {
      result = outline;
    }
    return result.withValues(alpha: color.a);
  }

  Color tone(int value) => resolve(Color(value));
  Color resolve(Color color) {
    if (!dark || color.a == 0) return color;
    final value = color.toARGB32() & 0xffffff;
    if ({
      0x0f172a,
      0x111827,
      0x1e293b,
      0x1b2430,
      0xf8fafc,
      0xf3f4f6,
      0xcbd5e1,
      0xc7d2da,
      0x7ba9e0,
      0x7cc6b6,
      0x334155,
      0x26364a,
      0x243140,
      0x283b52,
      0x3c3527,
      0x412c31,
      0xa68e56,
      0xf2a59c,
      0xf2c66d,
      0x9cc6f0,
      0xc2b4ed,
      0x293c46,
      0x2a3b51,
      0x614a26,
      0x5c3034,
    }.contains(value)) {
      return color;
    }
    Color result;
    if ([0xfbf8f0, 0xf5f8fc].contains(value)) {
      result = text;
    } else if ([0xffffff, 0xfffefa, 0xfcfaf5, 0xf8faff].contains(value)) {
      result = text;
    } else if ([0xd7e1de, 0xd8e1eb, 0xc5d9cf, 0xe1e8e5].contains(value)) {
      result = outline;
    } else if ([0x566d72, 0x5b7378, 0x58718d, 0x64748b].contains(value)) {
      result = mutedText;
    } else {
      final hsl = HSLColor.fromColor(color), l = hsl.lightness, h = hsl.hue;
      if (hsl.saturation < .13) {
        result = l > .86
            ? text
            : l > .68
            ? mutedText
            : l > .34
            ? mutedText
            : text;
      } else if (l > .84) {
        result = text;
      } else if (l > .68) {
        result = h > 70 && h < 280 ? text : const Color(0xFFF2C66D);
      } else if (l < .30) {
        result = text;
      } else if (h < 25 || h > 330) {
        result = const Color(0xFFF2A59C);
      } else if (h < 75) {
        result = const Color(0xFFF2C66D);
      } else if (h < 190) {
        result = primary;
      } else if (h < 280) {
        result = const Color(0xFF9CC6F0);
      } else {
        result = const Color(0xFFC2B4ED);
      }
    }
    return result.withValues(alpha: color.a);
  }

  @override
  ThemePalette copyWith({bool? dark, bool? teacher}) =>
      ThemePalette(dark: dark ?? this.dark, teacher: teacher ?? this.teacher);
  @override
  ThemePalette lerp(covariant ThemePalette? other, double t) {
    if (other == null || t == 0) return this;
    if (t == 1) return other;
    return _PaletteTransition(this, other, t);
  }
}

class _PaletteTransition extends ThemePalette {
  _PaletteTransition(this.from, this.to, this.t)
    : super(
        dark: t < .5 ? from.dark : to.dark,
        teacher: t < .5 ? from.teacher : to.teacher,
      );
  final ThemePalette from, to;
  final double t;
  Color _color(Color Function(ThemePalette) select) =>
      Color.lerp(select(from), select(to), t)!;

  @override
  Color get background => _color((p) => p.background);
  @override
  Color get surface => _color((p) => p.surface);
  @override
  Color get surfaceRaised => _color((p) => p.surfaceRaised);
  @override
  Color get surfaceField => _color((p) => p.surfaceField);
  @override
  Color get controlOutline => _color((p) => p.controlOutline);
  @override
  Color get text => _color((p) => p.text);
  @override
  Color get mutedText => _color((p) => p.mutedText);
  @override
  Color get primary => _color((p) => p.primary);
  @override
  Color get primaryDark => _color((p) => p.primaryDark);
  @override
  Color get primaryFill => _color((p) => p.primaryFill);
  @override
  Color get onPrimaryAction => _color((p) => p.onPrimaryAction);
  @override
  Color get primaryHover => _color((p) => p.primaryHover);
  @override
  Color get primaryPressed => _color((p) => p.primaryPressed);
  @override
  Color get interactiveHover => _color((p) => p.interactiveHover);
  @override
  Color get interactivePressed => _color((p) => p.interactivePressed);
  @override
  Color get interactiveAccent => _color((p) => p.interactiveAccent);
  @override
  Color get disabledFill => _color((p) => p.disabledFill);
  @override
  Color get disabledInk => _color((p) => p.disabledInk);
  @override
  Color get primaryLight => _color((p) => p.primaryLight);
  @override
  Color get secondary => _color((p) => p.secondary);
  @override
  Color get accent => _color((p) => p.accent);
  @override
  Color get coral => _color((p) => p.coral);
  @override
  Color get coralLight => _color((p) => p.coralLight);
  @override
  Color get outline => _color((p) => p.outline);
  @override
  Color get mint => _color((p) => p.mint);
  @override
  Color get sky => _color((p) => p.sky);
  @override
  Color get sunshine => _color((p) => p.sunshine);
  @override
  Color get coralSoft => _color((p) => p.coralSoft);
  @override
  Color get coralDark => _color((p) => p.coralDark);
  @override
  Color get success => _color((p) => p.success);
  @override
  Color get error => _color((p) => p.error);
  @override
  Color get warning => _color((p) => p.warning);
  @override
  Color get onAccent => _color((p) => p.onAccent);
  @override
  Color get brandBackdrop => _color((p) => p.brandBackdrop);
  @override
  Color get illustrationBackdrop => _color((p) => p.illustrationBackdrop);
  @override
  Color resolve(Color color) =>
      Color.lerp(from.resolve(color), to.resolve(color), t)!;
  @override
  Color fill(Color color) => Color.lerp(from.fill(color), to.fill(color), t)!;
  @override
  Color stroke(Color color) =>
      Color.lerp(from.stroke(color), to.stroke(color), t)!;
  @override
  Color actionFill(Color color) =>
      Color.lerp(from.actionFill(color), to.actionFill(color), t)!;
}
