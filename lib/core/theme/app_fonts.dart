/// Bundled and platform font families used by the app.
///
/// Arabic uses the bundled Tajawal family (declared in `pubspec.yaml` under
/// `assets/fonts`). Other languages keep the platform default font.
abstract final class AppFonts {
  /// Family name declared for the bundled Tajawal font files.
  static const String tajawal = 'Tajawal';

  /// Language code for which [tajawal] is applied across the whole app.
  static const String arabicLanguageCode = 'ar';

  /// Returns the bundled font family for [languageCode], or `null` to keep the
  /// platform default font.
  static String? familyForLanguage(String? languageCode) =>
      languageCode == arabicLanguageCode ? tajawal : null;
}
