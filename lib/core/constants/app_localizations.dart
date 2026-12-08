import 'package:flutter/material.dart';

class AppLocalizations {
  final Locale locale;
  AppLocalizations(this.locale);

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations) ??
        AppLocalizations(const Locale('ar', 'EG'));
  }

  bool get isArabic => locale.languageCode == 'ar';

  String get appName => isArabic ? 'Survey Mate' : 'Survey Mate';
  String get appTagline => isArabic
      ? 'رفيقك الذكي في أعمال المساحة'
      : 'Smart Surveying Tools & Fieldbook';

  // Navigation
  String get navHome => isArabic ? 'الرئيسية' : 'Home';
  String get navCalculators => isArabic ? 'الحاسبات' : 'Calculators';
  String get navProjects => isArabic ? 'المشاريع' : 'Projects';
  String get navSettings => isArabic ? 'الإعدادات' : 'Settings';

  // Home Screen
  String get welcomeTitle =>
      isArabic ? 'مرحباً بك في رفيق المساحة' : 'Welcome to Survey Mate';
  String get welcomeSubtitle => isArabic
      ? 'حاسبات مساحية دقيقة، حساب المناسيب والترافيرس والكميات بدون إنترنت.'
      : 'Precise surveying tools, leveling, traverse, and volume calculations offline.';
  String get fieldReady =>
      isArabic ? 'مستعد للعمل الميداني 100%' : '100% Field Ready';
  String get exploreTools =>
      isArabic ? 'استكشف الأدوات المساحية' : 'Explore Surveying Tools';
  String get quickAccess => isArabic ? 'وصول سريع' : 'Quick Access';
  String get categoriesHeader =>
      isArabic ? 'الأقسام المساحية' : 'Surveying Categories';
  String get viewAll => isArabic ? 'عرض الكل' : 'View All';

  // Categories & Tools
  String get searchHint => isArabic
      ? 'ابحث عن أداة أو حساب مساحي (مثال: منسوب، ترافيرس)...'
      : 'Search tools or calculations (e.g., Level, Traverse)...';
  String get ready => isArabic ? 'جاهز' : 'Ready';
  String get comingSoon => isArabic ? 'قريباً' : 'Coming Soon';

  // Projects
  String get projectsTitle =>
      isArabic ? 'المشاريع والدفتر الميداني' : 'Field Projects & Notebook';
  String get projectsSubtitle => isArabic
      ? 'تخزين النقاط والقراءات محلياً بدون إنترنت'
      : 'Local offline storage for points and readings';
  String get offlineNoticeTitle => isArabic
      ? 'التخزين المحلي الآمن (100% Offline)'
      : 'Secure Offline Storage';
  String get offlineNoticeDesc => isArabic
      ? 'جميع بيانات مشاريعك والنقاط الميدانية تحفظ مباشرة على ذاكرة الجهاز.'
      : 'All your surveying projects and field points are saved locally on device.';
  String get searchProjects =>
      isArabic ? 'ابحث في المشاريع المحفوظة...' : 'Search saved projects...';
  String get activeStatus => isArabic ? 'نشط' : 'Active';
  String get completedStatus => isArabic ? 'مكتمل' : 'Completed';

  // Settings
  String get settingsTitle => isArabic ? 'إعدادات التطبيق' : 'App Settings';
  String get settingsSubtitle => isArabic
      ? 'تفضيلات وحدات الحساب والواجهة والمظهر'
      : 'Units, theme, and session preferences';
  String get languageSection =>
      isArabic ? 'اللغة والواجهة' : 'Language & Interface';
  String get selectLanguage =>
      isArabic ? 'لغة التطبيق (Language)' : 'App Language';
  String get themeSection => isArabic ? 'المظهر والواجهة' : 'Theme & Display';
  String get darkMode => isArabic ? 'الوضع الداكن (Dark Theme)' : 'Dark Theme';
  String get unitsSection =>
      isArabic ? 'وحدات الهندسة المساحية' : 'Surveying Units';
  String get angleUnit => isArabic ? 'وحدة قياس الزوايا:' : 'Angle Unit:';
  String get precisionUnit => isArabic
      ? 'عدد الخانات العشرية للمناسيب:'
      : 'Elevation Decimal Precision:';

  // Actions & Buttons
  String get copySummary =>
      isArabic ? 'نسخ النتائج والجدول' : 'Copy Results & Summary';
  String get exportCsv => isArabic ? 'تصدير CSV' : 'Export CSV';
  String get exportPdf => isArabic ? 'تقرير PDF' : 'PDF Report';
  String get saveProject => isArabic ? 'حفظ بمشروعي' : 'Save to Project';
  String get calculateBtn => isArabic ? 'احسب الآن' : 'Calculate Now';
  String get resetBtn => isArabic ? 'إعادة تعيين' : 'Reset';
  String get backBtn => isArabic ? 'رجوع' : 'Back';

  // File Converter
  String get fileConverterTitle =>
      isArabic ? 'محوّل الملفات المساحية' : 'Survey File Converter';
  String get fileConverterSubtitle => isArabic
      ? 'تحويل صيغ SDR, DWG, DXF, CSV, TXT, PDF'
      : 'Convert SDR, DWG, DXF, CSV, TXT, PDF';
  String get selectFileTitle =>
      isArabic ? 'اختر ملفًا للتحويل' : 'Select File to Convert';
  String get selectFileSubtitle => isArabic
      ? 'انقر لاختيار ملف SDR, DWG, DXF, CSV, TXT, PDF من جهازك'
      : 'Tap to pick an SDR, DWG, DXF, CSV, TXT, or PDF file';
  String get selectFileBtn => isArabic ? 'اختيار ملف' : 'Select File';
  String get changeFileBtn => isArabic ? 'تغيير الملف' : 'Change File';
  String get recentConversions =>
      isArabic ? 'السجل السريع للتحويلات' : 'Recent Conversions';
  String get noRecentConversions =>
      isArabic ? 'لا توجد تحويلات سابقة حتى الآن' : 'No recent conversions yet';
  String get pointsPreview =>
      isArabic ? 'معاينة النقاط المساحية' : 'Survey Points Preview';
  String get unknownRecordsWarning => isArabic
      ? 'تحذير: توجد بعض السجلات غير المعروفة أو المعطوبة'
      : 'Warning: Some raw records were unrecognized or skipped';
  String get converterOptions =>
      isArabic ? 'خيارات وإعدادات التحويل' : 'Conversion Options';
  String get angleFormatLabel =>
      isArabic ? 'صيغة الزوايا:' : 'Angle Format:';
  String get csvColumnOrderLabel =>
      isArabic ? 'ترتيب أعمدة CSV:' : 'CSV Column Order:';
  String get distanceUnitLabel =>
      isArabic ? 'وحدة المسافات:' : 'Distance Unit:';
  String get convertTo => isArabic ? 'تحويل إلى' : 'Convert to';
  String get dwgNotSupported => isArabic
      ? 'صيغة DWG مغلقة ومحمية. يمكنك الحفظ بصيغة DXF مفتوحة المصدر مجانًا.'
      : 'DWG is a closed proprietary format. Save as DXF instead.';
  String get saveAsDxfInstead =>
      isArabic ? 'حفظ بصيغة DXF بدلاً من ذلك' : 'Save as DXF instead';
  String get convertingTitle =>
      isArabic ? 'جاري تحويل الملف...' : 'Converting file...';
  String get stepReading => isArabic ? 'قراءة الملف' : 'Reading file';
  String get stepParsing => isArabic ? 'تحليل البيانات' : 'Parsing data';
  String get stepConverting => isArabic ? 'تحويل الصيغة' : 'Converting format';
  String get stepSaving => isArabic ? 'حفظ الملف' : 'Saving output';
  String get cancelBtn => isArabic ? 'إلغاء' : 'Cancel';
  String get cancelConfirmTitle =>
      isArabic ? 'تأكيد إلغاء التحويل' : 'Confirm Cancellation';
  String get cancelConfirmMessage => isArabic
      ? 'هل أنت تأكد من إلغاء عملية التحويل الحالية؟'
      : 'Are you sure you want to cancel the active conversion?';
  String get yesCancel => isArabic ? 'نعم، إلغاء' : 'Yes, Cancel';
  String get noKeep => isArabic ? 'استمرار' : 'Continue';
  String get successTitle =>
      isArabic ? 'تم التحويل بنجاح!' : 'Conversion Successful!';
  String get openFile => isArabic ? 'فتح الملف' : 'Open File';
  String get downloadFile => isArabic ? 'تنزيل الملف' : 'Download File';
  String get fileSavedToDownloads => isArabic
      ? 'تم حفظ الملف بنجاح في مجلد التنزيلات (Downloads)!'
      : 'File saved successfully to Downloads folder!';
  String get shareFile => isArabic ? 'مشاركة' : 'Share';
  String get convertAnotherFormat =>
      isArabic ? 'تحويل لصيغة أخرى' : 'Convert to Another Format';
  String get convertAnotherFile =>
      isArabic ? 'تحويل ملف آخر' : 'Convert Another File';
  String get errorTitle =>
      isArabic ? 'حدث خطأ أثناء التحويل' : 'Conversion Error';
  String get tryAgain => isArabic ? 'إعادة المحاولة' : 'Try Again';
}

class AppLocalizationsDelegate extends LocalizationsDelegate<AppLocalizations> {
  const AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) => ['ar', 'en'].contains(locale.languageCode);

  @override
  Future<AppLocalizations> load(Locale locale) async {
    return AppLocalizations(locale);
  }

  @override
  bool shouldReload(AppLocalizationsDelegate old) => false;
}
