import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:smart_runner/core/localization/generated/app_localizations.dart';
import 'package:smart_runner/core/localization/locale_resolution.dart';

void main() {
  test('supports exactly Arabic and English', () {
    expect(
      AppLocalizations.supportedLocales,
      unorderedEquals(const [Locale('ar'), Locale('en')]),
    );
  });

  test('both languages load and are actually translated', () async {
    final ar = await AppLocalizations.delegate.load(const Locale('ar'));
    final en = await AppLocalizations.delegate.load(const Locale('en'));

    expect(ar.localeName, 'ar');
    expect(en.localeName, 'en');
    expect(ar.appTitle, isNotEmpty);
    expect(ar.navToday, isNot(en.navToday));
    expect(ar.navCards, isNot(en.navCards));
    expect(ar.navFollowUps, isNot(en.navFollowUps));
    expect(ar.titleSettings, isNot(en.titleSettings));
    expect(ar.errorStartup, isNot(en.errorStartup));
    expect(en.importTotalRows, 'Total cards');
    expect(en.importIncludedRows, 'Your cards');
    expect(ar.importTotalRows, 'إجمالي الكروت');
    expect(ar.importIncludedRows, 'كروتك');
    expect(en.importSheetsTitle, 'Sheets to import');
    expect(ar.importSheetsTitle, 'الشيتات المراد استيرادها');
    expect(
      en.importSheetMissingRequired,
      'The ZIP5 and RUNNER columns must be mapped in this sheet, or deselect it.',
    );
    expect(
      ar.importSheetMissingRequired,
      'يجب ربط عمودي ZIP5 و RUNNER في هذا الشيت، أو ألغِ اختياره.',
    );
    expect(
      en.importSheetDuplicateNote,
      'Duplicate ZIP5 values use the first occurrence in selected-sheet and row order; later occurrences are ignored and cannot create or update cards.',
    );
    expect(
      ar.importSheetDuplicateNote,
      'تستخدم قيم ZIP5 المكررة أول ظهور حسب ترتيب الأوراق المحددة وترتيب الصفوف؛ يتم تجاهل الحالات اللاحقة ولا يجوز لها إنشاء بطاقات أو تحديثها.',
    );
  });

  test('the delegate rejects unsupported languages', () {
    expect(AppLocalizations.delegate.isSupported(const Locale('fr')), isFalse);
  });

  group('resolveSupportedLocale', () {
    const supported = AppLocalizations.supportedLocales;

    test('matches the device language and ignores the country', () {
      expect(
        resolveSupportedLocale(const Locale('ar', 'EG'), supported),
        const Locale('ar'),
      );
      expect(
        resolveSupportedLocale(const Locale('en', 'GB'), supported),
        const Locale('en'),
      );
    });

    test('falls back to Arabic for unsupported or missing locales', () {
      expect(
        resolveSupportedLocale(const Locale('fr'), supported),
        const Locale('ar'),
      );
      expect(resolveSupportedLocale(null, supported), const Locale('ar'));
    });
  });
}
