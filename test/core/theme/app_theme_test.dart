import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_runner/core/theme/app_colors.dart';
import 'package:smart_runner/core/theme/app_fonts.dart';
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

  test(
    'Arabic themes apply Tajawal while other languages keep default font',
    () {
      for (final theme in [
        AppTheme.light(languageCode: 'ar'),
        AppTheme.dark(languageCode: 'ar'),
      ]) {
        expect(theme.textTheme.bodyMedium?.fontFamily, AppFonts.tajawal);
        expect(theme.textTheme.titleLarge?.fontFamily, AppFonts.tajawal);
        expect(theme.textTheme.labelLarge?.fontFamily, AppFonts.tajawal);
        expect(theme.chipTheme.labelStyle?.fontFamily, AppFonts.tajawal);
        expect(theme.textTheme.bodyMedium?.fontSize, 14);
        expect(theme.textTheme.bodyMedium?.fontWeight, FontWeight.w400);
      }
      for (final theme in [AppTheme.light(), AppTheme.dark()]) {
        expect(theme.textTheme.bodyMedium?.fontFamily, isNot(AppFonts.tajawal));
        expect(theme.chipTheme.labelStyle?.fontFamily, isNot(AppFonts.tajawal));
      }
    },
  );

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

  // Reads the effective label color from the RichText rendered under the
  // chip (already resolved from the chipTheme labelStyle) and the rendered
  // fill from the chip's Ink decoration. No fallbacks: both must be non-null
  // so a theme that fails to set them fails this test.
  //
  // MaterialApp.themeAnimationDuration is zero because material_ui's
  // MaterialApp applies the theme through AnimatedTheme; with the default
  // 200 ms a second pump within one test would still render the previous
  // theme's lerped colors.
  Future<({Color labelColor, Color fillColor})> pumpChipAndReadColors(
    WidgetTester tester,
    ThemeData theme, {
    required bool choiceChip,
    required bool selected,
    required bool enabled,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: theme,
        themeAnimationDuration: Duration.zero,
        home: Scaffold(
          body: Center(
            child: choiceChip
                ? ChoiceChip(
                    label: const Text('Filter'),
                    selected: selected,
                    onSelected: enabled ? (_) {} : null,
                  )
                : FilterChip(
                    label: const Text('Filter'),
                    selected: selected,
                    onSelected: enabled ? (_) {} : null,
                  ),
          ),
        ),
      ),
    );
    // A chip element reused across pumps animates its enable/selection
    // colors; settle so the rendered fill reflects the final state.
    await tester.pumpAndSettle();

    final chipFinder = find.byType(choiceChip ? ChoiceChip : FilterChip);
    final resolvedLabelColor = tester
        .widget<RichText>(
          find.descendant(of: chipFinder, matching: find.byType(RichText)),
        )
        .text
        .style
        ?.color;
    expect(
      resolvedLabelColor,
      isNotNull,
      reason: 'chip label color must be resolved',
    );

    final decoration = tester
        .widget<Ink>(
          find.descendant(of: chipFinder, matching: find.byType(Ink)),
        )
        .decoration;
    final resolvedFillColor = (decoration as ShapeDecoration).color;
    expect(
      resolvedFillColor,
      isNotNull,
      reason: 'chip fill color must be resolved',
    );

    return (labelColor: resolvedLabelColor!, fillColor: resolvedFillColor!);
  }

  testWidgets(
    'ChoiceChip and FilterChip label contrast >= 4.5 on rendered fill in light and dark',
    (tester) async {
      for (final brightness in [Brightness.light, Brightness.dark]) {
        final theme = brightness == Brightness.light
            ? AppTheme.light()
            : AppTheme.dark();
        for (final choiceChip in [true, false]) {
          for (final selected in [false, true]) {
            final colors = await pumpChipAndReadColors(
              tester,
              theme,
              choiceChip: choiceChip,
              selected: selected,
              enabled: true,
            );
            final ratio = contrastRatio(colors.labelColor, colors.fillColor);
            expect(
              ratio,
              greaterThanOrEqualTo(4.5),
              reason:
                  '${choiceChip ? 'ChoiceChip' : 'FilterChip'} label contrast '
                  '$ratio (${colors.labelColor} on ${colors.fillColor}) '
                  'for selected=$selected in $brightness should be >= 4.5',
            );
          }
        }
      }
    },
  );

  testWidgets('disabled chips look different from enabled chips', (
    tester,
  ) async {
    for (final brightness in [Brightness.light, Brightness.dark]) {
      final theme = brightness == Brightness.light
          ? AppTheme.light()
          : AppTheme.dark();
      for (final choiceChip in [true, false]) {
        final enabledColors = await pumpChipAndReadColors(
          tester,
          theme,
          choiceChip: choiceChip,
          selected: false,
          enabled: true,
        );
        final disabledColors = await pumpChipAndReadColors(
          tester,
          theme,
          choiceChip: choiceChip,
          selected: false,
          enabled: false,
        );

        expect(
          disabledColors.labelColor,
          isNot(equals(enabledColors.labelColor)),
          reason:
              'disabled label color should differ from enabled in $brightness',
        );
        expect(
          disabledColors.labelColor.a,
          lessThan(1.0),
          reason: 'disabled label color should be muted in $brightness',
        );
        expect(
          disabledColors.fillColor,
          isNot(equals(enabledColors.fillColor)),
          reason:
              'disabled fill color should differ from enabled in $brightness',
        );
      }
    }
  });
}
