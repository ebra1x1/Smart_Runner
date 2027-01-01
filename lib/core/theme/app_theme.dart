import 'package:material_ui/material_ui.dart';
import 'package:smart_runner/core/theme/app_colors.dart';
import 'package:smart_runner/core/theme/app_fonts.dart';
import 'package:smart_runner/core/theme/app_spacing.dart';
import 'package:smart_runner/core/theme/app_text_styles.dart';
import 'package:smart_runner/core/theme/status_tones.dart';

abstract final class AppTheme {
  /// Builds the light theme. When [languageCode] is Arabic the bundled Tajawal
  /// font is applied to the whole theme; otherwise the platform font is kept.
  static ThemeData light({String? languageCode}) =>
      _build(Brightness.light, languageCode: languageCode);

  /// Builds the dark theme. See [light] for [languageCode] behavior.
  static ThemeData dark({String? languageCode}) =>
      _build(Brightness.dark, languageCode: languageCode);

  static ThemeData _build(Brightness brightness, {String? languageCode}) {
    final isDark = brightness == Brightness.dark;
    final fontFamily = AppFonts.familyForLanguage(languageCode);
    final textTheme = AppTextStyles.textThemeFor(languageCode);

    final baseScheme = ColorScheme.fromSeed(
      seedColor: AppColors.seed,
      brightness: brightness,
    );

    final colorScheme = baseScheme.copyWith(
      surface: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
      onSurface: isDark ? AppColors.inkDark : AppColors.inkLight,
      onSurfaceVariant: isDark ? AppColors.mutedDark : AppColors.mutedLight,
      outlineVariant: isDark ? AppColors.outlineDark : AppColors.outlineLight,
      primary: isDark ? AppColors.primaryDark : AppColors.primaryLight,
      onPrimary: isDark ? AppColors.onPrimaryDark : AppColors.onPrimaryLight,
      primaryContainer: isDark
          ? AppColors.primaryContainerDark
          : AppColors.primaryContainerLight,
      onPrimaryContainer: isDark
          ? AppColors.onPrimaryContainerDark
          : AppColors.onPrimaryContainerLight,
    );

    final canvas = isDark ? AppColors.canvasDark : AppColors.canvasLight;
    final surface = colorScheme.surface;
    final statusTones = isDark ? StatusTones.dark : StatusTones.light;

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      fontFamily: fontFamily,
      textTheme: textTheme,
      scaffoldBackgroundColor: canvas,
      extensions: [statusTones],
      appBarTheme: AppBarTheme(
        centerTitle: false,
        backgroundColor: surface,
        foregroundColor: colorScheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radiusCard),
        ),
        margin: EdgeInsets.zero,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppSpacing.radiusSheet),
          ),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
      ),
      navigationRailTheme: NavigationRailThemeData(backgroundColor: surface),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radiusInput),
          borderSide: BorderSide(color: colorScheme.outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radiusInput),
          borderSide: BorderSide(color: colorScheme.outlineVariant),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.md12,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          minimumSize: const Size(0, 52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppSpacing.radiusButton),
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppSpacing.radiusButton),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppSpacing.radiusButton),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(0, 48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppSpacing.radiusButton),
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radiusChip),
        ),
        backgroundColor: colorScheme.surfaceContainerHighest,
        selectedColor: colorScheme.primaryContainer,
        // Without this, material_ui resolves the disabled fill to null and
        // paints no background at all (M3 spec: onSurface at 12%).
        disabledColor: colorScheme.onSurface.withValues(alpha: 0.12),
        checkmarkColor: colorScheme.onPrimaryContainer,
        labelStyle:
            (textTheme.labelMedium ??
                    const TextStyle(fontSize: 12, fontWeight: FontWeight.w600))
                .copyWith(
                  color: WidgetStateColor.resolveWith((states) {
                    if (states.contains(WidgetState.disabled)) {
                      return colorScheme.onSurface.withValues(alpha: 0.38);
                    }
                    if (states.contains(WidgetState.selected)) {
                      return colorScheme.onPrimaryContainer;
                    }
                    return colorScheme.onSurface;
                  }),
                ),
      ),
    );
  }
}
