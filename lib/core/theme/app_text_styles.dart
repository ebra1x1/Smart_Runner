import 'package:material_ui/material_ui.dart';
import 'package:smart_runner/core/theme/app_fonts.dart';

/// Typography overrides according to tokens.md.
/// No height or letterSpacing overrides. Arabic uses the bundled Tajawal
/// family; other languages keep the platform default font.
abstract final class AppTextStyles {
  /// Base text theme with sizes and weights only (platform font).
  static const TextTheme textTheme = TextTheme(
    titleLarge: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
    titleMedium: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
    bodyLarge: TextStyle(fontSize: 16, fontWeight: FontWeight.w400),
    bodyMedium: TextStyle(fontSize: 14, fontWeight: FontWeight.w400),
    labelLarge: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
    labelMedium: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
  );

  /// Returns the text theme for [languageCode], applying the bundled Arabic
  /// font family when the active language is Arabic.
  static TextTheme textThemeFor(String? languageCode) {
    final fontFamily = AppFonts.familyForLanguage(languageCode);
    if (fontFamily == null) return textTheme;
    return textTheme.apply(fontFamily: fontFamily);
  }
}
