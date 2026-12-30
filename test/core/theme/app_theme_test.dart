import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_runner/core/theme/app_colors.dart';
import 'package:smart_runner/core/theme/app_theme.dart';
import 'package:smart_runner/core/theme/status_tones.dart';

double contrastRatio(Color a, Color b) {
  final l1 = a.computeLuminance();
  final l2 = b.computeLuminance();
  final lighter = l1 > l2 ? l1 : l2;
  final darker = l1 > l2 ? l2 : l1;
  return (lighter + 0.05) / (darker + 0.05);
}

void main() {
  test(
    'light and dark themes are Material 3 with their own brightness and token colors',
    () {
      final light = AppTheme.light();
      final dark = AppTheme.dark();

      expect(light.useMaterial3, isTrue);
      expect(dark.useMaterial3, isTrue);
      expect(light.brightness, Brightness.light);
      expect(dark.brightness, Brightness.dark);
      expect(light.colorScheme.surface, AppColors.surfaceLight);
      expect(dark.colorScheme.surface, AppColors.surfaceDark);
      expect(light.scaffoldBackgroundColor, AppColors.canvasLight);
      expect(dark.scaffoldBackgroundColor, AppColors.canvasDark);
      expect(light.colorScheme.primary, AppColors.primaryLight);
      expect(dark.colorScheme.primary, AppColors.primaryDark);
    },
  );

  test('typography overrides come from tokens and title weights are 700', () {
    for (final theme in [AppTheme.light(), AppTheme.dark()]) {
      expect(theme.textTheme.titleLarge?.fontWeight, FontWeight.w700);
      expect(theme.textTheme.titleMedium?.fontWeight, FontWeight.w700);
    }
  });

  test('StatusTones are registered in both themes', () {
    final light = AppTheme.light();
    final dark = AppTheme.dark();

    final lightTones = light.extension<StatusTones>();
    final darkTones = dark.extension<StatusTones>();

    expect(lightTones, isNotNull);
    expect(darkTones, isNotNull);
  });

  test(
    'StatusTones have at least 4.5:1 contrast ratio for each tone in light and dark',
    () {
      for (final tones in [StatusTones.light, StatusTones.dark]) {
        for (final tone in [
          tones.info,
          tones.success,
          tones.warning,
          tones.danger,
          tones.neutral,
        ]) {
          final ratio = contrastRatio(tone.text, tone.fill);
          expect(
            ratio,
            greaterThanOrEqualTo(4.5),
            reason:
                'Contrast ratio $ratio between ${tone.text} and ${tone.fill} should be >= 4.5',
          );
        }
      }
    },
  );

  testWidgets('StatusTones.of falls back by brightness when not registered', (
    tester,
  ) async {
    late StatusTones lightResult;
    late StatusTones darkResult;

    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Theme(
          data: ThemeData(brightness: Brightness.light),
          child: Builder(
            builder: (context) {
              lightResult = StatusTones.of(context);
              return const SizedBox();
            },
          ),
        ),
      ),
    );

    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Theme(
          data: ThemeData(brightness: Brightness.dark),
          child: Builder(
            builder: (context) {
              darkResult = StatusTones.of(context);
              return const SizedBox();
            },
          ),
        ),
      ),
    );

    expect(lightResult.info.text, StatusTones.light.info.text);
    expect(darkResult.info.text, StatusTones.dark.info.text);
  });
}
