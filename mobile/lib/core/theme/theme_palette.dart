import 'package:flutter/material.dart';

import 'app_tokens.dart';

@immutable
class ThemePalette extends ThemeExtension<ThemePalette> {
  const ThemePalette({this.dark = false, this.teacher = false});
  final bool dark, teacher;
  static ThemePalette of(BuildContext context) =>
      Theme.of(context).extension<ThemePalette>() ?? const ThemePalette();
  Color get background => dark
      ? Color(teacher ? 0xFF141C28 : 0xFF141C26)
      : teacher
      ? const Color(0xFFF5F8FC)
      : AppTokens.background;
  Color get surface =>
      dark ? Color(teacher ? 0xFF202C3B : 0xFF202C37) : AppTokens.surface;
  Color get surfaceRaised =>
      dark ? Color(teacher ? 0xFF2A3A4D : 0xFF283642) : surface;
  Color get surfaceField =>
      dark ? Color(teacher ? 0xFF192637 : 0xFF18232D) : surface;
  Color get controlOutline =>
      dark ? Color(teacher ? 0xFF74899D : 0xFF71848A) : outline;
  Color get text =>
      dark ? Color(teacher ? 0xFFE8EDF2 : 0xFFE7EDE9) : AppTokens.text;
  Color get mutedText =>
      dark ? Color(teacher ? 0xFFABBBCB : 0xFFA1B1B6) : AppTokens.mutedText;
  Color get featuredSurface => Color(teacher ? 0xFF243F59 : 0xFF21463F);
  Color get featuredHeading => Color(teacher ? 0xFFE8EDF2 : 0xFFE7EDE9);
  Color get featuredCopy => Color(teacher ? 0xFFBDCDDD : 0xFFB8D0C6);
  Color get exerciseAudioSurface =>
      dark ? const Color(0xFF174E49) : const Color(0xFF176F63);
  Color get featuredGold => const Color(0xFFD8BC80);
  Color get featuredAction => Color(teacher ? 0xFFADC8E1 : 0xFFA1C4B2);
  Color get featuredActionInk => Color(teacher ? 0xFF15253A : 0xFF142D24);
  Color get primary => dark
      ? Color(teacher ? 0xFF8FAFCF : 0xFF75A895)
      : teacher
      ? const Color(0xFF315F8F)
      : AppTokens.primary;
  Color get primaryDark => dark ? text : AppTokens.primaryDark;
  Color get primaryFill => dark ? primary : fill(primary);
  Color get onPrimaryAction =>
      dark ? Color(teacher ? 0xFF15253A : 0xFF10251E) : surface;
  Color get primaryHover =>
      dark ? Color(teacher ? 0xFFA3BEDA : 0xFF88B6A3) : primaryFill;
  Color get primaryPressed =>
      dark ? Color(teacher ? 0xFF7E9EBF : 0xFF649781) : primaryFill;
  Color get interactiveHover =>
      dark ? Color(teacher ? 0xFF32455A : 0xFF30424B) : surface;
  Color get interactivePressed =>
      dark ? Color(teacher ? 0xFF293C50 : 0xFF263841) : surface;
  Color get interactiveAccent =>
      dark ? Color(teacher ? 0xFFB3CCE4 : 0xFFACCCB8) : primary;
  Color get disabledFill =>
      dark ? Color(teacher ? 0xFF273545 : 0xFF26343E) : surface;
  Color get disabledInk =>
      dark ? Color(teacher ? 0xFF9DABBB : 0xFF9AA8AB) : mutedText;
  Color get primaryLight => resolve(AppTokens.primaryLight);
  Color get secondary => resolve(AppTokens.secondary);
  Color get accent => resolve(AppTokens.accent);
  Color get coral => resolve(AppTokens.coral);
  Color get coralLight => resolve(AppTokens.coralLight);
  Color get outline =>
      dark ? Color(teacher ? 0xFF3A4C60 : 0xFF33434D) : AppTokens.outline;
  Color get mint =>
      dark ? Color(teacher ? 0xFF2A3C50 : 0xFF213830) : AppTokens.mint;
  Color get sky =>
      dark ? Color(teacher ? 0xFF2A3A4D : 0xFF283642) : AppTokens.sky;
  Color get sunshine => dark ? const Color(0xFF3C3527) : AppTokens.sunshine;
  Color get coralSoft => dark ? const Color(0xFF412C31) : AppTokens.coralSoft;
  Color get coralDark => resolve(AppTokens.coralDark);
  Color get success => dark ? const Color(0xFF98C5A2) : AppTokens.success;
  Color get error => resolve(AppTokens.error);
  Color get warning => resolve(AppTokens.warning);
  Color get onAccent => dark ? text : surface;
  Color get brandBackdrop => Colors.transparent;
  Color get illustrationBackdrop => dark ? surfaceRaised : Colors.transparent;
  Color shadow(Color color) =>
      dark ? const Color(0xFF0B141A).withValues(alpha: color.a) : color;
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
    if (color == background ||
        color == surface ||
        color == surfaceRaised ||
        color == surfaceField ||
        color == mint ||
        color == sky) {
      return color;
    }
    final rgb = color.toARGB32() & 0xffffff;
    final legacySurface = switch (rgb) {
      0x0f172a || 0x111827 => background,
      0x1e293b || 0x1b2430 => surface,
      0x26364a || 0x243140 || 0x293c46 || 0x2a3b51 => mint,
      0x283b52 => sky,
      _ => null,
    };
    if (legacySurface != null) return legacySurface.withValues(alpha: color.a);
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
      result = mint;
    } else if (hsl.saturation > .2 && l < .84 && (h < 25 || h > 330)) {
      result = const Color(0xFF5C3034);
    } else if (hsl.saturation > .2 && l < .84 && h > 25 && h <= 70) {
      result = const Color(0xFF614A26);
    } else if (l < .4 || color == primary || color == text) {
      result = Color(
        h > 70 && h < 280 || color == text
            ? (teacher ? 0xFF2A3C50 : 0xFF213830)
            : h > 25 && h <= 70
            ? 0xFF614A26
            : hsl.saturation > .2
            ? 0xFF5C3034
            : background.toARGB32(),
      );
    } else if (l > .78) {
      result = Color(
        h > 70 && h < 190
            ? (teacher ? 0xFF2A3C50 : 0xFF213830)
            : h >= 190 && h < 280
            ? (teacher ? 0xFF2A3A4D : 0xFF283642)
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
    if (color == primary ||
        color == text ||
        color == mutedText ||
        color == background ||
        color == surface ||
        color == surfaceRaised ||
        color == outline ||
        color == mint ||
        color == sky) {
      return color;
    }
    final value = color.toARGB32() & 0xffffff;
    final legacy = switch (value) {
      0x0f172a || 0x111827 => background,
      0x1e293b || 0x1b2430 => surface,
      0x26364a || 0x243140 || 0x293c46 || 0x2a3b51 => mint,
      0x283b52 => sky,
      0xf8fafc || 0xf3f4f6 => text,
      0xcbd5e1 || 0xc7d2da => mutedText,
      0x7ba9e0 || 0x7cc6b6 => primary,
      0x334155 => outline,
      _ => null,
    };
    if (legacy != null) return legacy.withValues(alpha: color.a);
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
