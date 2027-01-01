// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get appTitle => 'مساعد الموزع';

  @override
  String get navToday => 'اليوم';

  @override
  String get navCards => 'الكروت';

  @override
  String get navFollowUps => 'المتابعات';

  @override
  String get titleRoute => 'خط السير';

  @override
  String get titleClosing => 'التقفيل';

  @override
  String get titleExcelImport => 'استيراد ملف الإكسيل';

  @override
  String get titleSettings => 'الإعدادات';

  @override
  String get menuMore => 'المزيد';

  @override
  String get placeholderBadge => 'صفحة مؤقتة';

  @override
  String get placeholderDescription =>
      'هذا القسم لم يُبنَ بعد، وسيتم تنفيذه في مرحلة لاحقة.';

  @override
  String get settingsLanguage => 'اللغة';

  @override
  String get languageArabic => 'العربية';

  @override
  String get languageEnglish => 'English';

  @override
  String get optionSystem => 'النظام';

  @override
  String get settingsTheme => 'المظهر';

  @override
  String get themeLight => 'فاتح';

  @override
  String get themeDark => 'داكن';

  @override
  String get settingsNote =>
      'هذه الاختيارات تسري حتى إغلاق التطبيق، وسيُضاف حفظها مع قاعدة البيانات المحلية.';

  @override
  String get settingsDistributor => 'الموزع';

  @override
  String get distributorCode => 'كود الموزع';

  @override
  String get distributorCodeHint => 'أدخل كود الموزع الثابت';

  @override
  String get distributorNotConfigured => 'كود الموزع غير مضبوط';

  @override
  String get distributorCodeSaved => 'تم حفظ كود الموزع';

  @override
  String get distributorCodeInvalid => 'أدخل كود موزع صالحًا';

  @override
  String get distributorCodeRequired =>
      'اضبط كود الموزع من الإعدادات قبل الاستيراد';

  @override
  String get save => 'حفظ';

  @override
  String get notFoundTitle => 'الصفحة غير موجودة';

  @override
  String get notFoundAction => 'العودة إلى اليوم';

  @override
  String get errorStartup =>
      'تعذّر تشغيل التطبيق. من فضلك أغلقه ثم افتحه مرة أخرى.';

  @override
  String get errorUnexpected => 'حدث خطأ غير متوقع. حاول مرة أخرى.';

  @override
  String get importUnexpectedError =>
      'تعذّر إكمال استيراد ملف Excel. حاول مرة أخرى.';

  @override
  String get importSelectFile => 'اختيار ملف إكسيل';

  @override
  String get importProcessingReading => 'جارٍ قراءة ملف الإكسيل...';

  @override
  String get importProcessingParsing =>
      'جارٍ تحليل المصنف والتحقق من البيانات...';

  @override
  String get importProcessingSaving => 'جارٍ حفظ عملية الاستيراد...';

  @override
  String get importFile => 'الملف';

  @override
  String get importSheet => 'ورقة العمل';

  @override
  String get importCurrentRunner => 'الموزع الحالي';

  @override
  String get importNotConfigured => 'غير مضبوط';

  @override
  String get importConfirmRunner => 'تأكيد الموزع';

  @override
  String get importTotalRows => 'إجمالي الكروت';

  @override
  String get importIncludedRows => 'كروتك';

  @override
  String get importIdentifiableCards => 'الكروت التي أمكن تحديدها';

  @override
  String get importZeroIdentifiableCards =>
      'لم يتم العثور على كروت محددة لهذا الموزع ضمن نطاق الاستيراد المختار. تم حظر الاستيراد.';

  @override
  String get importInvalidRows => 'صفوف غير صالحة';

  @override
  String get importSheetsTitle => 'الشيتات المراد استيرادها';

  @override
  String get importSheetMissingRequired =>
      'يجب ربط عمودي ZIP5 و RUNNER في هذا الشيت، أو ألغِ اختياره.';

  @override
  String get importSheetDuplicateNote =>
      'تستخدم قيم ZIP5 المكررة أول ظهور حسب ترتيب الأوراق المحددة وترتيب الصفوف؛ يتم تجاهل الحالات اللاحقة ولا يجوز لها إنشاء بطاقات أو تحديثها.';

  @override
  String get importDuplicateRows => 'السجلات المكررة';

  @override
  String get importHeaderMapping => 'ربط الأعمدة';

  @override
  String get importHeaderRow => 'صف العناوين';

  @override
  String get importHeaderManual => 'تم اختيار صف العناوين يدويًا';

  @override
  String get importHeaderApply => 'تطبيق';

  @override
  String get importHeaderApplyFailed =>
      'تعذّر تطبيق صف العناوين. تم الإبقاء على الصف السابق الصالح.';

  @override
  String get importHeaderMappingReset =>
      'تغيير صف العناوين سيزيل ربط الأعمدة اليدوي لهذا الشيت.';

  @override
  String get importHeaderDetected => 'تم اكتشاف صف العناوين تلقائيًا';

  @override
  String get importHeaderFallback =>
      'تعذّر اكتشاف صف العناوين بثقة؛ يرجى اختياره';

  @override
  String get importHeaderRowInvalid => 'أدخل رقم صف إكسيل رقميًا';

  @override
  String get importHeaderRowOutOfRange => 'صف العناوين خارج نطاق هذا الشيت';

  @override
  String get importValidationDetails => 'تفاصيل التحقق';

  @override
  String importIssueMissingInvalidZip5(int count) {
    return '$count صفوف بها ZIP5 مفقود أو غير صالح.';
  }

  @override
  String importIssueMissingInvalidRunner(int count) {
    return '$count صفوف بها كود موزع مفقود أو غير صالح.';
  }

  @override
  String importIssueInvalidDate(int count) {
    return '$count صفوف بها تواريخ غير صالحة.';
  }

  @override
  String importIssueDuplicate(int count) {
    return 'تم اكتشاف $count سجلات مكررة.';
  }

  @override
  String importIssueGeneric(int count) {
    return '$count صفوف بها مشاكل تحقق.';
  }

  @override
  String get importBlockingError => 'خطأ مانع للاستيراد';

  @override
  String get importWarning => 'تحذير';

  @override
  String get importValidationRow => 'صف الإكسيل';

  @override
  String get importValidationColumn => 'العمود المصدر';

  @override
  String get importValidationValue => 'القيمة الأصلية';

  @override
  String get importValidationReason => 'السبب';

  @override
  String get importUnknown => 'غير معروف';

  @override
  String get importConfirmInvalidRows => 'استبعاد الصفوف غير الصالحة والمتابعة';

  @override
  String get snapshotDateTitle => 'تاريخ استخراج اللقطة';

  @override
  String get snapshotDateSelect => 'اختيار تاريخ الاستخراج';

  @override
  String snapshotDateSelected(String date) {
    return 'تاريخ اللقطة المحدد: $date';
  }

  @override
  String get futureSnapshotDateError =>
      'لا يمكن أن يكون تاريخ اللقطة في المستقبل. يرجى اختيار اليوم أو تاريخًا سابقًا.';

  @override
  String get olderSnapshotTitle => 'تاريخ لقطة أقدم';

  @override
  String olderSnapshotMessage(String selected, String previous) {
    return 'تاريخ اللقطة المحدد: $selected\nتاريخ آخر لقطة ناجحة: $previous\nقد يؤثر استيراد لقطة أقدم على مطابقة أحدث ملف.';
  }

  @override
  String get olderSnapshotCancel => 'إلغاء بأمان';

  @override
  String get olderSnapshotContinue => 'المتابعة باللقطة الأقدم';

  @override
  String get removedCardRestorationTitle => 'بطاقات محذوفة سابقاً';

  @override
  String get removedCardRestorationMessage =>
      'هذه البطاقة كانت بحالة محذوفة وظهرت مرة أخرى في اللقطة المحددة. التأكيد يغير الحيازة المحلية إلى تحت الحيازة ويسجل تاريخاً محلياً. الرفض يبقيها محذوفة.';

  @override
  String get removedCardRestorationLocalOnly =>
      'هذا القرار محلي داخل Smart Runner ولا يغير أي سجل رسمي لدى الشركة أو البنك.';

  @override
  String get removedCardRestorationConfirm => 'تأكيد الاستعادة المحلية';

  @override
  String get removedCardRestorationDecline => 'رفض';

  @override
  String get removedCardRestorationConfirmed => 'القرار: استعادة محلية';

  @override
  String get removedCardRestorationDeclined => 'القرار: الإبقاء محذوفة';

  @override
  String get importCommit => 'استيراد الملف';

  @override
  String get importing => 'جارٍ الاستيراد...';

  @override
  String get importSuccess => 'اكتمل الاستيراد';

  @override
  String get importAnotherFile => 'اختيار ملف آخر';

  @override
  String get importNewCards => 'كروت جديدة';

  @override
  String get importUpdatedCards => 'كروت مُحدَّثة';

  @override
  String get importUnchangedCards => 'كروت دون تغيير';

  @override
  String get cardsSearchHint => 'ابحث بالكود أو الاسم أو البنك';

  @override
  String get cardsSummaryInCustody => 'في العهدة';

  @override
  String get cardsSortNewest => 'الأحدث';

  @override
  String get cardsBankUnspecified => 'غير محدد';

  @override
  String get filterAll => 'الكل';

  @override
  String get custodyInCustody => 'في العهدة';

  @override
  String get custodyRemoved => 'تمت إزالته';

  @override
  String get custodyReturned => 'مرتجع للشركة';

  @override
  String get custodyDelivered => 'تم التسليم';

  @override
  String get destinationCustomer => 'العميل';

  @override
  String get destinationBankBranch => 'فرع البنك';

  @override
  String get cardsMoreFilters => 'فلاتر إضافية';

  @override
  String get cardsResetFilters => 'إعادة ضبط';

  @override
  String get cardsFilterHasFollowUp => 'له متابعة';

  @override
  String get cardsFilterOverdue => 'متأخرة';

  @override
  String get cardsFilterDueToday => 'اليوم';

  @override
  String get cardsFollowUpOverdue => 'متابعة متأخرة';

  @override
  String get cardsFollowUpToday => 'متابعة اليوم';

  @override
  String get cardsFollowUpUpcoming => 'متابعة قادمة';

  @override
  String cardsFollowUpDueDateTime(String date, String time) {
    return '$date · $time';
  }

  @override
  String get cardsEmptyTitle => 'لا توجد كروت بعد';

  @override
  String get cardsEmptyDescription =>
      'استورد ملف الإكسيل اليومي علشان كروتك تظهر هنا.';

  @override
  String get cardsNoResultsTitle => 'لا توجد كروت مطابقة';

  @override
  String get cardsNoResultsDescription =>
      'جرّب بحثًا تانيًا أو أعد ضبط الفلاتر.';

  @override
  String get cardsRetry => 'حاول مرة أخرى';

  @override
  String get cardsManageCustody => 'إدارة العهدة';

  @override
  String get badgeUrgent => 'عاجل';

  @override
  String get cardNoName => 'بدون اسم';

  @override
  String get cardNoAddress => 'بدون عنوان';

  @override
  String get cardImportedStatus => 'الحالة المستوردة';

  @override
  String get originImported => 'مستورد من الإكسيل';

  @override
  String get originManual => 'مضاف يدويًا';

  @override
  String get addressKindCorrected => 'عنوان مصحّح (محلي)';

  @override
  String get addressKindRoute => 'عنوان خط السير (محلي)';

  @override
  String get partyCustomer => 'العميل';

  @override
  String get partySupervisor => 'المشرف';

  @override
  String get valueYes => 'نعم';

  @override
  String get detailsTitle => 'تفاصيل الكارت';

  @override
  String get detailsNotFound => 'الكارت غير موجود';

  @override
  String get detailsCompanySection => 'بيانات الشركة (مستوردة)';

  @override
  String get detailsCompanyNote => 'مأخوذة من ملف الشركة زي ما هي. للعرض فقط.';

  @override
  String get detailsCustodySection => 'العهدة';

  @override
  String get detailsLocalSection => 'بيانات محلية';

  @override
  String get detailsLocalNote =>
      'محفوظة على الجهاز ده فقط، ولا تغيّر سجل الشركة.';

  @override
  String get labelZip5 => 'كود الكارت (ZIP5)';

  @override
  String get labelCustomerName => 'اسم العميل';

  @override
  String get labelIssueText => 'البنك / نوع الكارت';

  @override
  String get labelIssueCode => 'كود نوع الكارت';

  @override
  String get labelIssueType => 'نوع التسليم';

  @override
  String get labelRunner => 'كود الموزع';

  @override
  String get labelCompanyAddress => 'عنوان الشركة';

  @override
  String get labelSorResult => 'SorResult (كما في الملف)';

  @override
  String get labelSorDate => 'آخر نقل عهدة';

  @override
  String get labelCcResult => 'نتيجة الكول سنتر';

  @override
  String get labelCcApp => 'تاريخ آخر حالة من تطبيق الشركة';

  @override
  String get labelReceiving => 'تاريخ الوصول للفرع';

  @override
  String get labelFirstDay => 'اول يوم تحت التسليم';

  @override
  String get labelFinal => 'آخر ميعاد';

  @override
  String get labelFinalGov => 'تاريخ فاينال';

  @override
  String get labelCustodyStatus => 'حالة العهدة';

  @override
  String get labelOrigin => 'المصدر';

  @override
  String get labelDestination => 'وجهة التسليم';

  @override
  String get labelLocalNotes => 'ملاحظات';

  @override
  String get notesHint => 'اكتب ملاحظة عن الكارت';

  @override
  String get notesEmpty => 'لا توجد ملاحظات';

  @override
  String get notesEdit => 'تعديل الملاحظات';

  @override
  String get notesSave => 'حفظ';

  @override
  String get notesCancel => 'إلغاء';

  @override
  String get labelPhone => 'التليفون';

  @override
  String get labelAppointment => 'الموعد';

  @override
  String get labelAppointmentAddress => 'عنوان الموعد';

  @override
  String get appointmentMandatory => 'إجباري';

  @override
  String get appointmentFlexible => 'مرن';

  @override
  String get labelContactAttempts => 'محاولات الاتصال';

  @override
  String get labelDeliveryAttempts => 'محاولات التسليم';

  @override
  String get labelClosing => 'التقفيل';

  @override
  String get closingClosed => 'اتقفل في سيستم الشركة';

  @override
  String get closingNotClosed => 'لم يتقفل بعد';

  @override
  String get labelVoucher => 'الإيصال';

  @override
  String get voucherHandedOver => 'تم تسليمه';

  @override
  String get voucherPending => 'لم يُسلَّم';

  @override
  String get labelReturnReason => 'سبب الإرجاع';

  @override
  String cardFinalDate(String date) {
    return 'آخر ميعاد: $date';
  }

  @override
  String get followUpSection => 'المتابعات';

  @override
  String get followUpPending => 'متابعات معلّقة';

  @override
  String get followUpCompleted => 'مكتملة';

  @override
  String get followUpCreate => 'إنشاء متابعة';

  @override
  String get followUpEdit => 'تعديل';

  @override
  String get followUpDelete => 'حذف';

  @override
  String get followUpDeleteConfirm => 'هل تريد حذف هذه المتابعة نهائيًا؟';

  @override
  String get followUpComplete => 'تحديد كمكتملة';

  @override
  String get followUpCompletedAt => 'اكتملت';

  @override
  String get followUpDueAt => 'موعد الاستحقاق';

  @override
  String get followUpOverdue => 'متأخرة';

  @override
  String get followUpToday => 'اليوم';

  @override
  String get followUpUpcoming => 'قادمة';

  @override
  String get followUpEmpty => 'لا توجد متابعات';

  @override
  String get followUpRetry => 'حاول مرة أخرى';

  @override
  String get followUpSelectCard => 'اختر الكارت';

  @override
  String get followUpDescription => 'وصف المتابعة';

  @override
  String get followUpDate => 'تاريخ الاستحقاق';

  @override
  String get followUpTime => 'وقت الاستحقاق';

  @override
  String get followUpNote => 'ملاحظة';

  @override
  String get followUpSave => 'حفظ';

  @override
  String get followUpSaving => 'جارٍ الحفظ...';

  @override
  String get followUpValidation => 'اختر كارتًا وأدخل الوصف والتاريخ والوقت.';

  @override
  String get contactHistory => 'سجل الاتصالات';

  @override
  String get contactEmpty => 'لا توجد محاولات اتصال';

  @override
  String get contactAdd => 'إضافة محاولة اتصال';

  @override
  String get contactOutcome => 'نتيجة الاتصال';

  @override
  String get contactSave => 'حفظ المحاولة';

  @override
  String get contactSaved => 'تم حفظ محاولة الاتصال';

  @override
  String get contactNoAnswer => 'لا يوجد رد';

  @override
  String get contactPhoneOutOfService => 'التليفون خارج الخدمة';

  @override
  String get contactAddressUnclear => 'العنوان غير واضح';

  @override
  String get contactLocationChanged => 'تم تغيير الموقع';

  @override
  String get contactAlternateNumber => 'رقم بديل';

  @override
  String get contactNewAppointment => 'تم طلب موعد جديد';

  @override
  String get contactChannel => 'قناة التواصل';

  @override
  String get contactChannelUnknown => 'غير معروف';

  @override
  String get contactChannelPhoneCall => 'مكالمة تليفون';

  @override
  String get contactChannelWhatsapp => 'واتساب';

  @override
  String get phoneAdd => 'إضافة تليفون';

  @override
  String get phoneOptional => 'رقم التليفون (اختياري)';

  @override
  String get addressAdd => 'إضافة عنوان محلي';

  @override
  String get addressOptional => 'عنوان محلي جديد (اختياري)';

  @override
  String get appointmentCreate => 'إنشاء موعد';

  @override
  String get appointmentReschedule => 'إعادة جدولة الموعد';

  @override
  String get appointmentSource => 'مصدر الموعد';

  @override
  String get appointmentCustomerPriority =>
      'يوجد موعد للعميل بالفعل ولا يمكن استبداله بموعد مشرف.';

  @override
  String get titleManualCustody => 'تحديث الحيازة يدويًا';

  @override
  String get manualCustodyLocalOnly =>
      'هذا إجراء محلي داخل التطبيق فقط. لا ينقل البطاقة ولا يسلّمها ولا يُرجعها ولا يُغلقها في النظام الرسمي للشركة.';

  @override
  String get manualCustodyActionIn => 'اضافة كارت';

  @override
  String get manualCustodyActionOut => 'تحويل كارت';

  @override
  String get manualCustodyActionRestore => 'استعادة بطاقة مُزالة';

  @override
  String get manualCustodyZipLabel =>
      'رموز ZIP5 (واحد في كل سطر، أو مفصولة بمسافات أو فواصل)';

  @override
  String get manualCustodyZipHint => 'مثال: AB12C';

  @override
  String get manualCustodyStartDate => 'تاريخ بدء الحيازة';

  @override
  String get manualCustodyChangeDate => 'تغيير التاريخ';

  @override
  String get manualCustodyMissingStartDate => 'اختر تاريخ بدء الحيازة.';

  @override
  String get manualCustodyInvalidStartDate =>
      'اختر تاريخ اليوم أو تاريخًا سابقًا لتاريخ بدء الحيازة.';

  @override
  String get manualCustodyEmptyInput => 'أدخل رمز ZIP5 واحدًا على الأقل.';

  @override
  String get manualCustodyInvalidZip5 =>
      'يجب أن يتكون رمز ZIP5 من 5 أحرف أو أرقام فقط.';

  @override
  String get manualCustodyDuplicateZip5 => 'رمز ZIP5 هذا موجود بالفعل محليًا.';

  @override
  String get manualCustodyCustomerNameLabel => 'اسم العميل';

  @override
  String get manualCustodyBankNameLabel => 'اسم البنك';

  @override
  String get manualCustodyCardTypeLabel => 'نوع البطاقة';

  @override
  String get manualCustodyAddNewOption => 'إضافة جديد…';

  @override
  String get manualCustodyAddBankTitle => 'إضافة اسم بنك';

  @override
  String get manualCustodyAddCardTypeTitle => 'إضافة نوع بطاقة';

  @override
  String get manualCustodyLookupNameLabel => 'الاسم';

  @override
  String get manualCustodyEmptyLookupName => 'أدخل اسمًا.';

  @override
  String get manualCustodyDuplicateLookupName => 'هذا الاسم موجود بالفعل.';

  @override
  String get manualCustodyLookupsLoadFailed =>
      'تعذّر تحميل البنوك وأنواع البطاقات المحفوظة.';

  @override
  String get manualCustodyAddressLabel => 'العنوان الأصلي';

  @override
  String get manualCustodyAddressOptional => 'العنوان الأصلي (اختياري)';

  @override
  String manualCustodyPhoneLabel(int index) {
    return 'رقم الهاتف $index';
  }

  @override
  String manualCustodyPhoneOptionalLabel(int index) {
    return 'رقم الهاتف $index (اختياري)';
  }

  @override
  String get manualCustodyRemovePhone => 'حذف رقم الهاتف';

  @override
  String get manualCustodyFirstDayLabel => 'تاريخ الكارت';

  @override
  String get manualCustodySorDateLabel => 'تاريخ الحوازة';

  @override
  String get manualCustodyFinalDateLabel => 'فاينال (اختياري)';

  @override
  String get manualCustodyClearDate => 'مسح التاريخ';

  @override
  String get manualCustodySave => 'حفظ';

  @override
  String get manualCustodyMissingCustomerName => 'أدخل اسم العميل.';

  @override
  String get manualCustodyMissingBankName => 'اختر اسم البنك.';

  @override
  String get manualCustodyMissingCardType => 'اختر نوع البطاقة.';

  @override
  String get manualCustodyMissingDestination => 'اختر جهة التسليم.';

  @override
  String get manualCustodyMissingAddress => 'أدخل عنوان العميل.';

  @override
  String get manualCustodyMissingPhone => 'أدخل رقم هاتف واحد على الأقل.';

  @override
  String get manualCustodyInvalidPhone =>
      'أدخل رقم هاتف محمول (010/011/012/015) أو أرضي مصري .';

  @override
  String get manualCustodyTooManyPhones => 'يمكنك إضافة 3 أرقام هاتف كحد أقصى.';

  @override
  String get manualCustodyCustomerNameTooLong => 'الاسم طويل جداً.';

  @override
  String get manualCustodyAddressTooLong => 'العنوان طويل جداً.';

  @override
  String get manualCustodyLookupNameTooLong => 'يجب ألا يتجاوز الاسم 50 حرفًا.';

  @override
  String get manualCustodyTooManyZipCodes => 'أدخل 500 رمز ZIP5 كحد أقصى.';

  @override
  String get manualCustodyMissingFirstDay => 'اختر تاريخ الكارت.';

  @override
  String get manualCustodyFutureFirstDay =>
      'لا يمكن أن يكون تاريخ الكارت في المستقبل.';

  @override
  String get manualCustodySorDateBeforeFirstDay =>
      'يجب أن يكون تاريخ الحوازة في يوم تاريخ الكارت أو بعده.';

  @override
  String get manualCustodyMissingRunnerCode =>
      'اضبط كود الموزع من الإعدادات قبل إضافة بطاقة يدويًا.';

  @override
  String get manualCustodyMissingRunnerCodeOut =>
      'اضبط كود الموزع من الإعدادات قبل إزالة بطاقة محليًا.';

  @override
  String get manualCustodyReceivingCodeLabel => 'كود الموزع المستلم';

  @override
  String get manualCustodyReceivingCodeHint => 'اختر من X01 إلى X66';

  @override
  String get manualCustodyMissingReceivingCode => 'اختر كود الموزع المستلم.';

  @override
  String get manualCustodyInvalidReceivingCode =>
      'يجب أن يكون كود الاستلام من X01 إلى X66.';

  @override
  String get manualCustodyOwnReceivingCode =>
      'لا يمكنك التحويل إلى كود الموزع الخاص بك.';

  @override
  String get manualCustodyOutSearchLabel =>
      'ابحث في البطاقات الموجودة في الحيازة';

  @override
  String get manualCustodyOutSearchHint => 'اكتب رمز ZIP5 أو جزءًا منه';

  @override
  String get manualCustodyOutSearchEmpty =>
      'لا توجد بطاقات في الحيازة النشطة تطابق هذا البحث.';

  @override
  String get manualCustodyRestoreSearchLabel => 'ابحث في البطاقات المحذوفة';

  @override
  String get manualCustodyRestoreSearchHint => 'اكتب رمز ZIP5 أو جزءًا منه';

  @override
  String get manualCustodyRestoreSearchEmpty =>
      'لا توجد بطاقات محذوفة تطابق هذا البحث.';

  @override
  String get manualCustodyOutSearchFailed =>
      'تعذّر البحث في البطاقات. حاول مرة أخرى.';

  @override
  String get manualCustodyOutSearchRetry => 'إعادة المحاولة';

  @override
  String manualCustodyOutSelectedTitle(int count) {
    return 'البطاقات المحددة: $count';
  }

  @override
  String get manualCustodyRemoveSelectedZip => 'إزالة البطاقة المحددة';

  @override
  String get manualCustodyOutSelectionLimitReached =>
      'يمكن اختيار 500 بطاقة كحد أقصى. أزل بطاقة محددة قبل إضافة أخرى.';

  @override
  String manualCustodyReceivingCodeValue(String code) {
    return 'كود الموزع المستلم: $code';
  }

  @override
  String get manualCustodyUnderDeliveryLocal => 'تحت التسليم (محلي)';

  @override
  String get manualCustodyReview => 'مراجعة';

  @override
  String get manualCustodyReviewTitle => 'مراجعة تغييرات الحيازة اليدوية';

  @override
  String manualCustodyEligibleCount(int count) {
    return 'البطاقات التي ستُحدَّث: $count';
  }

  @override
  String manualCustodySkippedCount(int count) {
    return 'المتجاهلة: $count';
  }

  @override
  String manualCustodyInvalidCount(int count) {
    return 'رموز غير صالحة: $count';
  }

  @override
  String get manualCustodyConfirmTitle => 'تطبيق تغييرات الحيازة اليدوية؟';

  @override
  String manualCustodyConfirmMessage(int count) {
    return 'سيتم تغيير الحيازة المحلية لـ $count بطاقة. لا يُعد هذا إتمامًا لأي عملية رسمية في الشركة أو البنك.';
  }

  @override
  String manualCustodyConfirmOutMessage(int count, String code) {
    return 'سيتم إزالة الحيازة المحلية لـ $count بطاقة وتسجيل كود الموزع المستلم $code محليًا. لا يُعد هذا إتمامًا لتحويل رسمي في الشركة أو البنك.';
  }

  @override
  String get manualCustodyApply => 'تطبيق';

  @override
  String get manualCustodyDone => 'تم';

  @override
  String get manualCustodyResultTitle => 'النتيجة';

  @override
  String manualCustodyAppliedCount(int count) {
    return 'تم التحديث محليًا: $count';
  }

  @override
  String get manualCustodyNoEligible => 'لا توجد بطاقات مؤهلة لهذا الإجراء.';

  @override
  String get manualCustodyFailure =>
      'تعذّر إتمام تحديث الحيازة اليدوي. لم تتغير بيانات الحيازة.';

  @override
  String get manualCustodyStatusCreated => 'ستُضاف كبطاقة يدوية';

  @override
  String get manualCustodyStatusRemoved => 'ستُزال محليًا من الحيازة';

  @override
  String get manualCustodyStatusRestored => 'ستُعاد إلى الحيازة محليًا';

  @override
  String get manualCustodyStatusInvalidZip5 => 'رمز ZIP5 غير صالح';

  @override
  String get manualCustodyStatusDuplicateInInput => 'مكرر في الإدخال';

  @override
  String get manualCustodyStatusAlreadyExists => 'موجودة بالفعل محليًا';

  @override
  String get manualCustodyStatusNotInCustody => 'ليست في الحيازة النشطة';

  @override
  String get manualCustodyStatusNotRemoved => 'ليست بحالة «مُزالة»';

  @override
  String get manualCustodyHasAppointment => 'لديه موعد';

  @override
  String get manualCustodyHasAppointmentHint =>
      'موعد محلي اختياري لهذه البطاقة.';

  @override
  String get manualCustodyAppointmentDateLabel => 'تاريخ الموعد';

  @override
  String get manualCustodyAppointmentAddressHint =>
      'يستخدم الموعد عنوان البطاقة المُدخل أعلاه.';

  @override
  String get manualCustodyMissingAppointmentDate => 'اختر تاريخ الموعد.';

  @override
  String get manualCustodyRestoreOfferTitle =>
      'استعادة البطاقة المُزالة محليًا؟';

  @override
  String get manualCustodyRestoreOfferMessage =>
      'رمز ZIP5 هذا يخص بطاقة أُزيلت محليًا. هل تريد استعادتها إلى الحيازة المحلية؟';

  @override
  String get manualCustodyRestoreOfferLocalOnly =>
      'هذا إجراء محلي داخل تطبيق Smart Runner فقط. ليس إجراءً رسميًا من الشركة أو البنك ولا يغيّر حالة البطاقة في النظام الرسمي للشركة.';

  @override
  String get manualCustodyRestoreOfferConfirm => 'استعادة محليًا';

  @override
  String get manualCustodyRestoreOfferDecline => 'متابعة التعديل';
}
