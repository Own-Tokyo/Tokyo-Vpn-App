import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:hiddify/core/theme/app_theme_mode.dart';
import 'package:hiddify/core/theme/theme_extensions.dart';
import 'package:hiddify/gen/fonts.gen.dart';
import 'package:material_ui/material_ui.dart';

class AppTheme {
  AppTheme(this.mode, this.fontFamily);
  final AppThemeMode mode;
  final String? fontFamily;

  /// Fonts tried, before the system's, for what a style's own font has no glyph for: the app's font,
  /// so Persian in a text with another font (monospace) is still Shabnam, then the flag font, so a
  /// flag emoji is the same on every platform and Iran's is the lion and sun. Its line box fits in
  /// the app font's: a flag does not make a line taller.
  static const fontFamilyFallback = [FontFamily.hiddify, FontFamily.emoji];

  ThemeData lightTheme(ColorScheme? lightColorScheme) {
    final ColorScheme scheme = ColorScheme.fromSeed(seedColor: const Color(0xFFFF2D6F)).copyWith(
      primary: const Color(0xFFD81B5B),
      secondary: const Color(0xFF3F63E0),
      tertiary: const Color(0xFF8E4FD6),
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      fontFamily: fontFamily,
      fontFamilyFallback: fontFamilyFallback,
      extensions: const <ThemeExtension<dynamic>>{ConnectionButtonTheme.light},
    );
  }

  ThemeData darkTheme(ColorScheme? darkColorScheme) {
    // Tokyo night: near-black violet surfaces with neon rose, blue and sakura accents. The
    // system's Material You colours are not used: the brand look is the same everywhere.
    final ColorScheme scheme = ColorScheme.fromSeed(seedColor: const Color(0xFFFF2D6F), brightness: Brightness.dark)
        .copyWith(
          primary: const Color(0xFFFF4D86),
          onPrimary: const Color(0xFF2A0010),
          primaryContainer: const Color(0xFF4A1230),
          onPrimaryContainer: const Color(0xFFFFD9E4),
          secondary: const Color(0xFF6F8CFF),
          tertiary: const Color(0xFFC58BFF),
          surface: const Color(0xFF0B0716),
          surfaceContainerLowest: const Color(0xFF070410),
          surfaceContainerLow: const Color(0xFF100B1D),
          surfaceContainer: const Color(0xFF150F26),
          surfaceContainerHigh: const Color(0xFF1B1430),
          surfaceContainerHighest: const Color(0xFF221A3A),
        );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: mode.trueBlack ? Colors.black : scheme.surface,
      fontFamily: fontFamily,
      fontFamilyFallback: fontFamilyFallback,
      extensions: const <ThemeExtension<dynamic>>{ConnectionButtonTheme.light},
    );
  }

  CupertinoThemeData cupertinoThemeData(bool sysDark, ColorScheme? lightColorScheme, ColorScheme? darkColorScheme) {
    final bool isDark = switch (mode) {
      AppThemeMode.system => sysDark,
      AppThemeMode.light => false,
      AppThemeMode.dark => true,
      AppThemeMode.black => true,
    };
    final def = CupertinoThemeData(brightness: isDark ? Brightness.dark : Brightness.light);
    // final def = CupertinoThemeData(brightness: Brightness.dark);

    // return def;
    TextStyle withFonts(TextStyle style) =>
        style.copyWith(fontFamily: fontFamily, fontFamilyFallback: fontFamilyFallback);
    final defaultMaterialTheme = isDark ? darkTheme(darkColorScheme) : lightTheme(lightColorScheme);
    return MaterialBasedCupertinoThemeData(
      materialTheme: defaultMaterialTheme.copyWith(
        cupertinoOverrideTheme: def.copyWith(
          textTheme: CupertinoTextThemeData(
            textStyle: withFonts(def.textTheme.textStyle),
            actionTextStyle: withFonts(def.textTheme.actionTextStyle),
            navActionTextStyle: withFonts(def.textTheme.navActionTextStyle),
            navTitleTextStyle: withFonts(def.textTheme.navTitleTextStyle),
            navLargeTitleTextStyle: withFonts(def.textTheme.navLargeTitleTextStyle),
            pickerTextStyle: withFonts(def.textTheme.pickerTextStyle),
            dateTimePickerTextStyle: withFonts(def.textTheme.dateTimePickerTextStyle),
            tabLabelTextStyle: withFonts(def.textTheme.tabLabelTextStyle),
          ).copyWith(),
          barBackgroundColor: def.barBackgroundColor,
          scaffoldBackgroundColor: def.scaffoldBackgroundColor,
        ),
      ),
    );
  }
}
