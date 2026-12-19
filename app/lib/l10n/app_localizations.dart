import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('en'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In ar, this message translates to:
  /// **'مزارع عُمان'**
  String get appTitle;

  /// No description provided for @tabHome.
  ///
  /// In ar, this message translates to:
  /// **'الرئيسية'**
  String get tabHome;

  /// No description provided for @tabMap.
  ///
  /// In ar, this message translates to:
  /// **'الخريطة'**
  String get tabMap;

  /// No description provided for @tabCalendar.
  ///
  /// In ar, this message translates to:
  /// **'التقويم'**
  String get tabCalendar;

  /// No description provided for @tabFarm.
  ///
  /// In ar, this message translates to:
  /// **'مزرعتي'**
  String get tabFarm;

  /// No description provided for @tabStore.
  ///
  /// In ar, this message translates to:
  /// **'المتجر'**
  String get tabStore;

  /// No description provided for @settings.
  ///
  /// In ar, this message translates to:
  /// **'الإعدادات'**
  String get settings;

  /// No description provided for @language.
  ///
  /// In ar, this message translates to:
  /// **'اللغة'**
  String get language;

  /// No description provided for @arabic.
  ///
  /// In ar, this message translates to:
  /// **'العربية'**
  String get arabic;

  /// No description provided for @english.
  ///
  /// In ar, this message translates to:
  /// **'English'**
  String get english;

  /// No description provided for @comingSoon.
  ///
  /// In ar, this message translates to:
  /// **'قريباً'**
  String get comingSoon;

  /// No description provided for @draftBanner.
  ///
  /// In ar, this message translates to:
  /// **'مسودة — قيد المراجعة'**
  String get draftBanner;

  /// No description provided for @source.
  ///
  /// In ar, this message translates to:
  /// **'المصدر'**
  String get source;

  /// No description provided for @emptyCrops.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد محاصيل منشورة بعد'**
  String get emptyCrops;

  /// No description provided for @searchCrops.
  ///
  /// In ar, this message translates to:
  /// **'ابحث عن محصول'**
  String get searchCrops;

  /// No description provided for @allCategories.
  ///
  /// In ar, this message translates to:
  /// **'الكل'**
  String get allCategories;

  /// No description provided for @categoryVegetable.
  ///
  /// In ar, this message translates to:
  /// **'خضروات'**
  String get categoryVegetable;

  /// No description provided for @categoryFruit.
  ///
  /// In ar, this message translates to:
  /// **'فواكه'**
  String get categoryFruit;

  /// No description provided for @categoryLegume.
  ///
  /// In ar, this message translates to:
  /// **'بقوليات'**
  String get categoryLegume;

  /// No description provided for @categoryCereal.
  ///
  /// In ar, this message translates to:
  /// **'حبوب'**
  String get categoryCereal;

  /// No description provided for @categoryForage.
  ///
  /// In ar, this message translates to:
  /// **'أعلاف'**
  String get categoryForage;

  /// No description provided for @categoryOrnamental.
  ///
  /// In ar, this message translates to:
  /// **'زينة'**
  String get categoryOrnamental;

  /// No description provided for @categoryMedicinalAromatic.
  ///
  /// In ar, this message translates to:
  /// **'نباتات طبية وعطرية'**
  String get categoryMedicinalAromatic;

  /// No description provided for @categoryTree.
  ///
  /// In ar, this message translates to:
  /// **'أشجار'**
  String get categoryTree;

  /// No description provided for @loading.
  ///
  /// In ar, this message translates to:
  /// **'جارٍ التحميل…'**
  String get loading;

  /// No description provided for @loadError.
  ///
  /// In ar, this message translates to:
  /// **'تعذّر تحميل البيانات. حاول مرة أخرى.'**
  String get loadError;

  /// No description provided for @noData.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد بيانات'**
  String get noData;

  /// No description provided for @noMatches.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد نتائج مطابقة'**
  String get noMatches;

  /// No description provided for @scientificName.
  ///
  /// In ar, this message translates to:
  /// **'الاسم العلمي'**
  String get scientificName;

  /// No description provided for @categories.
  ///
  /// In ar, this message translates to:
  /// **'الفئات'**
  String get categories;

  /// No description provided for @requirements.
  ///
  /// In ar, this message translates to:
  /// **'متطلبات المحصول'**
  String get requirements;

  /// No description provided for @tMin.
  ///
  /// In ar, this message translates to:
  /// **'درجة الحرارة الدنيا (°م)'**
  String get tMin;

  /// No description provided for @tOptLow.
  ///
  /// In ar, this message translates to:
  /// **'درجة الحرارة المثلى الدنيا (°م)'**
  String get tOptLow;

  /// No description provided for @tOptHigh.
  ///
  /// In ar, this message translates to:
  /// **'درجة الحرارة المثلى العليا (°م)'**
  String get tOptHigh;

  /// No description provided for @tMax.
  ///
  /// In ar, this message translates to:
  /// **'درجة الحرارة العظمى (°م)'**
  String get tMax;

  /// No description provided for @chillHours.
  ///
  /// In ar, this message translates to:
  /// **'ساعات البرودة'**
  String get chillHours;

  /// No description provided for @eceThreshold.
  ///
  /// In ar, this message translates to:
  /// **'حد تحمّل الملوحة (dS/m)'**
  String get eceThreshold;

  /// No description provided for @phRange.
  ///
  /// In ar, this message translates to:
  /// **'درجة الحموضة (pH)'**
  String get phRange;

  /// No description provided for @soilTexture.
  ///
  /// In ar, this message translates to:
  /// **'قوام التربة'**
  String get soilTexture;

  /// No description provided for @textureSand.
  ///
  /// In ar, this message translates to:
  /// **'رملية'**
  String get textureSand;

  /// No description provided for @textureLoam.
  ///
  /// In ar, this message translates to:
  /// **'طميية'**
  String get textureLoam;

  /// No description provided for @textureClay.
  ///
  /// In ar, this message translates to:
  /// **'طينية'**
  String get textureClay;

  /// No description provided for @altitude.
  ///
  /// In ar, this message translates to:
  /// **'الارتفاع (م)'**
  String get altitude;

  /// No description provided for @seasonLength.
  ///
  /// In ar, this message translates to:
  /// **'طول الموسم (يوم)'**
  String get seasonLength;

  /// No description provided for @growthStages.
  ///
  /// In ar, this message translates to:
  /// **'مراحل النمو'**
  String get growthStages;

  /// No description provided for @stageName.
  ///
  /// In ar, this message translates to:
  /// **'المرحلة'**
  String get stageName;

  /// No description provided for @stageDays.
  ///
  /// In ar, this message translates to:
  /// **'المدة (يوم)'**
  String get stageDays;

  /// No description provided for @stageKc.
  ///
  /// In ar, this message translates to:
  /// **'معامل المحصول Kc'**
  String get stageKc;

  /// No description provided for @stageInitial.
  ///
  /// In ar, this message translates to:
  /// **'أولية'**
  String get stageInitial;

  /// No description provided for @stageDevelopment.
  ///
  /// In ar, this message translates to:
  /// **'نمو خضري'**
  String get stageDevelopment;

  /// No description provided for @stageMid.
  ///
  /// In ar, this message translates to:
  /// **'منتصف الموسم'**
  String get stageMid;

  /// No description provided for @stageLate.
  ///
  /// In ar, this message translates to:
  /// **'نهاية الموسم'**
  String get stageLate;

  /// No description provided for @sourcePublisher.
  ///
  /// In ar, this message translates to:
  /// **'الناشر'**
  String get sourcePublisher;

  /// No description provided for @sourceYear.
  ///
  /// In ar, this message translates to:
  /// **'السنة'**
  String get sourceYear;

  /// No description provided for @sourcePage.
  ///
  /// In ar, this message translates to:
  /// **'الصفحة'**
  String get sourcePage;

  /// No description provided for @openLink.
  ///
  /// In ar, this message translates to:
  /// **'فتح الرابط'**
  String get openLink;

  /// No description provided for @linkOpenFailed.
  ///
  /// In ar, this message translates to:
  /// **'تعذّر فتح الرابط'**
  String get linkOpenFailed;

  /// No description provided for @close.
  ///
  /// In ar, this message translates to:
  /// **'إغلاق'**
  String get close;

  /// No description provided for @admin.
  ///
  /// In ar, this message translates to:
  /// **'المدير'**
  String get admin;

  /// No description provided for @adminNeedsBackend.
  ///
  /// In ar, this message translates to:
  /// **'لوحة المدير تتطلب الاتصال بالخادم'**
  String get adminNeedsBackend;

  /// No description provided for @adminNotAuthorized.
  ///
  /// In ar, this message translates to:
  /// **'هذا الحساب ليس لديه صلاحية المدير'**
  String get adminNotAuthorized;

  /// No description provided for @email.
  ///
  /// In ar, this message translates to:
  /// **'البريد الإلكتروني'**
  String get email;

  /// No description provided for @password.
  ///
  /// In ar, this message translates to:
  /// **'كلمة المرور'**
  String get password;

  /// No description provided for @signIn.
  ///
  /// In ar, this message translates to:
  /// **'تسجيل الدخول'**
  String get signIn;

  /// No description provided for @signInFailed.
  ///
  /// In ar, this message translates to:
  /// **'فشل تسجيل الدخول'**
  String get signInFailed;

  /// No description provided for @signOut.
  ///
  /// In ar, this message translates to:
  /// **'تسجيل الخروج'**
  String get signOut;

  /// No description provided for @publishReviewed.
  ///
  /// In ar, this message translates to:
  /// **'نشر المراجَع'**
  String get publishReviewed;

  /// No description provided for @publishConfirmTitle.
  ///
  /// In ar, this message translates to:
  /// **'تأكيد النشر'**
  String get publishConfirmTitle;

  /// No description provided for @publishConfirmBody.
  ///
  /// In ar, this message translates to:
  /// **'سيتم نشر جميع الصفوف التي تمت مراجعتها في «{table}». هل تريد المتابعة؟'**
  String publishConfirmBody(String table);

  /// No description provided for @cancel.
  ///
  /// In ar, this message translates to:
  /// **'إلغاء'**
  String get cancel;

  /// No description provided for @confirm.
  ///
  /// In ar, this message translates to:
  /// **'تأكيد'**
  String get confirm;

  /// No description provided for @publishedRows.
  ///
  /// In ar, this message translates to:
  /// **'تم نشر {count} صفاً'**
  String publishedRows(int count);

  /// No description provided for @operationFailed.
  ///
  /// In ar, this message translates to:
  /// **'فشلت العملية. حاول مرة أخرى.'**
  String get operationFailed;

  /// No description provided for @statusDraft.
  ///
  /// In ar, this message translates to:
  /// **'مسودة'**
  String get statusDraft;

  /// No description provided for @statusReviewed.
  ///
  /// In ar, this message translates to:
  /// **'تمت المراجعة'**
  String get statusReviewed;

  /// No description provided for @statusPublished.
  ///
  /// In ar, this message translates to:
  /// **'منشور'**
  String get statusPublished;

  /// No description provided for @tableGovernorates.
  ///
  /// In ar, this message translates to:
  /// **'المحافظات'**
  String get tableGovernorates;

  /// No description provided for @tableWilayats.
  ///
  /// In ar, this message translates to:
  /// **'الولايات'**
  String get tableWilayats;

  /// No description provided for @tableCrops.
  ///
  /// In ar, this message translates to:
  /// **'المحاصيل'**
  String get tableCrops;

  /// No description provided for @tableCropRequirements.
  ///
  /// In ar, this message translates to:
  /// **'متطلبات المحاصيل'**
  String get tableCropRequirements;

  /// No description provided for @tableCropStages.
  ///
  /// In ar, this message translates to:
  /// **'مراحل النمو'**
  String get tableCropStages;

  /// No description provided for @tableLabel.
  ///
  /// In ar, this message translates to:
  /// **'الجدول'**
  String get tableLabel;

  /// No description provided for @monthlyKc.
  ///
  /// In ar, this message translates to:
  /// **'معامل المحصول الشهري'**
  String get monthlyKc;

  /// Calendar month name; month is m1..m12
  ///
  /// In ar, this message translates to:
  /// **'{month, select, m1{يناير} m2{فبراير} m3{مارس} m4{أبريل} m5{مايو} m6{يونيو} m7{يوليو} m8{أغسطس} m9{سبتمبر} m10{أكتوبر} m11{نوفمبر} m12{ديسمبر} other{}}'**
  String monthName(String month);

  /// No description provided for @monthColumn.
  ///
  /// In ar, this message translates to:
  /// **'الشهر'**
  String get monthColumn;

  /// No description provided for @kcMonthlyPartial.
  ///
  /// In ar, this message translates to:
  /// **'القيم متاحة لبعض الأشهر فقط'**
  String get kcMonthlyPartial;

  /// No description provided for @tableCropKcMonthly.
  ///
  /// In ar, this message translates to:
  /// **'معامل المحصول الشهري'**
  String get tableCropKcMonthly;

  /// No description provided for @homeTagline.
  ///
  /// In ar, this message translates to:
  /// **'دليل المحاصيل لمزارع عُمان، وكل معلومة بمصدرها'**
  String get homeTagline;

  /// No description provided for @glanceOptTemp.
  ///
  /// In ar, this message translates to:
  /// **'الحرارة المثلى'**
  String get glanceOptTemp;

  /// No description provided for @glanceSeason.
  ///
  /// In ar, this message translates to:
  /// **'طول الموسم'**
  String get glanceSeason;

  /// No description provided for @glanceSalinity.
  ///
  /// In ar, this message translates to:
  /// **'تحمّل ملوحة التربة'**
  String get glanceSalinity;

  /// No description provided for @unitDays.
  ///
  /// In ar, this message translates to:
  /// **'يوم'**
  String get unitDays;

  /// No description provided for @unitCelsius.
  ///
  /// In ar, this message translates to:
  /// **'°م'**
  String get unitCelsius;

  /// No description provided for @unitSalinity.
  ///
  /// In ar, this message translates to:
  /// **'dS/m'**
  String get unitSalinity;

  /// No description provided for @waterNeedTitle.
  ///
  /// In ar, this message translates to:
  /// **'احتياج الماء خلال الموسم'**
  String get waterNeedTitle;

  /// No description provided for @waterNeedHelp.
  ///
  /// In ar, this message translates to:
  /// **'معامل المحصول Kc يبيّن كم يحتاج المحصول من الماء مقارنةً بعشب مرجعي: 1 يعني مثله، وأقل من 1 يعني أقل منه.'**
  String get waterNeedHelp;

  /// No description provided for @seasonTotal.
  ///
  /// In ar, this message translates to:
  /// **'مدة الموسم {days} يوم'**
  String seasonTotal(int days);

  /// No description provided for @groupTemperature.
  ///
  /// In ar, this message translates to:
  /// **'الحرارة'**
  String get groupTemperature;

  /// No description provided for @groupSoil.
  ///
  /// In ar, this message translates to:
  /// **'التربة والماء'**
  String get groupSoil;

  /// No description provided for @groupPlace.
  ///
  /// In ar, this message translates to:
  /// **'الموقع والموسم'**
  String get groupPlace;

  /// No description provided for @comingMap.
  ///
  /// In ar, this message translates to:
  /// **'أي المحاصيل تناسب ولايتك وأرضك.'**
  String get comingMap;

  /// No description provided for @comingCalendar.
  ///
  /// In ar, this message translates to:
  /// **'مواعيد الزراعة والري لكل محصول على مدار السنة.'**
  String get comingCalendar;

  /// No description provided for @comingFarm.
  ///
  /// In ar, this message translates to:
  /// **'سجّل محاصيلك واحصل على تذكير بمواعيد العناية بها.'**
  String get comingFarm;

  /// No description provided for @comingStore.
  ///
  /// In ar, this message translates to:
  /// **'محلات البذور والأسمدة والمستلزمات القريبة منك.'**
  String get comingStore;

  /// No description provided for @salinityShort.
  ///
  /// In ar, this message translates to:
  /// **'ملوحة'**
  String get salinityShort;

  /// No description provided for @greetingMorning.
  ///
  /// In ar, this message translates to:
  /// **'صباح الخير'**
  String get greetingMorning;

  /// No description provided for @greetingEvening.
  ///
  /// In ar, this message translates to:
  /// **'مساء الخير'**
  String get greetingEvening;

  /// No description provided for @homeHeadline.
  ///
  /// In ar, this message translates to:
  /// **'ماذا ستزرع اليوم؟'**
  String get homeHeadline;

  /// No description provided for @farmTitle.
  ///
  /// In ar, this message translates to:
  /// **'مزرعتي'**
  String get farmTitle;

  /// No description provided for @farmEmptyTitle.
  ///
  /// In ar, this message translates to:
  /// **'لم تضف محاصيل بعد'**
  String get farmEmptyTitle;

  /// No description provided for @farmEmptyBody.
  ///
  /// In ar, this message translates to:
  /// **'أضف ما زرعته وتاريخ زراعته، وسيخبرك التطبيق بمرحلته واحتياجه من الماء وموعد حصاده.'**
  String get farmEmptyBody;

  /// No description provided for @farmAdd.
  ///
  /// In ar, this message translates to:
  /// **'أضف محصولاً'**
  String get farmAdd;

  /// No description provided for @farmPickCrop.
  ///
  /// In ar, this message translates to:
  /// **'ماذا زرعت؟'**
  String get farmPickCrop;

  /// No description provided for @farmPickDate.
  ///
  /// In ar, this message translates to:
  /// **'متى زرعته؟'**
  String get farmPickDate;

  /// No description provided for @farmSave.
  ///
  /// In ar, this message translates to:
  /// **'أضف إلى مزرعتي'**
  String get farmSave;

  /// No description provided for @farmRemove.
  ///
  /// In ar, this message translates to:
  /// **'احذف من مزرعتي'**
  String get farmRemove;

  /// No description provided for @farmRemoveConfirm.
  ///
  /// In ar, this message translates to:
  /// **'هل تريد حذف {crop} من مزرعتي؟'**
  String farmRemoveConfirm(String crop);

  /// No description provided for @farmRemoved.
  ///
  /// In ar, this message translates to:
  /// **'حُذف {crop}'**
  String farmRemoved(String crop);

  /// No description provided for @farmPlantedOn.
  ///
  /// In ar, this message translates to:
  /// **'زُرع في {date}'**
  String farmPlantedOn(String date);

  /// No description provided for @farmDayOf.
  ///
  /// In ar, this message translates to:
  /// **'اليوم {day} من {total}'**
  String farmDayOf(int day, int total);

  /// No description provided for @farmNotStarted.
  ///
  /// In ar, this message translates to:
  /// **'يبدأ موسمه في {date}'**
  String farmNotStarted(String date);

  /// No description provided for @farmFinished.
  ///
  /// In ar, this message translates to:
  /// **'انتهى الموسم: وقت الحصاد'**
  String get farmFinished;

  /// No description provided for @farmDaysToHarvest.
  ///
  /// In ar, this message translates to:
  /// **'{n, plural, =0{الحصاد اليوم} =1{الحصاد بعد يوم واحد} =2{الحصاد بعد يومين} few{الحصاد بعد {n} أيام} many{الحصاد بعد {n} يومًا} other{الحصاد بعد {n} يوم}}'**
  String farmDaysToHarvest(int n);

  /// No description provided for @farmKcToday.
  ///
  /// In ar, this message translates to:
  /// **'حاجة الماء اليوم'**
  String get farmKcToday;

  /// No description provided for @farmKcMonth.
  ///
  /// In ar, this message translates to:
  /// **'حاجة الماء هذا الشهر'**
  String get farmKcMonth;

  /// No description provided for @farmDaysSince.
  ///
  /// In ar, this message translates to:
  /// **'{n, plural, =0{زُرع اليوم} =1{منذ يوم واحد} =2{منذ يومين} few{منذ {n} أيام} many{منذ {n} يومًا} other{منذ {n} يوم}}'**
  String farmDaysSince(int n);

  /// No description provided for @farmNoStageData.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد بعد بيانات مراحل نمو لهذا المحصول'**
  String get farmNoStageData;

  /// No description provided for @undo.
  ///
  /// In ar, this message translates to:
  /// **'تراجع'**
  String get undo;

  /// No description provided for @calendarTitle.
  ///
  /// In ar, this message translates to:
  /// **'التقويم'**
  String get calendarTitle;

  /// No description provided for @calendarHijriNote.
  ///
  /// In ar, this message translates to:
  /// **'حسب تقويم أم القرى، وقد يختلف يوماً عن رؤية الهلال في عُمان، إلى أن يُدخل المدير بداية الشهر المعلنة رسمياً.'**
  String get calendarHijriNote;

  /// No description provided for @calendarHijriSuffix.
  ///
  /// In ar, this message translates to:
  /// **'هـ'**
  String get calendarHijriSuffix;

  /// No description provided for @calendarUpcoming.
  ///
  /// In ar, this message translates to:
  /// **'القادم في مزرعتي'**
  String get calendarUpcoming;

  /// No description provided for @calendarDayEvents.
  ///
  /// In ar, this message translates to:
  /// **'في هذا اليوم'**
  String get calendarDayEvents;

  /// No description provided for @calendarNoEventsDay.
  ///
  /// In ar, this message translates to:
  /// **'لا مواعيد في هذا اليوم'**
  String get calendarNoEventsDay;

  /// No description provided for @calendarEmptyFarm.
  ///
  /// In ar, this message translates to:
  /// **'أضف محاصيلك في «مزرعتي» لترى هنا مواعيد مراحل نموها وحصادها.'**
  String get calendarEmptyFarm;

  /// No description provided for @calendarGoToFarm.
  ///
  /// In ar, this message translates to:
  /// **'اذهب إلى مزرعتي'**
  String get calendarGoToFarm;

  /// No description provided for @calendarPlantNowLater.
  ///
  /// In ar, this message translates to:
  /// **'«ماذا أزرع هذا الشهر في منطقتي» يُضاف عند اعتماد مصدر موثّق لمواعيد الزراعة في كل منطقة.'**
  String get calendarPlantNowLater;

  /// No description provided for @eventPlanted.
  ///
  /// In ar, this message translates to:
  /// **'زراعة {crop}'**
  String eventPlanted(String crop);

  /// No description provided for @eventStageStarts.
  ///
  /// In ar, this message translates to:
  /// **'{crop}: تبدأ مرحلة {stage}'**
  String eventStageStarts(String crop, String stage);

  /// No description provided for @eventHarvest.
  ///
  /// In ar, this message translates to:
  /// **'{crop}: موعد الحصاد'**
  String eventHarvest(String crop);

  /// No description provided for @inDays.
  ///
  /// In ar, this message translates to:
  /// **'{n, plural, =0{اليوم} =1{غداً} =2{بعد يومين} few{بعد {n} أيام} many{بعد {n} يومًا} other{بعد {n} يوم}}'**
  String inDays(int n);

  /// No description provided for @previousMonth.
  ///
  /// In ar, this message translates to:
  /// **'الشهر السابق'**
  String get previousMonth;

  /// No description provided for @nextMonth.
  ///
  /// In ar, this message translates to:
  /// **'الشهر التالي'**
  String get nextMonth;

  /// No description provided for @calendarHijriOfficial.
  ///
  /// In ar, this message translates to:
  /// **'حسب الإعلان الرسمي لبداية الشهر في سلطنة عُمان.'**
  String get calendarHijriOfficial;

  /// No description provided for @hijriAdminTitle.
  ///
  /// In ar, this message translates to:
  /// **'بداية الشهر الهجري في عُمان'**
  String get hijriAdminTitle;

  /// No description provided for @hijriAdminHelp.
  ///
  /// In ar, this message translates to:
  /// **'أدخل بداية كل شهر كما أُعلنت رسمياً في عُمان، ليظهر التاريخ الهجري الصحيح في التقويم.'**
  String get hijriAdminHelp;

  /// No description provided for @hijriAdminAdd.
  ///
  /// In ar, this message translates to:
  /// **'أدخل بداية شهر'**
  String get hijriAdminAdd;

  /// No description provided for @hijriYear.
  ///
  /// In ar, this message translates to:
  /// **'السنة الهجرية'**
  String get hijriYear;

  /// No description provided for @hijriMonth.
  ///
  /// In ar, this message translates to:
  /// **'الشهر الهجري'**
  String get hijriMonth;

  /// No description provided for @hijriStartsOn.
  ///
  /// In ar, this message translates to:
  /// **'أول أيامه (ميلادي)'**
  String get hijriStartsOn;

  /// No description provided for @hijriSource.
  ///
  /// In ar, this message translates to:
  /// **'مصدر الإعلان'**
  String get hijriSource;

  /// No description provided for @hijriSaved.
  ///
  /// In ar, this message translates to:
  /// **'حُفظت بداية {month} {year}'**
  String hijriSaved(String month, int year);

  /// No description provided for @save.
  ///
  /// In ar, this message translates to:
  /// **'احفظ'**
  String get save;

  /// No description provided for @storeTitle.
  ///
  /// In ar, this message translates to:
  /// **'المتجر'**
  String get storeTitle;

  /// No description provided for @storeNeedsInternet.
  ///
  /// In ar, this message translates to:
  /// **'المتجر يحتاج اتصالاً بالإنترنت لعرض المحلات وأسعارها.'**
  String get storeNeedsInternet;

  /// No description provided for @storeEmpty.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد محلات معتمدة بعد'**
  String get storeEmpty;

  /// No description provided for @storeEmptyBody.
  ///
  /// In ar, this message translates to:
  /// **'عندما تسجّل المحلات ويعتمدها المدير ستظهر هنا مع منتجاتها وأسعارها.'**
  String get storeEmptyBody;

  /// No description provided for @storeOwnerCta.
  ///
  /// In ar, this message translates to:
  /// **'هل لديك محل مستلزمات زراعية؟'**
  String get storeOwnerCta;

  /// No description provided for @storeRegisterButton.
  ///
  /// In ar, this message translates to:
  /// **'سجّل محلك'**
  String get storeRegisterButton;

  /// No description provided for @storeMyShopButton.
  ///
  /// In ar, this message translates to:
  /// **'محلي'**
  String get storeMyShopButton;

  /// No description provided for @shopCall.
  ///
  /// In ar, this message translates to:
  /// **'اتصل'**
  String get shopCall;

  /// No description provided for @shopWhatsapp.
  ///
  /// In ar, this message translates to:
  /// **'واتساب'**
  String get shopWhatsapp;

  /// No description provided for @shopNoProducts.
  ///
  /// In ar, this message translates to:
  /// **'لم يضف المحل منتجات بعد'**
  String get shopNoProducts;

  /// No description provided for @productUnavailable.
  ///
  /// In ar, this message translates to:
  /// **'غير متوفر حالياً'**
  String get productUnavailable;

  /// No description provided for @priceOmr.
  ///
  /// In ar, this message translates to:
  /// **'{price} ر.ع.'**
  String priceOmr(String price);

  /// No description provided for @priceOnRequest.
  ///
  /// In ar, this message translates to:
  /// **'السعر عند الاتصال'**
  String get priceOnRequest;

  /// No description provided for @catSeeds.
  ///
  /// In ar, this message translates to:
  /// **'بذور'**
  String get catSeeds;

  /// No description provided for @catSeedlings.
  ///
  /// In ar, this message translates to:
  /// **'شتلات'**
  String get catSeedlings;

  /// No description provided for @catFertilizer.
  ///
  /// In ar, this message translates to:
  /// **'أسمدة'**
  String get catFertilizer;

  /// No description provided for @catPesticide.
  ///
  /// In ar, this message translates to:
  /// **'مبيدات'**
  String get catPesticide;

  /// No description provided for @catIrrigation.
  ///
  /// In ar, this message translates to:
  /// **'ري'**
  String get catIrrigation;

  /// No description provided for @catTools.
  ///
  /// In ar, this message translates to:
  /// **'أدوات'**
  String get catTools;

  /// No description provided for @catOther.
  ///
  /// In ar, this message translates to:
  /// **'أخرى'**
  String get catOther;

  /// No description provided for @myShopTitle.
  ///
  /// In ar, this message translates to:
  /// **'محلي'**
  String get myShopTitle;

  /// No description provided for @signInToRegister.
  ///
  /// In ar, this message translates to:
  /// **'سجّل الدخول أو أنشئ حساباً لتسجيل محلك.'**
  String get signInToRegister;

  /// No description provided for @createAccount.
  ///
  /// In ar, this message translates to:
  /// **'أنشئ حساباً'**
  String get createAccount;

  /// No description provided for @haveAccount.
  ///
  /// In ar, this message translates to:
  /// **'لدي حساب'**
  String get haveAccount;

  /// No description provided for @confirmEmailSent.
  ///
  /// In ar, this message translates to:
  /// **'أرسلنا رسالة إلى بريدك. افتحها لتأكيد الحساب، ثم سجّل الدخول.'**
  String get confirmEmailSent;

  /// No description provided for @shopName.
  ///
  /// In ar, this message translates to:
  /// **'اسم المحل'**
  String get shopName;

  /// No description provided for @shopWilayat.
  ///
  /// In ar, this message translates to:
  /// **'الولاية'**
  String get shopWilayat;

  /// No description provided for @shopPhone.
  ///
  /// In ar, this message translates to:
  /// **'رقم الهاتف'**
  String get shopPhone;

  /// No description provided for @shopWhatsappField.
  ///
  /// In ar, this message translates to:
  /// **'رقم الواتساب (اختياري)'**
  String get shopWhatsappField;

  /// No description provided for @shopAddress.
  ///
  /// In ar, this message translates to:
  /// **'العنوان (اختياري)'**
  String get shopAddress;

  /// No description provided for @registerShop.
  ///
  /// In ar, this message translates to:
  /// **'أرسل للاعتماد'**
  String get registerShop;

  /// No description provided for @saveShop.
  ///
  /// In ar, this message translates to:
  /// **'احفظ التعديلات'**
  String get saveShop;

  /// No description provided for @shopPendingNote.
  ///
  /// In ar, this message translates to:
  /// **'محلك بانتظار اعتماد المدير. أضف منتجاتك الآن، وستظهر للمزارعين بعد الاعتماد.'**
  String get shopPendingNote;

  /// No description provided for @shopApprovedNote.
  ///
  /// In ar, this message translates to:
  /// **'محلك معتمد وظاهر للمزارعين.'**
  String get shopApprovedNote;

  /// No description provided for @shopSuspendedNote.
  ///
  /// In ar, this message translates to:
  /// **'أوقف المدير ظهور محلك. تواصل معه لمعرفة السبب.'**
  String get shopSuspendedNote;

  /// No description provided for @productsTitle.
  ///
  /// In ar, this message translates to:
  /// **'المنتجات'**
  String get productsTitle;

  /// No description provided for @addProduct.
  ///
  /// In ar, this message translates to:
  /// **'أضف منتجاً'**
  String get addProduct;

  /// No description provided for @productName.
  ///
  /// In ar, this message translates to:
  /// **'اسم المنتج'**
  String get productName;

  /// No description provided for @productCategory.
  ///
  /// In ar, this message translates to:
  /// **'النوع'**
  String get productCategory;

  /// No description provided for @productPrice.
  ///
  /// In ar, this message translates to:
  /// **'السعر (ر.ع.)'**
  String get productPrice;

  /// No description provided for @productUnit.
  ///
  /// In ar, this message translates to:
  /// **'الوحدة، مثل: كيس 50 كغ'**
  String get productUnit;

  /// No description provided for @productAvailable.
  ///
  /// In ar, this message translates to:
  /// **'متوفر'**
  String get productAvailable;

  /// No description provided for @delete.
  ///
  /// In ar, this message translates to:
  /// **'احذف'**
  String get delete;

  /// No description provided for @fieldRequired.
  ///
  /// In ar, this message translates to:
  /// **'هذا الحقل مطلوب'**
  String get fieldRequired;

  /// No description provided for @invalidPhone.
  ///
  /// In ar, this message translates to:
  /// **'اكتب رقماً صحيحاً، مثل 9123 4567'**
  String get invalidPhone;

  /// No description provided for @invalidPrice.
  ///
  /// In ar, this message translates to:
  /// **'اكتب سعراً صحيحاً'**
  String get invalidPrice;

  /// No description provided for @pendingShops.
  ///
  /// In ar, this message translates to:
  /// **'محلات بانتظار الاعتماد'**
  String get pendingShops;

  /// No description provided for @approveShop.
  ///
  /// In ar, this message translates to:
  /// **'اعتمد'**
  String get approveShop;

  /// No description provided for @suspendShop.
  ///
  /// In ar, this message translates to:
  /// **'أوقف'**
  String get suspendShop;

  /// No description provided for @noPendingShops.
  ///
  /// In ar, this message translates to:
  /// **'لا محلات بانتظار الاعتماد'**
  String get noPendingShops;

  /// No description provided for @saved.
  ///
  /// In ar, this message translates to:
  /// **'حُفظ'**
  String get saved;

  /// No description provided for @mapTitle.
  ///
  /// In ar, this message translates to:
  /// **'الخريطة'**
  String get mapTitle;

  /// No description provided for @mapPickCrop.
  ///
  /// In ar, this message translates to:
  /// **'اختر محصولاً'**
  String get mapPickCrop;

  /// No description provided for @mapPlantIn.
  ///
  /// In ar, this message translates to:
  /// **'الزراعة في'**
  String get mapPlantIn;

  /// No description provided for @mapTapHint.
  ///
  /// In ar, this message translates to:
  /// **'اضغط على أي مكان في الخريطة لترى التفاصيل.'**
  String get mapTapHint;

  /// No description provided for @mapModelNote.
  ///
  /// In ar, this message translates to:
  /// **'تقدير بالنموذج من الحرارة الشهرية والارتفاع فقط، ولا يشمل التربة والملوحة والمياه بعد.'**
  String get mapModelNote;

  /// No description provided for @mapNoRequirements.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد بعد متطلبات حرارة موثّقة لهذا المحصول، فلا يمكن حساب ملاءمته.'**
  String get mapNoRequirements;

  /// No description provided for @envElevation.
  ///
  /// In ar, this message translates to:
  /// **'الارتفاع'**
  String get envElevation;

  /// No description provided for @envTavg.
  ///
  /// In ar, this message translates to:
  /// **'متوسط الحرارة'**
  String get envTavg;

  /// No description provided for @envTmin.
  ///
  /// In ar, this message translates to:
  /// **'متوسط الصغرى'**
  String get envTmin;

  /// No description provided for @envTmax.
  ///
  /// In ar, this message translates to:
  /// **'متوسط العظمى'**
  String get envTmax;

  /// No description provided for @mapScore.
  ///
  /// In ar, this message translates to:
  /// **'درجة الملاءمة'**
  String get mapScore;

  /// No description provided for @mapSources.
  ///
  /// In ar, this message translates to:
  /// **'المناخ والارتفاع: WorldClim 2.1 (Fick & Hijmans 2017). القوام والحموضة: SoilGrids 2.0 (Poggio وآخرون 2021، ISRIC). الملوحة: HWSD v2.0 (FAO و IIASA 2023، CC BY-NC-SA 3.0 IGO). صلاحية الأرض: الخريطة العامة للتربة في سلطنة عُمان (وزارة الزراعة والثروة السمكية والفاو، 1990)، رُقمنت من صور الأطلس. حدود عُمان: © مساهمو OpenStreetMap.'**
  String get mapSources;

  /// No description provided for @mapLoading.
  ///
  /// In ar, this message translates to:
  /// **'جارٍ تحميل الخريطة…'**
  String get mapLoading;

  /// No description provided for @mapLayerSuit.
  ///
  /// In ar, this message translates to:
  /// **'الملاءمة'**
  String get mapLayerSuit;

  /// No description provided for @mapLayerTexture.
  ///
  /// In ar, this message translates to:
  /// **'القوام'**
  String get mapLayerTexture;

  /// No description provided for @mapLayerPh.
  ///
  /// In ar, this message translates to:
  /// **'الحموضة'**
  String get mapLayerPh;

  /// No description provided for @soilUnknown.
  ///
  /// In ar, this message translates to:
  /// **'لا بيانات'**
  String get soilUnknown;

  /// No description provided for @phUpTo7.
  ///
  /// In ar, this message translates to:
  /// **'7.0 أو أقل'**
  String get phUpTo7;

  /// No description provided for @ph7to75.
  ///
  /// In ar, this message translates to:
  /// **'7.0 – 7.5'**
  String get ph7to75;

  /// No description provided for @ph75to8.
  ///
  /// In ar, this message translates to:
  /// **'7.5 – 8.0'**
  String get ph75to8;

  /// No description provided for @phAbove8.
  ///
  /// In ar, this message translates to:
  /// **'أعلى من 8.0'**
  String get phAbove8;

  /// No description provided for @soilTitle.
  ///
  /// In ar, this message translates to:
  /// **'التربة (أعلى 30 سم)'**
  String get soilTitle;

  /// No description provided for @soilSandClay.
  ///
  /// In ar, this message translates to:
  /// **'رمل {sand}% · طين {clay}%'**
  String soilSandClay(String sand, String clay);

  /// No description provided for @soilConditionsTitle.
  ///
  /// In ar, this message translates to:
  /// **'شروط التربة لهذا المحصول'**
  String get soilConditionsTitle;

  /// No description provided for @condTexture.
  ///
  /// In ar, this message translates to:
  /// **'قوام التربة هنا ({texture}) ليس من الأنواع المناسبة للمحصول'**
  String condTexture(String texture);

  /// No description provided for @condPhHigh.
  ///
  /// In ar, this message translates to:
  /// **'التربة قلوية: pH {value} أعلى من حد المحصول {limit}'**
  String condPhHigh(String value, String limit);

  /// No description provided for @condPhLow.
  ///
  /// In ar, this message translates to:
  /// **'التربة حمضية: pH {value} أقل من حد المحصول {limit}'**
  String condPhLow(String value, String limit);

  /// No description provided for @soilNoConditions.
  ///
  /// In ar, this message translates to:
  /// **'لا شروط تربة لهذا المحصول هنا'**
  String get soilNoConditions;

  /// No description provided for @soilNote.
  ///
  /// In ar, this message translates to:
  /// **'القوام والحموضة من SoilGrids (تقدير عالمي بدقة 5 كم)، والملوحة من قاعدة HWSD v2.0 (خرائط أقدم وأخشن، والملوحة تتغير بالري ومياه الآبار). قد لا تمثّل تربة مزرعتك؛ افحص التربة والماء قبل الزراعة.'**
  String get soilNote;

  /// No description provided for @mapLayerSalinity.
  ///
  /// In ar, this message translates to:
  /// **'الملوحة'**
  String get mapLayerSalinity;

  /// No description provided for @soilSalinity.
  ///
  /// In ar, this message translates to:
  /// **'الملوحة'**
  String get soilSalinity;

  /// No description provided for @salNone.
  ///
  /// In ar, this message translates to:
  /// **'غير مالحة (أقل من 2)'**
  String get salNone;

  /// No description provided for @salSlight.
  ///
  /// In ar, this message translates to:
  /// **'خفيفة (2–4)'**
  String get salSlight;

  /// No description provided for @salModerate.
  ///
  /// In ar, this message translates to:
  /// **'متوسطة (4–8)'**
  String get salModerate;

  /// No description provided for @salStrong.
  ///
  /// In ar, this message translates to:
  /// **'شديدة (8–16)'**
  String get salStrong;

  /// No description provided for @salVeryStrong.
  ///
  /// In ar, this message translates to:
  /// **'شديدة جدًا (أكثر من 16)'**
  String get salVeryStrong;

  /// No description provided for @condSalinity.
  ///
  /// In ar, this message translates to:
  /// **'ملوحة التربة {value} أعلى من حد تحمّل المحصول {limit}، فيُتوقع نقص في الإنتاج'**
  String condSalinity(String value, String limit);

  /// No description provided for @waterTitle.
  ///
  /// In ar, this message translates to:
  /// **'ماء الري'**
  String get waterTitle;

  /// No description provided for @waterEmptyBody.
  ///
  /// In ar, this message translates to:
  /// **'أدخل نتيجة فحص المختبر لماء البئر أو الفلج، وسيخبرك التطبيق بجودته وأثره على محاصيلك.'**
  String get waterEmptyBody;

  /// No description provided for @waterAddTest.
  ///
  /// In ar, this message translates to:
  /// **'أدخل نتيجة فحص الماء'**
  String get waterAddTest;

  /// No description provided for @waterNewTest.
  ///
  /// In ar, this message translates to:
  /// **'فحص جديد'**
  String get waterNewTest;

  /// No description provided for @waterSheetTitle.
  ///
  /// In ar, this message translates to:
  /// **'نتيجة فحص الماء'**
  String get waterSheetTitle;

  /// No description provided for @waterSourceLabel.
  ///
  /// In ar, this message translates to:
  /// **'مصدر الماء'**
  String get waterSourceLabel;

  /// No description provided for @waterSourceWell.
  ///
  /// In ar, this message translates to:
  /// **'بئر'**
  String get waterSourceWell;

  /// No description provided for @waterSourceFalaj.
  ///
  /// In ar, this message translates to:
  /// **'فلج'**
  String get waterSourceFalaj;

  /// No description provided for @waterSourceDesal.
  ///
  /// In ar, this message translates to:
  /// **'مياه محلاة'**
  String get waterSourceDesal;

  /// No description provided for @waterSourceOther.
  ///
  /// In ar, this message translates to:
  /// **'أخرى'**
  String get waterSourceOther;

  /// No description provided for @waterDate.
  ///
  /// In ar, this message translates to:
  /// **'تاريخ الفحص'**
  String get waterDate;

  /// No description provided for @waterEcLabel.
  ///
  /// In ar, this message translates to:
  /// **'الملوحة (أهم قيمة في الفحص)'**
  String get waterEcLabel;

  /// No description provided for @waterEcField.
  ///
  /// In ar, this message translates to:
  /// **'EC أو TDS كما في ورقة المختبر'**
  String get waterEcField;

  /// No description provided for @waterEcRequired.
  ///
  /// In ar, this message translates to:
  /// **'أدخل الملوحة بالوحدة المكتوبة في ورقة الفحص'**
  String get waterEcRequired;

  /// No description provided for @waterOptional.
  ///
  /// In ar, this message translates to:
  /// **'قيم إضافية إن وُجدت في الفحص'**
  String get waterOptional;

  /// No description provided for @waterInvalid.
  ///
  /// In ar, this message translates to:
  /// **'قيمة غير صحيحة'**
  String get waterInvalid;

  /// No description provided for @waterSprinkler.
  ///
  /// In ar, this message translates to:
  /// **'أروي بالرش'**
  String get waterSprinkler;

  /// No description provided for @waterSprinklerHint.
  ///
  /// In ar, this message translates to:
  /// **'الرش يبلل الأوراق، فتنخفض حدود الكلوريد'**
  String get waterSprinklerHint;

  /// No description provided for @waterSave.
  ///
  /// In ar, this message translates to:
  /// **'احفظ الفحص'**
  String get waterSave;

  /// No description provided for @waterVerdictNone.
  ///
  /// In ar, this message translates to:
  /// **'صالح للري دون قيود'**
  String get waterVerdictNone;

  /// No description provided for @waterVerdictSlight.
  ///
  /// In ar, this message translates to:
  /// **'صالح للري مع الحذر'**
  String get waterVerdictSlight;

  /// No description provided for @waterVerdictSevere.
  ///
  /// In ar, this message translates to:
  /// **'قيود شديدة على استخدامه للري'**
  String get waterVerdictSevere;

  /// No description provided for @paramSalinity.
  ///
  /// In ar, this message translates to:
  /// **'الملوحة'**
  String get paramSalinity;

  /// No description provided for @paramInfiltration.
  ///
  /// In ar, this message translates to:
  /// **'نفاذية التربة'**
  String get paramInfiltration;

  /// No description provided for @paramSodium.
  ///
  /// In ar, this message translates to:
  /// **'الصوديوم'**
  String get paramSodium;

  /// No description provided for @paramChloride.
  ///
  /// In ar, this message translates to:
  /// **'الكلوريد'**
  String get paramChloride;

  /// No description provided for @paramBoron.
  ///
  /// In ar, this message translates to:
  /// **'البورون'**
  String get paramBoron;

  /// No description provided for @sevNone.
  ///
  /// In ar, this message translates to:
  /// **'لا قيود'**
  String get sevNone;

  /// No description provided for @sevSlight.
  ///
  /// In ar, this message translates to:
  /// **'قيود خفيفة إلى متوسطة'**
  String get sevSlight;

  /// No description provided for @sevSevere.
  ///
  /// In ar, this message translates to:
  /// **'قيود شديدة'**
  String get sevSevere;

  /// No description provided for @adviceSalinity.
  ///
  /// In ar, this message translates to:
  /// **'أعطِ ماءً زائدًا لغسل الأملاح من منطقة الجذور، واختر محاصيل تتحمل الملوحة.'**
  String get adviceSalinity;

  /// No description provided for @adviceInfiltration.
  ///
  /// In ar, this message translates to:
  /// **'قد تتكوّن قشرة على سطح التربة تمنع تسرب الماء؛ الجبس الزراعي يحسّن النفاذية.'**
  String get adviceInfiltration;

  /// No description provided for @adviceSodium.
  ///
  /// In ar, this message translates to:
  /// **'خطر تسمم الجذور بالصوديوم، خاصة في الأشجار.'**
  String get adviceSodium;

  /// No description provided for @adviceChloride.
  ///
  /// In ar, this message translates to:
  /// **'قد يحرق أطراف الأوراق، خاصة في الحمضيات والعنب.'**
  String get adviceChloride;

  /// No description provided for @adviceBoron.
  ///
  /// In ar, this message translates to:
  /// **'البورون الزائد يضر المحاصيل الحساسة كالحمضيات والبقوليات.'**
  String get adviceBoron;

  /// No description provided for @advicePh.
  ///
  /// In ar, this message translates to:
  /// **'خارج المدى الطبيعي (6.5–8.4)؛ اطلب من المختبر فحص البيكربونات.'**
  String get advicePh;

  /// No description provided for @waterOnCrops.
  ///
  /// In ar, this message translates to:
  /// **'أثره على محاصيلك'**
  String get waterOnCrops;

  /// No description provided for @waterYield.
  ///
  /// In ar, this message translates to:
  /// **'الإنتاج المتوقع نحو {pct}'**
  String waterYield(String pct);

  /// No description provided for @waterWithinTolerance.
  ///
  /// In ar, this message translates to:
  /// **'ضمن تحمّله'**
  String get waterWithinTolerance;

  /// No description provided for @waterAboveTolerance.
  ///
  /// In ar, this message translates to:
  /// **'فوق تحمّله: يُتوقع نقص في الإنتاج'**
  String get waterAboveTolerance;

  /// No description provided for @waterNoThreshold.
  ///
  /// In ar, this message translates to:
  /// **'لا يوجد حد ملوحة موثّق'**
  String get waterNoThreshold;

  /// No description provided for @waterCropMax.
  ///
  /// In ar, this message translates to:
  /// **'يتحمّل حتى {ec} في ماء الري'**
  String waterCropMax(String ec);

  /// No description provided for @waterAddCropsHint.
  ///
  /// In ar, this message translates to:
  /// **'أضف محاصيلك لترى أثر هذا الماء عليها.'**
  String get waterAddCropsHint;

  /// No description provided for @waterHistory.
  ///
  /// In ar, this message translates to:
  /// **'الفحوصات السابقة'**
  String get waterHistory;

  /// No description provided for @waterDelete.
  ///
  /// In ar, this message translates to:
  /// **'احذف الفحص'**
  String get waterDelete;

  /// No description provided for @waterDeleteConfirm.
  ///
  /// In ar, this message translates to:
  /// **'هل تريد حذف هذا الفحص؟'**
  String get waterDeleteConfirm;

  /// No description provided for @waterNote.
  ///
  /// In ar, this message translates to:
  /// **'المعايير: نشرة الفاو للري والصرف رقم 29 (أيرز وويستكوت، 1985). يُقدَّر الإنتاج بمعادلة ماس وهوفمان على افتراض أن ملوحة التربة تبلغ مرة ونصف ملوحة الماء (غسيل 15–20%). يبقى الفحص على جهازك فقط.'**
  String get waterNote;

  /// No description provided for @mapLayerLand.
  ///
  /// In ar, this message translates to:
  /// **'صلاحية الأرض'**
  String get mapLayerLand;

  /// No description provided for @landS1.
  ///
  /// In ar, this message translates to:
  /// **'صالحة (S1)'**
  String get landS1;

  /// No description provided for @landS2.
  ///
  /// In ar, this message translates to:
  /// **'صالحة بقيود (S2)'**
  String get landS2;

  /// No description provided for @landN.
  ///
  /// In ar, this message translates to:
  /// **'غير صالحة للري (N)'**
  String get landN;

  /// No description provided for @landNoSheet.
  ///
  /// In ar, this message translates to:
  /// **'لوحة غير متوفرة'**
  String get landNoSheet;

  /// No description provided for @siteTitle.
  ///
  /// In ar, this message translates to:
  /// **'تقييم الموقع'**
  String get siteTitle;

  /// No description provided for @sitePotential.
  ///
  /// In ar, this message translates to:
  /// **'الإمكانيات'**
  String get sitePotential;

  /// No description provided for @siteChallenges.
  ///
  /// In ar, this message translates to:
  /// **'التحديات'**
  String get siteChallenges;

  /// No description provided for @siteClimateTitle.
  ///
  /// In ar, this message translates to:
  /// **'المناخ والارتفاع'**
  String get siteClimateTitle;

  /// No description provided for @siteLandS1.
  ///
  /// In ar, this message translates to:
  /// **'أرض صالحة للزراعة المروية بدرجة عالية إلى متوسطة (أطلس التربة 1990)'**
  String get siteLandS1;

  /// No description provided for @siteLandS2.
  ///
  /// In ar, this message translates to:
  /// **'أرض صالحة للزراعة المروية بقيود تحتاج معالجة (أطلس التربة 1990)'**
  String get siteLandS2;

  /// No description provided for @siteLandN.
  ///
  /// In ar, this message translates to:
  /// **'أرض غير صالحة للزراعة المروية الواسعة (أطلس التربة 1990)؛ قد تصلح مساحات صغيرة بعد فحص التربة'**
  String get siteLandN;

  /// No description provided for @siteLandNoSheet.
  ///
  /// In ar, this message translates to:
  /// **'لوحة أطلس التربة لهذه المنطقة غير متوفرة بعد'**
  String get siteLandNoSheet;

  /// No description provided for @siteNonSaline.
  ///
  /// In ar, this message translates to:
  /// **'تربة غير مالحة ({v})'**
  String siteNonSaline(String v);

  /// No description provided for @siteSalineSlight.
  ///
  /// In ar, this message translates to:
  /// **'ملوحة خفيفة ({v}): تتأثر المحاصيل الحساسة'**
  String siteSalineSlight(String v);

  /// No description provided for @siteSalineModerate.
  ///
  /// In ar, this message translates to:
  /// **'ملوحة متوسطة ({v}): اختر محاصيل متحملة واغسل الأملاح بالري'**
  String siteSalineModerate(String v);

  /// No description provided for @siteSalineStrong.
  ///
  /// In ar, this message translates to:
  /// **'ملوحة شديدة ({v}): لا يصلح إلا القليل من المحاصيل المتحملة'**
  String siteSalineStrong(String v);

  /// No description provided for @siteLoam.
  ///
  /// In ar, this message translates to:
  /// **'قوام طميي: احتفاظ جيد بالماء والعناصر'**
  String get siteLoam;

  /// No description provided for @siteSandy.
  ///
  /// In ar, this message translates to:
  /// **'تربة رملية: تحتفظ بالماء والسماد قليلًا، والري بالتنقيط أنسب'**
  String get siteSandy;

  /// No description provided for @siteClayey.
  ///
  /// In ar, this message translates to:
  /// **'تربة طينية: صرف بطيء، احذر تجمع الماء والأملاح'**
  String get siteClayey;

  /// No description provided for @siteAlkaline.
  ///
  /// In ar, this message translates to:
  /// **'تربة قلوية (pH {v}): قد يقل امتصاص الحديد والزنك والفوسفور'**
  String siteAlkaline(String v);

  /// No description provided for @siteMountainous.
  ///
  /// In ar, this message translates to:
  /// **'تضاريس جبلية (فرق ارتفاع {v} م في المحيط): منحدرات وتربة ضحلة'**
  String siteMountainous(String v);

  /// No description provided for @siteRolling.
  ///
  /// In ar, this message translates to:
  /// **'أرض متموجة (فرق ارتفاع {v} م في المحيط)'**
  String siteRolling(String v);

  /// No description provided for @siteHighland.
  ///
  /// In ar, this message translates to:
  /// **'مرتفعات ({v} م): صيف أقل حرارة'**
  String siteHighland(String v);

  /// No description provided for @siteSummerHeat.
  ///
  /// In ar, this message translates to:
  /// **'حرارة صيف شديدة: متوسط العظمى {v}° في {month}'**
  String siteSummerHeat(String v, String month);

  /// No description provided for @siteWinterCold.
  ///
  /// In ar, this message translates to:
  /// **'برودة شتاء: متوسط الصغرى {v}° في {month}، خطر على المحاصيل الحساسة'**
  String siteWinterCold(String v, String month);

  /// No description provided for @siteMildWinter.
  ///
  /// In ar, this message translates to:
  /// **'شتاء معتدل (متوسط الصغرى {v}° في {month}) مناسب لموسم الخضار'**
  String siteMildWinter(String v, String month);

  /// No description provided for @siteCropsNow.
  ///
  /// In ar, this message translates to:
  /// **'محاصيل تناسب حرارتها الزراعة في {month}: {crops}'**
  String siteCropsNow(String month, String crops);

  /// No description provided for @listSeparator.
  ///
  /// In ar, this message translates to:
  /// **'، '**
  String get listSeparator;

  /// No description provided for @calendarSubtitle.
  ///
  /// In ar, this message translates to:
  /// **'مواعيد مزرعتك بالتاريخين الهجري والميلادي'**
  String get calendarSubtitle;

  /// No description provided for @farmSubtitle.
  ///
  /// In ar, this message translates to:
  /// **'محاصيلك وماء ريّها في مكان واحد'**
  String get farmSubtitle;

  /// No description provided for @mapSubtitle.
  ///
  /// In ar, this message translates to:
  /// **'اختر محصولًا وشهرًا لترى أين يناسب في عُمان'**
  String get mapSubtitle;

  /// No description provided for @storeSubtitle.
  ///
  /// In ar, this message translates to:
  /// **'محلات المستلزمات الزراعية في ولايتك'**
  String get storeSubtitle;

  /// No description provided for @storeOfflineTitle.
  ///
  /// In ar, this message translates to:
  /// **'المتجر يحتاج اتصالًا بالإنترنت'**
  String get storeOfflineTitle;

  /// No description provided for @cropsHeading.
  ///
  /// In ar, this message translates to:
  /// **'المحاصيل ({n})'**
  String cropsHeading(int n);

  /// No description provided for @tempBand.
  ///
  /// In ar, this message translates to:
  /// **'الحرارة المثلى {range}°'**
  String tempBand(String range);

  /// No description provided for @settingsSubtitle.
  ///
  /// In ar, this message translates to:
  /// **'اللغة والإدارة'**
  String get settingsSubtitle;

  /// No description provided for @settingsAbout.
  ///
  /// In ar, this message translates to:
  /// **'عن التطبيق'**
  String get settingsAbout;

  /// No description provided for @settingsAboutBody.
  ///
  /// In ar, this message translates to:
  /// **'بيانات المحاصيل من الفاو ومصادر محكّمة، يراجعها مالك المشروع قبل نشرها.'**
  String get settingsAboutBody;

  /// No description provided for @retry.
  ///
  /// In ar, this message translates to:
  /// **'أعد المحاولة'**
  String get retry;

  /// No description provided for @mapAboutData.
  ///
  /// In ar, this message translates to:
  /// **'عن البيانات ومصادرها'**
  String get mapAboutData;

  /// No description provided for @mapChangeCrop.
  ///
  /// In ar, this message translates to:
  /// **'تغيير'**
  String get mapChangeCrop;

  /// No description provided for @mapSuitShare.
  ///
  /// In ar, this message translates to:
  /// **'ملائم أو ملائم جداً في {share} من أراضي عُمان عند الزراعة في {month}'**
  String mapSuitShare(String share, String month);

  /// No description provided for @mapTapHintShort.
  ///
  /// In ar, this message translates to:
  /// **'اضغط على أي مكان لتقييمه'**
  String get mapTapHintShort;

  /// No description provided for @farmOverviewCrops.
  ///
  /// In ar, this message translates to:
  /// **'محاصيل في مزرعتك'**
  String get farmOverviewCrops;

  /// No description provided for @farmNextHarvest.
  ///
  /// In ar, this message translates to:
  /// **'أقرب حصاد'**
  String get farmNextHarvest;

  /// No description provided for @farmWaterStatus.
  ///
  /// In ar, this message translates to:
  /// **'ماء الري'**
  String get farmWaterStatus;

  /// No description provided for @farmWaterUntested.
  ///
  /// In ar, this message translates to:
  /// **'لم يُفحص بعد'**
  String get farmWaterUntested;

  /// No description provided for @farmNoHarvestSoon.
  ///
  /// In ar, this message translates to:
  /// **'لا مواعيد بعد'**
  String get farmNoHarvestSoon;

  /// No description provided for @waterSourcesTitle.
  ///
  /// In ar, this message translates to:
  /// **'المعايير والمصدر'**
  String get waterSourcesTitle;

  /// No description provided for @mapLayerTerrain.
  ///
  /// In ar, this message translates to:
  /// **'التضاريس'**
  String get mapLayerTerrain;

  /// No description provided for @unitMeters.
  ///
  /// In ar, this message translates to:
  /// **'م'**
  String get unitMeters;

  /// No description provided for @calendarJumpToday.
  ///
  /// In ar, this message translates to:
  /// **'اليوم'**
  String get calendarJumpToday;

  /// No description provided for @calendarGregorian.
  ///
  /// In ar, this message translates to:
  /// **'ميلادي'**
  String get calendarGregorian;

  /// No description provided for @calendarHijri.
  ///
  /// In ar, this message translates to:
  /// **'هجري'**
  String get calendarHijri;

  /// No description provided for @calendarMoonAge.
  ///
  /// In ar, this message translates to:
  /// **'عمر القمر {n} يوم'**
  String calendarMoonAge(int n);

  /// No description provided for @storeWhatTitle.
  ///
  /// In ar, this message translates to:
  /// **'ماذا ستجد في المتجر'**
  String get storeWhatTitle;

  /// No description provided for @storeFeatShops.
  ///
  /// In ar, this message translates to:
  /// **'محلات المستلزمات الزراعية في ولايتك'**
  String get storeFeatShops;

  /// No description provided for @storeFeatPrices.
  ///
  /// In ar, this message translates to:
  /// **'منتجاتها وأسعارها'**
  String get storeFeatPrices;

  /// No description provided for @storeFeatContact.
  ///
  /// In ar, this message translates to:
  /// **'الاتصال بالمحل أو مراسلته بواتساب مباشرة'**
  String get storeFeatContact;

  /// No description provided for @mapZoomHint.
  ///
  /// In ar, this message translates to:
  /// **'كبّر الخريطة بإصبعين لترى أسماء كل الولايات.'**
  String get mapZoomHint;

  /// No description provided for @homeSetLocationTitle.
  ///
  /// In ar, this message translates to:
  /// **'أين مزرعتك؟'**
  String get homeSetLocationTitle;

  /// No description provided for @homeSetLocationBody.
  ///
  /// In ar, this message translates to:
  /// **'اختر ولايتك ليقترح التطبيق ما يناسب الزراعة الآن في منطقتك ومواعيده.'**
  String get homeSetLocationBody;

  /// No description provided for @homePickWilayat.
  ///
  /// In ar, this message translates to:
  /// **'اختر ولايتك'**
  String get homePickWilayat;

  /// No description provided for @homeOrMap.
  ///
  /// In ar, this message translates to:
  /// **'أو حدّد الموقع بدقة على الخريطة'**
  String get homeOrMap;

  /// No description provided for @homeFarmIn.
  ///
  /// In ar, this message translates to:
  /// **'مزرعتك في {place}'**
  String homeFarmIn(String place);

  /// No description provided for @homeChange.
  ///
  /// In ar, this message translates to:
  /// **'تغيير'**
  String get homeChange;

  /// No description provided for @wilayatSearch.
  ///
  /// In ar, this message translates to:
  /// **'ابحث عن ولاية'**
  String get wilayatSearch;

  /// No description provided for @homePlantNow.
  ///
  /// In ar, this message translates to:
  /// **'يناسب الزراعة في {month} في منطقتك'**
  String homePlantNow(String month);

  /// No description provided for @homePlantNowNote.
  ///
  /// In ar, this message translates to:
  /// **'حسب حرارة منطقتك فقط؛ افحص التربة والماء قبل الزراعة.'**
  String get homePlantNowNote;

  /// No description provided for @homePlantNone.
  ///
  /// In ar, this message translates to:
  /// **'لا محاصيل موثّقة تناسب حرارة منطقتك للزراعة في هذا الشهر.'**
  String get homePlantNone;

  /// No description provided for @homeTasks.
  ///
  /// In ar, this message translates to:
  /// **'القادم في مزرعتك'**
  String get homeTasks;

  /// No description provided for @homeAllCrops.
  ///
  /// In ar, this message translates to:
  /// **'كل المحاصيل'**
  String get homeAllCrops;

  /// No description provided for @cropMonthsTitle.
  ///
  /// In ar, this message translates to:
  /// **'أفضل أشهر الزراعة في {place}'**
  String cropMonthsTitle(String place);

  /// No description provided for @cropMonthsNoLocation.
  ///
  /// In ar, this message translates to:
  /// **'حدّد موقع مزرعتك لترى أفضل أشهر زراعة هذا المحصول في منطقتك.'**
  String get cropMonthsNoLocation;

  /// No description provided for @cropMonthsBest.
  ///
  /// In ar, this message translates to:
  /// **'أفضل بدء للزراعة: {months}'**
  String cropMonthsBest(String months);

  /// No description provided for @cropMonthsNone.
  ///
  /// In ar, this message translates to:
  /// **'حرارة منطقتك لا تناسب هذا المحصول في أي شهر حسب النموذج.'**
  String get cropMonthsNone;

  /// No description provided for @mapSetFarm.
  ///
  /// In ar, this message translates to:
  /// **'اجعل هذا موقع مزرعتي'**
  String get mapSetFarm;

  /// No description provided for @mapFarmSaved.
  ///
  /// In ar, this message translates to:
  /// **'حُفظ موقع مزرعتك'**
  String get mapFarmSaved;

  /// No description provided for @dururLabel.
  ///
  /// In ar, this message translates to:
  /// **'الدرّ الآن'**
  String get dururLabel;

  /// No description provided for @dururNext.
  ///
  /// In ar, this message translates to:
  /// **'التالي: {name} يبدأ {date}'**
  String dururNext(String name, String date);

  /// No description provided for @dururBatinah.
  ///
  /// In ar, this message translates to:
  /// **'حسبة مسقط والباطنة'**
  String get dururBatinah;

  /// No description provided for @dururInterior.
  ///
  /// In ar, this message translates to:
  /// **'حسبة الداخلية والظاهرة'**
  String get dururInterior;

  /// No description provided for @dururOutside.
  ///
  /// In ar, this message translates to:
  /// **'الكتاب يوثّق حسبتي مسقط والباطنة، والداخلية والظاهرة (ومعها الرستاق والعوابي ونخل ووادي المعاول). مزرعتك خارجهما، فاختر الأقرب لمنطقتك.'**
  String get dururOutside;

  /// No description provided for @dururSource.
  ///
  /// In ar, this message translates to:
  /// **'المصدر: المويتي (2012)، «الحساب المأثور في مواسم الدرور»، هيئة الوثائق والمحفوظات الوطنية.'**
  String get dururSource;

  /// No description provided for @map2d.
  ///
  /// In ar, this message translates to:
  /// **'خريطة'**
  String get map2d;

  /// No description provided for @map3d.
  ///
  /// In ar, this message translates to:
  /// **'مجسّم ثلاثي الأبعاد'**
  String get map3d;

  /// No description provided for @map3dHint.
  ///
  /// In ar, this message translates to:
  /// **'اسحب لتدوير المجسّم'**
  String get map3dHint;

  /// No description provided for @map3dReset.
  ///
  /// In ar, this message translates to:
  /// **'إعادة الزاوية'**
  String get map3dReset;

  /// No description provided for @photoCredits.
  ///
  /// In ar, this message translates to:
  /// **'مصادر الصور'**
  String get photoCredits;

  /// No description provided for @photoCreditLine.
  ///
  /// In ar, this message translates to:
  /// **'تصوير {author} — رخصة {license} — ويكيميديا كومنز'**
  String photoCreditLine(String author, String license);

  /// No description provided for @lifeCycleTitle.
  ///
  /// In ar, this message translates to:
  /// **'دورة حياة المحصول'**
  String get lifeCycleTitle;

  /// No description provided for @stageSeedling.
  ///
  /// In ar, this message translates to:
  /// **'الإنبات والشتلة'**
  String get stageSeedling;

  /// No description provided for @stageYoungPlant.
  ///
  /// In ar, this message translates to:
  /// **'الغرسة الصغيرة'**
  String get stageYoungPlant;

  /// No description provided for @stageVegetative.
  ///
  /// In ar, this message translates to:
  /// **'النمو الخضري'**
  String get stageVegetative;

  /// No description provided for @stageFlowering.
  ///
  /// In ar, this message translates to:
  /// **'الإزهار والعقد'**
  String get stageFlowering;

  /// No description provided for @stageHarvest.
  ///
  /// In ar, this message translates to:
  /// **'النضج والحصاد'**
  String get stageHarvest;

  /// No description provided for @stageInitialText.
  ///
  /// In ar, this message translates to:
  /// **'من الزراعة حتى يغطي النبات نحو 10% من سطح الأرض. الجذور قصيرة ومعظم الماء يتبخر من سطح التربة، فالري خفيف ومتقارب.'**
  String get stageInitialText;

  /// No description provided for @stageDevelopmentText.
  ///
  /// In ar, this message translates to:
  /// **'من 10% تغطية حتى يغطي النبات الأرض تغطية كاملة، وغالباً مع بدء الإزهار. يزداد استهلاك الماء بسرعة كلما اتسعت الأوراق.'**
  String get stageDevelopmentText;

  /// No description provided for @stageMidText.
  ///
  /// In ar, this message translates to:
  /// **'من التغطية الكاملة حتى بداية النضج، وفيها الإزهار وعقد الثمار. هي أعلى مراحل الموسم استهلاكاً للماء وأطولها في كثير من المحاصيل.'**
  String get stageMidText;

  /// No description provided for @stageLateText.
  ///
  /// In ar, this message translates to:
  /// **'من بداية النضج حتى الحصاد أو جفاف النبات. يقل استهلاك الماء، ويختلف مقدار الري في هذه المرحلة من محصول لآخر.'**
  String get stageLateText;

  /// No description provided for @lifeCycleTotal.
  ///
  /// In ar, this message translates to:
  /// **'الدورة كاملة نحو {days} يوماً من الزراعة إلى الحصاد'**
  String lifeCycleTotal(int days);

  /// No description provided for @lifeCyclePlantedAgo.
  ///
  /// In ar, this message translates to:
  /// **'زرعته في مزرعتك منذ {days} يوماً'**
  String lifeCyclePlantedAgo(int days);

  /// No description provided for @lifeCycleNow.
  ///
  /// In ar, this message translates to:
  /// **'الآن'**
  String get lifeCycleNow;

  /// No description provided for @lifeCycleDays.
  ///
  /// In ar, this message translates to:
  /// **'اليوم {from} – {to}'**
  String lifeCycleDays(int from, int to);

  /// No description provided for @lifeCycleSource.
  ///
  /// In ar, this message translates to:
  /// **'مدة المراحل ومعناها: الفاو، النشرة 56 (Allen وآخرون، 1998)، الفصل 6. الصور: ويكيميديا كومنز.'**
  String get lifeCycleSource;

  /// No description provided for @photoMain.
  ///
  /// In ar, this message translates to:
  /// **'الصورة الرئيسية'**
  String get photoMain;

  /// No description provided for @tabDiagnose.
  ///
  /// In ar, this message translates to:
  /// **'شخّص'**
  String get tabDiagnose;

  /// No description provided for @tabAdvisor.
  ///
  /// In ar, this message translates to:
  /// **'المرشد'**
  String get tabAdvisor;

  /// No description provided for @diagnoseTitle.
  ///
  /// In ar, this message translates to:
  /// **'شخّص'**
  String get diagnoseTitle;

  /// No description provided for @diagnoseSubtitle.
  ///
  /// In ar, this message translates to:
  /// **'صوّر النبات واعرف ما به وكيف تعالجه'**
  String get diagnoseSubtitle;

  /// No description provided for @diagnoseComingTitle.
  ///
  /// In ar, this message translates to:
  /// **'تشخيص الآفات والأمراض بالصورة'**
  String get diagnoseComingTitle;

  /// No description provided for @diagnosePoint1.
  ///
  /// In ar, this message translates to:
  /// **'تصوّر النبات من زاويتين أو ثلاث، فيقترح التطبيق التشخيص الأرجح مع نسبة الثقة.'**
  String get diagnosePoint1;

  /// No description provided for @diagnosePoint2.
  ///
  /// In ar, this message translates to:
  /// **'جدول علاجي بالترتيب: إجراءات فورية، ثم زراعية، ثم حيوية، ثم مبيد مسجل في عُمان.'**
  String get diagnosePoint2;

  /// No description provided for @diagnosePoint3.
  ///
  /// In ar, this message translates to:
  /// **'إذا كانت الثقة أقل من 70% أو الآفة حجرية، يُحوَّل التشخيص إلى مهندس زراعي.'**
  String get diagnosePoint3;

  /// No description provided for @advisorTitle.
  ///
  /// In ar, this message translates to:
  /// **'المرشد'**
  String get advisorTitle;

  /// No description provided for @advisorSubtitle.
  ///
  /// In ar, this message translates to:
  /// **'اسأل عن مزرعتك واطلب مهندساً'**
  String get advisorSubtitle;

  /// No description provided for @advisorComingTitle.
  ///
  /// In ar, this message translates to:
  /// **'المرشد الزراعي والاستشارات'**
  String get advisorComingTitle;

  /// No description provided for @advisorPoint1.
  ///
  /// In ar, this message translates to:
  /// **'مرشد ذكي يعرف مزرعتك ويجيب بالعربية من مصادر معتمدة يذكرها.'**
  String get advisorPoint1;

  /// No description provided for @advisorPoint2.
  ///
  /// In ar, this message translates to:
  /// **'محادثة مع مهندس زراعي، وطلب زيارة ميدانية.'**
  String get advisorPoint2;

  /// No description provided for @advisorPoint3.
  ///
  /// In ar, this message translates to:
  /// **'تحاليل التربة والمياه والأوراق وتفسيرها، والمكتبة الزراعية.'**
  String get advisorPoint3;

  /// No description provided for @comingInPhase.
  ///
  /// In ar, this message translates to:
  /// **'قريباً · المرحلة {phase}'**
  String comingInPhase(int phase);

  /// No description provided for @homeShortcutMap.
  ///
  /// In ar, this message translates to:
  /// **'خريطة الملاءمة'**
  String get homeShortcutMap;

  /// No description provided for @homeShortcutCalendar.
  ///
  /// In ar, this message translates to:
  /// **'التقويم والدرور'**
  String get homeShortcutCalendar;

  /// No description provided for @designTitle.
  ///
  /// In ar, this message translates to:
  /// **'نظام التصميم'**
  String get designTitle;

  /// No description provided for @designSubtitle.
  ///
  /// In ar, this message translates to:
  /// **'كل عناصر الواجهة في صفحة واحدة للمراجعة: الألوان والخطوط والأزرار والبطاقات، نهاراً وليلاً.'**
  String get designSubtitle;

  /// No description provided for @designEntry.
  ///
  /// In ar, this message translates to:
  /// **'نظام التصميم (للمراجعة)'**
  String get designEntry;

  /// No description provided for @designDay.
  ///
  /// In ar, this message translates to:
  /// **'نهاري'**
  String get designDay;

  /// No description provided for @designNight.
  ///
  /// In ar, this message translates to:
  /// **'ليلي'**
  String get designNight;

  /// No description provided for @designColors.
  ///
  /// In ar, this message translates to:
  /// **'الألوان'**
  String get designColors;

  /// No description provided for @designType.
  ///
  /// In ar, this message translates to:
  /// **'الخطوط'**
  String get designType;

  /// No description provided for @designButtons.
  ///
  /// In ar, this message translates to:
  /// **'الأزرار'**
  String get designButtons;

  /// No description provided for @designControls.
  ///
  /// In ar, this message translates to:
  /// **'أدوات الاختيار'**
  String get designControls;

  /// No description provided for @designInputs.
  ///
  /// In ar, this message translates to:
  /// **'حقول الإدخال'**
  String get designInputs;

  /// No description provided for @designCards.
  ///
  /// In ar, this message translates to:
  /// **'البطاقات'**
  String get designCards;

  /// No description provided for @designContrast.
  ///
  /// In ar, this message translates to:
  /// **'التباين {ratio}:1 على الخلفية'**
  String designContrast(String ratio);

  /// No description provided for @colorPalm.
  ///
  /// In ar, this message translates to:
  /// **'أخضر النخيل'**
  String get colorPalm;

  /// No description provided for @colorPalmRole.
  ///
  /// In ar, this message translates to:
  /// **'اللون الرئيسي: الأزرار والعناوين المهمة'**
  String get colorPalmRole;

  /// No description provided for @colorSand.
  ///
  /// In ar, this message translates to:
  /// **'بيج رملي'**
  String get colorSand;

  /// No description provided for @colorSandRole.
  ///
  /// In ar, this message translates to:
  /// **'خلفية الصفحات'**
  String get colorSandRole;

  /// No description provided for @colorFalaj.
  ///
  /// In ar, this message translates to:
  /// **'تركواز الأفلاج'**
  String get colorFalaj;

  /// No description provided for @colorFalajRole.
  ///
  /// In ar, this message translates to:
  /// **'كل ما يخص الري: نصوص وروابط'**
  String get colorFalajRole;

  /// No description provided for @colorFalajGraphic.
  ///
  /// In ar, this message translates to:
  /// **'تركواز الأفلاج الفاتح'**
  String get colorFalajGraphic;

  /// No description provided for @colorFalajGraphicRole.
  ///
  /// In ar, this message translates to:
  /// **'للأيقونات والرسوم البيانية فقط، لا للنص'**
  String get colorFalajGraphicRole;

  /// No description provided for @colorRed.
  ///
  /// In ar, this message translates to:
  /// **'أحمر هادئ'**
  String get colorRed;

  /// No description provided for @colorRedRole.
  ///
  /// In ar, this message translates to:
  /// **'التحذيرات والأخطاء'**
  String get colorRedRole;

  /// No description provided for @colorSarooj.
  ///
  /// In ar, this message translates to:
  /// **'لون الصاروج'**
  String get colorSarooj;

  /// No description provided for @colorSaroojRole.
  ///
  /// In ar, this message translates to:
  /// **'الحرارة والتنبيهات الموسمية'**
  String get colorSaroojRole;

  /// No description provided for @colorInk.
  ///
  /// In ar, this message translates to:
  /// **'لون النص'**
  String get colorInk;

  /// No description provided for @colorInkRole.
  ///
  /// In ar, this message translates to:
  /// **'النص الأساسي'**
  String get colorInkRole;

  /// No description provided for @colorMuted.
  ///
  /// In ar, this message translates to:
  /// **'النص الثانوي'**
  String get colorMuted;

  /// No description provided for @colorMutedRole.
  ///
  /// In ar, this message translates to:
  /// **'المصادر والتواريخ والملاحظات'**
  String get colorMutedRole;

  /// No description provided for @designSampleScreenTitle.
  ///
  /// In ar, this message translates to:
  /// **'مزرعتي'**
  String get designSampleScreenTitle;

  /// No description provided for @designSampleSection.
  ///
  /// In ar, this message translates to:
  /// **'مهام اليوم'**
  String get designSampleSection;

  /// No description provided for @designSampleCardTitle.
  ///
  /// In ar, this message translates to:
  /// **'ري النخيل'**
  String get designSampleCardTitle;

  /// No description provided for @designSampleBody.
  ///
  /// In ar, this message translates to:
  /// **'مثال توضيحي: شغّل التنقيط 45 دقيقة صباحاً، ثم أعد الري بعد يومين.'**
  String get designSampleBody;

  /// No description provided for @designSampleButton.
  ///
  /// In ar, this message translates to:
  /// **'تم الري'**
  String get designSampleButton;

  /// No description provided for @designSampleSecondary.
  ///
  /// In ar, this message translates to:
  /// **'المصدر: الفاو، النشرة 56 · تقديري'**
  String get designSampleSecondary;

  /// No description provided for @designDoneWatering.
  ///
  /// In ar, this message translates to:
  /// **'تم الري'**
  String get designDoneWatering;

  /// No description provided for @designSecondaryAction.
  ///
  /// In ar, this message translates to:
  /// **'صوّر النبات'**
  String get designSecondaryAction;

  /// No description provided for @designHowCalculated.
  ///
  /// In ar, this message translates to:
  /// **'كيف حُسبت؟'**
  String get designHowCalculated;

  /// No description provided for @designCancel.
  ///
  /// In ar, this message translates to:
  /// **'إلغاء'**
  String get designCancel;

  /// No description provided for @designDisabled.
  ///
  /// In ar, this message translates to:
  /// **'غير متاح'**
  String get designDisabled;

  /// No description provided for @designSaved.
  ///
  /// In ar, this message translates to:
  /// **'تم الحفظ'**
  String get designSaved;

  /// No description provided for @designChipVegetables.
  ///
  /// In ar, this message translates to:
  /// **'خضروات'**
  String get designChipVegetables;

  /// No description provided for @designChipFruit.
  ///
  /// In ar, this message translates to:
  /// **'فواكه'**
  String get designChipFruit;

  /// No description provided for @designChipForage.
  ///
  /// In ar, this message translates to:
  /// **'أعلاف'**
  String get designChipForage;

  /// No description provided for @designDrip.
  ///
  /// In ar, this message translates to:
  /// **'تنقيط'**
  String get designDrip;

  /// No description provided for @designFlood.
  ///
  /// In ar, this message translates to:
  /// **'غمر'**
  String get designFlood;

  /// No description provided for @designQuietHours.
  ///
  /// In ar, this message translates to:
  /// **'أوقات الهدوء للإشعارات'**
  String get designQuietHours;

  /// No description provided for @designDontKnow.
  ///
  /// In ar, this message translates to:
  /// **'لا أعرف'**
  String get designDontKnow;

  /// No description provided for @designAreaLabel.
  ///
  /// In ar, this message translates to:
  /// **'مساحة القطعة (م²)'**
  String get designAreaLabel;

  /// No description provided for @designAreaHint.
  ///
  /// In ar, this message translates to:
  /// **'مثال: 2500'**
  String get designAreaHint;

  /// No description provided for @designAreaError.
  ///
  /// In ar, this message translates to:
  /// **'أدخل رقماً أكبر من صفر'**
  String get designAreaError;

  /// No description provided for @designWaterTitle.
  ///
  /// In ar, this message translates to:
  /// **'ري اليوم'**
  String get designWaterTitle;

  /// No description provided for @designWaterBody.
  ///
  /// In ar, this message translates to:
  /// **'مثال توضيحي لبطاقة الري.'**
  String get designWaterBody;

  /// No description provided for @designWarnTitle.
  ///
  /// In ar, this message translates to:
  /// **'تحذير من الأرصاد'**
  String get designWarnTitle;

  /// No description provided for @designWarnBody.
  ///
  /// In ar, this message translates to:
  /// **'مثال توضيحي: رياح نشطة غداً، أجّل الرش.'**
  String get designWarnBody;

  /// No description provided for @designHeatTitle.
  ///
  /// In ar, this message translates to:
  /// **'موجة حر'**
  String get designHeatTitle;

  /// No description provided for @designHeatBody.
  ///
  /// In ar, this message translates to:
  /// **'مثال توضيحي: ارتفاع الحرارة يزيد حاجة النبات للماء.'**
  String get designHeatBody;

  /// No description provided for @accountTitle.
  ///
  /// In ar, this message translates to:
  /// **'حسابي'**
  String get accountTitle;

  /// No description provided for @accountEntry.
  ///
  /// In ar, this message translates to:
  /// **'حسابي'**
  String get accountEntry;

  /// No description provided for @accountEntrySignedOut.
  ///
  /// In ar, this message translates to:
  /// **'غير مسجّل: بياناتك محفوظة على هذا الجهاز'**
  String get accountEntrySignedOut;

  /// No description provided for @accountEntrySignedIn.
  ///
  /// In ar, this message translates to:
  /// **'مسجّل باسم {email}'**
  String accountEntrySignedIn(String email);

  /// No description provided for @accountOffline.
  ///
  /// In ar, this message translates to:
  /// **'الحساب يحتاج اتصالاً بخادم التطبيق، وهو غير مفعّل في هذه النسخة. كل ما تدخله محفوظ على جهازك ويعمل دون إنترنت.'**
  String get accountOffline;

  /// No description provided for @accountSignedInAs.
  ///
  /// In ar, this message translates to:
  /// **'أنت مسجّل الدخول بالبريد'**
  String get accountSignedInAs;

  /// No description provided for @accountWhatIsSaved.
  ///
  /// In ar, this message translates to:
  /// **'عند إضافة مزرعتك تُحفظ في حسابك، فتجدها على أي جهاز تسجّل منه. لا يرى أحد غيرك بيانات مزرعتك.'**
  String get accountWhatIsSaved;

  /// No description provided for @accountWhy.
  ///
  /// In ar, this message translates to:
  /// **'سجّل الدخول لتحفظ مزرعتك وجداولها في حسابك. التطبيق يعمل أيضاً دون حساب، وتبقى بياناتك على هذا الجهاز.'**
  String get accountWhy;

  /// No description provided for @accountCreate.
  ///
  /// In ar, this message translates to:
  /// **'حساب جديد'**
  String get accountCreate;

  /// No description provided for @accountPhoneLater.
  ///
  /// In ar, this message translates to:
  /// **'الدخول برقم الهاتف العُماني ورمز التحقق سيُضاف لاحقاً.'**
  String get accountPhoneLater;

  /// No description provided for @authWrongCredentials.
  ///
  /// In ar, this message translates to:
  /// **'البريد أو كلمة المرور غير صحيحة.'**
  String get authWrongCredentials;

  /// No description provided for @authEmailTaken.
  ///
  /// In ar, this message translates to:
  /// **'هذا البريد مسجّل من قبل. اختر «تسجيل الدخول».'**
  String get authEmailTaken;

  /// No description provided for @authWeakPassword.
  ///
  /// In ar, this message translates to:
  /// **'كلمة المرور يجب أن تكون {min} أحرف على الأقل.'**
  String authWeakPassword(int min);

  /// No description provided for @authInvalidEmail.
  ///
  /// In ar, this message translates to:
  /// **'اكتب بريداً إلكترونياً صحيحاً، مثل name@example.com'**
  String get authInvalidEmail;

  /// No description provided for @authNotConfirmed.
  ///
  /// In ar, this message translates to:
  /// **'أكّد بريدك أولاً من الرسالة التي أرسلناها لك.'**
  String get authNotConfirmed;

  /// No description provided for @authNetwork.
  ///
  /// In ar, this message translates to:
  /// **'تعذّر الاتصال. تأكد من الإنترنت وحاول مرة أخرى.'**
  String get authNetwork;

  /// No description provided for @authOther.
  ///
  /// In ar, this message translates to:
  /// **'حدث خطأ غير متوقع. حاول مرة أخرى.'**
  String get authOther;

  /// No description provided for @authCheckEmail.
  ///
  /// In ar, this message translates to:
  /// **'أرسلنا رسالة تأكيد إلى {email}. افتحها ثم سجّل الدخول.'**
  String authCheckEmail(String email);

  /// No description provided for @authResetSent.
  ///
  /// In ar, this message translates to:
  /// **'أرسلنا رابط تغيير كلمة المرور إلى {email}.'**
  String authResetSent(String email);

  /// No description provided for @authForgotPassword.
  ///
  /// In ar, this message translates to:
  /// **'نسيت كلمة المرور؟'**
  String get authForgotPassword;

  /// No description provided for @authPasswordHelp.
  ///
  /// In ar, this message translates to:
  /// **'{min} أحرف على الأقل'**
  String authPasswordHelp(int min);

  /// No description provided for @landS1Label.
  ///
  /// In ar, this message translates to:
  /// **'ملائم جداً'**
  String get landS1Label;

  /// No description provided for @landS2Label.
  ///
  /// In ar, this message translates to:
  /// **'ملائم'**
  String get landS2Label;

  /// No description provided for @landS3Label.
  ///
  /// In ar, this message translates to:
  /// **'ملائم بشروط'**
  String get landS3Label;

  /// No description provided for @landNLabel.
  ///
  /// In ar, this message translates to:
  /// **'غير ملائم'**
  String get landNLabel;

  /// No description provided for @suitYearTitle.
  ///
  /// In ar, this message translates to:
  /// **'الملاءمة على مدار السنة'**
  String get suitYearTitle;

  /// No description provided for @suitPeriodRange.
  ///
  /// In ar, this message translates to:
  /// **'من {from} إلى {to}'**
  String suitPeriodRange(String from, String to);

  /// No description provided for @suitPeriodSingle.
  ///
  /// In ar, this message translates to:
  /// **'في {month}'**
  String suitPeriodSingle(String month);

  /// No description provided for @suitPeriodJoin.
  ///
  /// In ar, this message translates to:
  /// **' و'**
  String get suitPeriodJoin;

  /// No description provided for @suitWhyAllYear.
  ///
  /// In ar, this message translates to:
  /// **'زراعة {crop} ملائمة هنا طوال السنة.'**
  String suitWhyAllYear(String crop);

  /// No description provided for @suitWhyAllYearBut.
  ///
  /// In ar, this message translates to:
  /// **'زراعة {crop} ممكنة هنا طوال السنة، لكن {reason}.'**
  String suitWhyAllYearBut(String crop, String reason);

  /// No description provided for @suitWhyMonths.
  ///
  /// In ar, this message translates to:
  /// **'زراعة {crop} ملائمة {period} فقط، لأن {reason}.'**
  String suitWhyMonths(String crop, String period, String reason);

  /// No description provided for @suitWhyConditional.
  ///
  /// In ar, this message translates to:
  /// **'زراعة {crop} ملائمة بشروط {period}، لأن {reason}.'**
  String suitWhyConditional(String crop, String period, String reason);

  /// No description provided for @suitWhyNever.
  ///
  /// In ar, this message translates to:
  /// **'زراعة {crop} غير ملائمة هنا في أي موعد، لأن {reason}.'**
  String suitWhyNever(String crop, String reason);

  /// No description provided for @reasonHeat.
  ///
  /// In ar, this message translates to:
  /// **'حرارة {month} هنا ({value}°) تتجاوز حد المحصول ({limit}°)'**
  String reasonHeat(String month, String value, String limit);

  /// No description provided for @reasonCold.
  ///
  /// In ar, this message translates to:
  /// **'برد {month} هنا ({value}°) أقل مما يتحمله المحصول ({limit}°)'**
  String reasonCold(String month, String value, String limit);

  /// No description provided for @reasonAltitude.
  ///
  /// In ar, this message translates to:
  /// **'الارتفاع هنا ({value} م) أعلى من حد المحصول ({limit} م)'**
  String reasonAltitude(String value, String limit);

  /// No description provided for @reasonSalinity.
  ///
  /// In ar, this message translates to:
  /// **'ملوحة التربة أو الماء ({value}) تتجاوز ما يتحمله المحصول ({limit}) فينقص الإنتاج'**
  String reasonSalinity(String value, String limit);

  /// No description provided for @reasonPhHigh.
  ///
  /// In ar, this message translates to:
  /// **'قلوية التربة (pH {value}) أعلى من حد المحصول ({limit})'**
  String reasonPhHigh(String value, String limit);

  /// No description provided for @reasonPhLow.
  ///
  /// In ar, this message translates to:
  /// **'حموضة التربة (pH {value}) أقل من حد المحصول ({limit})'**
  String reasonPhLow(String value, String limit);

  /// No description provided for @reasonTexture.
  ///
  /// In ar, this message translates to:
  /// **'قوام التربة هنا ليس من القوام المناسب للمحصول'**
  String get reasonTexture;

  /// No description provided for @reasonChill.
  ///
  /// In ar, this message translates to:
  /// **'ساعات البرودة في الشتاء هنا ({value}) أقل من حاجة المحصول ({limit})'**
  String reasonChill(String value, String limit);

  /// No description provided for @fieldTrialBadge.
  ///
  /// In ar, this message translates to:
  /// **'يحتاج تجربة ميدانية'**
  String get fieldTrialBadge;

  /// No description provided for @fieldTrialNote.
  ///
  /// In ar, this message translates to:
  /// **'لم تُنشر بعد تجارب عُمانية تثبت نجاح هذا المحصول؛ ابدأ بمساحة صغيرة واستشر مهندس الإرشاد.'**
  String get fieldTrialNote;

  /// No description provided for @suitUnknownFactors.
  ///
  /// In ar, this message translates to:
  /// **'لم يدخل في الحكم لعدم توفر بياناته: {factors}'**
  String suitUnknownFactors(String factors);

  /// No description provided for @factorChill.
  ///
  /// In ar, this message translates to:
  /// **'ساعات البرودة'**
  String get factorChill;

  /// No description provided for @factorSalinity.
  ///
  /// In ar, this message translates to:
  /// **'الملوحة'**
  String get factorSalinity;

  /// No description provided for @factorPh.
  ///
  /// In ar, this message translates to:
  /// **'حموضة التربة'**
  String get factorPh;

  /// No description provided for @factorTexture.
  ///
  /// In ar, this message translates to:
  /// **'قوام التربة'**
  String get factorTexture;

  /// No description provided for @factorAltitude.
  ///
  /// In ar, this message translates to:
  /// **'الارتفاع'**
  String get factorAltitude;

  /// No description provided for @factorTemperature.
  ///
  /// In ar, this message translates to:
  /// **'الحرارة'**
  String get factorTemperature;

  /// No description provided for @suitPeriodAllYear.
  ///
  /// In ar, this message translates to:
  /// **'طوال السنة'**
  String get suitPeriodAllYear;

  /// No description provided for @suitPlantingIn.
  ///
  /// In ar, this message translates to:
  /// **'الزراعة في {month}'**
  String suitPlantingIn(String month);

  /// No description provided for @suitMonthNoLimit.
  ///
  /// In ar, this message translates to:
  /// **'لا يوجد عامل يحدّ من الزراعة في هذا الشهر'**
  String get suitMonthNoLimit;

  /// No description provided for @jTitle.
  ///
  /// In ar, this message translates to:
  /// **'إضافة مزرعة'**
  String get jTitle;

  /// No description provided for @jStep.
  ///
  /// In ar, this message translates to:
  /// **'الخطوة {n} من {total}'**
  String jStep(String n, String total);

  /// No description provided for @jNext.
  ///
  /// In ar, this message translates to:
  /// **'التالي'**
  String get jNext;

  /// No description provided for @jBack.
  ///
  /// In ar, this message translates to:
  /// **'السابق'**
  String get jBack;

  /// No description provided for @jSave.
  ///
  /// In ar, this message translates to:
  /// **'احفظ المزرعة'**
  String get jSave;

  /// No description provided for @jLocTitle.
  ///
  /// In ar, this message translates to:
  /// **'أين مزرعتك؟'**
  String get jLocTitle;

  /// No description provided for @jLocHint.
  ///
  /// In ar, this message translates to:
  /// **'اضغط على مكان المزرعة في الخريطة، أو استخدم موقعك الحالي.'**
  String get jLocHint;

  /// No description provided for @jMyLocation.
  ///
  /// In ar, this message translates to:
  /// **'موقعي الحالي'**
  String get jMyLocation;

  /// No description provided for @jLocFailed.
  ///
  /// In ar, this message translates to:
  /// **'تعذّر تحديد موقعك. اضغط على الخريطة بدلاً من ذلك.'**
  String get jLocFailed;

  /// No description provided for @jOutsideOman.
  ///
  /// In ar, this message translates to:
  /// **'هذه النقطة خارج عُمان. التطبيق مخصص لمزارع عُمان.'**
  String get jOutsideOman;

  /// No description provided for @jPlaceNear.
  ///
  /// In ar, this message translates to:
  /// **'قرب {place}'**
  String jPlaceNear(String place);

  /// No description provided for @jAreaTitle.
  ///
  /// In ar, this message translates to:
  /// **'ما مساحة القطعة؟'**
  String get jAreaTitle;

  /// No description provided for @jDraw.
  ///
  /// In ar, this message translates to:
  /// **'ارسم الحدود'**
  String get jDraw;

  /// No description provided for @jType.
  ///
  /// In ar, this message translates to:
  /// **'اكتب المساحة'**
  String get jType;

  /// No description provided for @jDrawHint.
  ///
  /// In ar, this message translates to:
  /// **'اضغط على أركان القطعة واحداً بعد الآخر حولها.'**
  String get jDrawHint;

  /// No description provided for @jUndo.
  ///
  /// In ar, this message translates to:
  /// **'تراجع'**
  String get jUndo;

  /// No description provided for @jClear.
  ///
  /// In ar, this message translates to:
  /// **'امسح'**
  String get jClear;

  /// No description provided for @jAreaM2.
  ///
  /// In ar, this message translates to:
  /// **'المساحة بالمتر المربع'**
  String get jAreaM2;

  /// No description provided for @jAreaIs.
  ///
  /// In ar, this message translates to:
  /// **'المساحة: {area}'**
  String jAreaIs(String area);

  /// No description provided for @jCornersNeeded.
  ///
  /// In ar, this message translates to:
  /// **'أضف ثلاثة أركان على الأقل.'**
  String get jCornersNeeded;

  /// No description provided for @jBoundaryCrosses.
  ///
  /// In ar, this message translates to:
  /// **'الحدود تتقاطع؛ اضغط الأركان بالترتيب حول القطعة.'**
  String get jBoundaryCrosses;

  /// No description provided for @jBoundaryTooBig.
  ///
  /// In ar, this message translates to:
  /// **'القطعة كبيرة جداً؛ ارسم قطعة واحدة في كل مرة.'**
  String get jBoundaryTooBig;

  /// No description provided for @jAreaInvalid.
  ///
  /// In ar, this message translates to:
  /// **'اكتب مساحة أكبر من صفر.'**
  String get jAreaInvalid;

  /// No description provided for @jCropTitle.
  ///
  /// In ar, this message translates to:
  /// **'ماذا تزرع؟'**
  String get jCropTitle;

  /// No description provided for @jSuggest.
  ///
  /// In ar, this message translates to:
  /// **'اقترح لي'**
  String get jSuggest;

  /// No description provided for @jSuggestNote.
  ///
  /// In ar, this message translates to:
  /// **'مرتبة حسب ملاءمتها للزراعة في موقع مزرعتك هذا الشهر.'**
  String get jSuggestNote;

  /// No description provided for @jNoSuggest.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد محاصيل ملائمة للزراعة هذا الشهر في هذا الموقع.'**
  String get jNoSuggest;

  /// No description provided for @jAllCrops.
  ///
  /// In ar, this message translates to:
  /// **'كل المحاصيل'**
  String get jAllCrops;

  /// No description provided for @jSearchCrop.
  ///
  /// In ar, this message translates to:
  /// **'ابحث عن محصول'**
  String get jSearchCrop;

  /// No description provided for @jPlantedOn.
  ///
  /// In ar, this message translates to:
  /// **'تاريخ الزراعة: {date}'**
  String jPlantedOn(String date);

  /// No description provided for @jChangeDate.
  ///
  /// In ar, this message translates to:
  /// **'غيّر التاريخ'**
  String get jChangeDate;

  /// No description provided for @jIrrTitle.
  ///
  /// In ar, this message translates to:
  /// **'كيف تسقي؟'**
  String get jIrrTitle;

  /// No description provided for @irrDrip.
  ///
  /// In ar, this message translates to:
  /// **'تنقيط'**
  String get irrDrip;

  /// No description provided for @irrBubbler.
  ///
  /// In ar, this message translates to:
  /// **'نافورات (ببلر)'**
  String get irrBubbler;

  /// No description provided for @irrSprinkler.
  ///
  /// In ar, this message translates to:
  /// **'رشاشات'**
  String get irrSprinkler;

  /// No description provided for @irrFlood.
  ///
  /// In ar, this message translates to:
  /// **'غمر أو أحواض'**
  String get irrFlood;

  /// No description provided for @irrFalaj.
  ///
  /// In ar, this message translates to:
  /// **'فلج'**
  String get irrFalaj;

  /// No description provided for @jSoilTitle.
  ///
  /// In ar, this message translates to:
  /// **'التربة والماء'**
  String get jSoilTitle;

  /// No description provided for @jSoilOptional.
  ///
  /// In ar, this message translates to:
  /// **'اختياري: كل معلومة تزيد دقة الجداول.'**
  String get jSoilOptional;

  /// No description provided for @jSoilDontKnow.
  ///
  /// In ar, this message translates to:
  /// **'لا أعرف'**
  String get jSoilDontKnow;

  /// No description provided for @jSoilDontKnowNote.
  ///
  /// In ar, this message translates to:
  /// **'سنقرأ تربة موقعك من الخريطة، والنتائج تقديرية.'**
  String get jSoilDontKnowNote;

  /// No description provided for @jSoilSimple.
  ///
  /// In ar, this message translates to:
  /// **'وصف بسيط'**
  String get jSoilSimple;

  /// No description provided for @jSoilLab.
  ///
  /// In ar, this message translates to:
  /// **'تحليل مختبر'**
  String get jSoilLab;

  /// No description provided for @jHandTitle.
  ///
  /// In ar, this message translates to:
  /// **'خذ قبضة من التربة المبللة وافركها بين أصابعك:'**
  String get jHandTitle;

  /// No description provided for @jHandSandy.
  ///
  /// In ar, this message translates to:
  /// **'خشنة ولا تتماسك (رملية)'**
  String get jHandSandy;

  /// No description provided for @jHandLoamy.
  ///
  /// In ar, this message translates to:
  /// **'ناعمة وتتماسك قليلاً (طميية)'**
  String get jHandLoamy;

  /// No description provided for @jHandClayey.
  ///
  /// In ar, this message translates to:
  /// **'لزجة وتتشكل كالعجين (طينية)'**
  String get jHandClayey;

  /// No description provided for @jGravel.
  ///
  /// In ar, this message translates to:
  /// **'فيها حصى'**
  String get jGravel;

  /// No description provided for @jSaltCrust.
  ///
  /// In ar, this message translates to:
  /// **'قشرة ملح بيضاء على السطح'**
  String get jSaltCrust;

  /// No description provided for @jInfilTitle.
  ///
  /// In ar, this message translates to:
  /// **'صبّ دلو ماء: كم يحتاج ليتشرّب؟'**
  String get jInfilTitle;

  /// No description provided for @jInfilFast.
  ///
  /// In ar, this message translates to:
  /// **'دقيقة أو أقل'**
  String get jInfilFast;

  /// No description provided for @jInfilMedium.
  ///
  /// In ar, this message translates to:
  /// **'بضع دقائق'**
  String get jInfilMedium;

  /// No description provided for @jInfilSlow.
  ///
  /// In ar, this message translates to:
  /// **'يبقى طويلاً'**
  String get jInfilSlow;

  /// No description provided for @jLabSand.
  ///
  /// In ar, this message translates to:
  /// **'الرمل %'**
  String get jLabSand;

  /// No description provided for @jLabSilt.
  ///
  /// In ar, this message translates to:
  /// **'السلت %'**
  String get jLabSilt;

  /// No description provided for @jLabClay.
  ///
  /// In ar, this message translates to:
  /// **'الطين %'**
  String get jLabClay;

  /// No description provided for @jLabEc.
  ///
  /// In ar, this message translates to:
  /// **'ملوحة التربة EC (dS/m)'**
  String get jLabEc;

  /// No description provided for @jLabPh.
  ///
  /// In ar, this message translates to:
  /// **'حموضة التربة pH'**
  String get jLabPh;

  /// No description provided for @jLabOm.
  ///
  /// In ar, this message translates to:
  /// **'المادة العضوية %'**
  String get jLabOm;

  /// No description provided for @jLabSum.
  ///
  /// In ar, this message translates to:
  /// **'مجموع الرمل والسلت والطين يجب أن يقارب 100.'**
  String get jLabSum;

  /// No description provided for @jLabRange.
  ///
  /// In ar, this message translates to:
  /// **'قيمة غير معقولة؛ راجعها من التقرير.'**
  String get jLabRange;

  /// No description provided for @jWaterTitle.
  ///
  /// In ar, this message translates to:
  /// **'مصدر ماء الري'**
  String get jWaterTitle;

  /// No description provided for @srcWell.
  ///
  /// In ar, this message translates to:
  /// **'بئر'**
  String get srcWell;

  /// No description provided for @srcFalaj.
  ///
  /// In ar, this message translates to:
  /// **'فلج'**
  String get srcFalaj;

  /// No description provided for @srcMunicipal.
  ///
  /// In ar, this message translates to:
  /// **'بلدية'**
  String get srcMunicipal;

  /// No description provided for @srcDesalinated.
  ///
  /// In ar, this message translates to:
  /// **'محلاة'**
  String get srcDesalinated;

  /// No description provided for @srcOther.
  ///
  /// In ar, this message translates to:
  /// **'أخرى'**
  String get srcOther;

  /// No description provided for @jWaterEc.
  ///
  /// In ar, this message translates to:
  /// **'ملوحة الماء EC (dS/m) من جهاز القياس'**
  String get jWaterEc;

  /// No description provided for @jWaterEcNote.
  ///
  /// In ar, this message translates to:
  /// **'إن لم تعرفها اتركها فارغة، لكن قياسها مهم خاصة في الباطنة.'**
  String get jWaterEcNote;

  /// No description provided for @jDoneTitle.
  ///
  /// In ar, this message translates to:
  /// **'مزرعتك جاهزة'**
  String get jDoneTitle;

  /// No description provided for @jName.
  ///
  /// In ar, this message translates to:
  /// **'اسم المزرعة'**
  String get jName;

  /// No description provided for @jDefaultName.
  ///
  /// In ar, this message translates to:
  /// **'مزرعتي'**
  String get jDefaultName;

  /// No description provided for @jTodayWater.
  ///
  /// In ar, this message translates to:
  /// **'ماء اليوم لكامل القطعة'**
  String get jTodayWater;

  /// No description provided for @jLitres.
  ///
  /// In ar, this message translates to:
  /// **'{n} لتر'**
  String jLitres(String n);

  /// No description provided for @jEveryDays.
  ///
  /// In ar, this message translates to:
  /// **'رية كل {n} أيام، {litres} لتر في كل رية'**
  String jEveryDays(String n, String litres);

  /// No description provided for @jEveryDay.
  ///
  /// In ar, this message translates to:
  /// **'رية كل يوم'**
  String get jEveryDay;

  /// No description provided for @jSplit.
  ///
  /// In ar, this message translates to:
  /// **'التربة رملية: قسّم الرية إلى نصفين، صباحاً ومساءً.'**
  String get jSplit;

  /// No description provided for @jNoKc.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد بعد بيانات الاحتياج المائي لهذا المحصول، فلن نخمّن رقماً.'**
  String get jNoKc;

  /// No description provided for @jHow.
  ///
  /// In ar, this message translates to:
  /// **'كيف حُسبت؟'**
  String get jHow;

  /// No description provided for @jConfidence.
  ///
  /// In ar, this message translates to:
  /// **'درجة الثقة: {level}'**
  String jConfidence(String level);

  /// No description provided for @confEstimate.
  ///
  /// In ar, this message translates to:
  /// **'تقديرية'**
  String get confEstimate;

  /// No description provided for @confMedium.
  ///
  /// In ar, this message translates to:
  /// **'متوسطة'**
  String get confMedium;

  /// No description provided for @confPrecise.
  ///
  /// In ar, this message translates to:
  /// **'دقيقة'**
  String get confPrecise;

  /// No description provided for @jEstimateNote.
  ///
  /// In ar, this message translates to:
  /// **'حُسب اليوم من متوسطات الحرارة الشهرية لموقعك، ويصبح أدق عند ربط الطقس اليومي.'**
  String get jEstimateNote;

  /// No description provided for @jSavedLocal.
  ///
  /// In ar, this message translates to:
  /// **'حُفظت المزرعة في هاتفك.'**
  String get jSavedLocal;

  /// No description provided for @jSavedSynced.
  ///
  /// In ar, this message translates to:
  /// **'حُفظت المزرعة في هاتفك وفي حسابك.'**
  String get jSavedSynced;

  /// No description provided for @farmAddJourney.
  ///
  /// In ar, this message translates to:
  /// **'أضف مزرعتك'**
  String get farmAddJourney;

  /// No description provided for @farmAddJourneyNote.
  ///
  /// In ar, this message translates to:
  /// **'أقل من دقيقتين: الموقع، المساحة، المحصول، الري.'**
  String get farmAddJourneyNote;

  /// No description provided for @farmMyFarms.
  ///
  /// In ar, this message translates to:
  /// **'مزارعي'**
  String get farmMyFarms;

  /// No description provided for @farmArea.
  ///
  /// In ar, this message translates to:
  /// **'{area} م² ({feddan} فدان)'**
  String farmArea(String area, String feddan);

  /// No description provided for @wTitle.
  ///
  /// In ar, this message translates to:
  /// **'طقس مزرعتك اليوم'**
  String get wTitle;

  /// No description provided for @wMaxMin.
  ///
  /// In ar, this message translates to:
  /// **'العظمى {max}° · الصغرى {min}°'**
  String wMaxMin(String max, String min);

  /// No description provided for @wHumidity.
  ///
  /// In ar, this message translates to:
  /// **'الرطوبة {n}%'**
  String wHumidity(String n);

  /// No description provided for @wWind.
  ///
  /// In ar, this message translates to:
  /// **'الرياح {n} كم/س'**
  String wWind(String n);

  /// No description provided for @wRain.
  ///
  /// In ar, this message translates to:
  /// **'مطر {n} مم'**
  String wRain(String n);

  /// No description provided for @wNoRain.
  ///
  /// In ar, this message translates to:
  /// **'لا مطر'**
  String get wNoRain;

  /// No description provided for @wSourceOpen.
  ///
  /// In ar, this message translates to:
  /// **'المصدر: Open-Meteo (مصدر احتياطي مفتوح)'**
  String get wSourceOpen;

  /// No description provided for @wSourceOman.
  ///
  /// In ar, this message translates to:
  /// **'المصدر: الأرصاد العُمانية'**
  String get wSourceOman;

  /// No description provided for @wStale.
  ///
  /// In ar, this message translates to:
  /// **'دون إنترنت: آخر تحديث {when}'**
  String wStale(String when);

  /// No description provided for @wOfficial.
  ///
  /// In ar, this message translates to:
  /// **'التنبيهات الرسمية من الأرصاد العُمانية فقط'**
  String get wOfficial;

  /// No description provided for @wOfficialOpen.
  ///
  /// In ar, this message translates to:
  /// **'افتح تنبيهات الأرصاد العُمانية'**
  String get wOfficialOpen;

  /// No description provided for @wNoLocation.
  ///
  /// In ar, this message translates to:
  /// **'حدّد موقع مزرعتك لترى طقسها.'**
  String get wNoLocation;

  /// No description provided for @wUnavailable.
  ///
  /// In ar, this message translates to:
  /// **'تعذّر جلب الطقس الآن. سنحاول لاحقاً.'**
  String get wUnavailable;

  /// No description provided for @wRetry.
  ///
  /// In ar, this message translates to:
  /// **'أعد المحاولة'**
  String get wRetry;

  /// No description provided for @waterNeedPlain.
  ///
  /// In ar, this message translates to:
  /// **'يتغير احتياج المحصول للماء مع مراحل نموه. ترى كميات الري باللترات في جدول مزرعتك.'**
  String get waterNeedPlain;

  /// No description provided for @sTitle.
  ///
  /// In ar, this message translates to:
  /// **'جدول الري'**
  String get sTitle;

  /// No description provided for @sTodayWater.
  ///
  /// In ar, this message translates to:
  /// **'اسقِ اليوم {litres} لتر'**
  String sTodayWater(String litres);

  /// No description provided for @sTodayMinutes.
  ///
  /// In ar, this message translates to:
  /// **'شغّل المضخة {minutes} دقيقة'**
  String sTodayMinutes(String minutes);

  /// No description provided for @sNoFlow.
  ///
  /// In ar, this message translates to:
  /// **'أدخل تدفق نظام الري لمعرفة الدقائق'**
  String get sNoFlow;

  /// No description provided for @sNoToday.
  ///
  /// In ar, this message translates to:
  /// **'لا ري اليوم. الرية القادمة {date}: {litres} لتر'**
  String sNoToday(String date, String litres);

  /// No description provided for @sDone.
  ///
  /// In ar, this message translates to:
  /// **'تم الري'**
  String get sDone;

  /// No description provided for @sDoneToday.
  ///
  /// In ar, this message translates to:
  /// **'سُجّل: تم الري اليوم'**
  String get sDoneToday;

  /// No description provided for @sUndo.
  ///
  /// In ar, this message translates to:
  /// **'تراجع'**
  String get sUndo;

  /// No description provided for @sCovers.
  ///
  /// In ar, this message translates to:
  /// **'تكفي {n} أيام'**
  String sCovers(String n);

  /// No description provided for @sEveryDay.
  ///
  /// In ar, this message translates to:
  /// **'يومياً'**
  String get sEveryDay;

  /// No description provided for @sNoPlan.
  ///
  /// In ar, this message translates to:
  /// **'لا يمكن حساب جدول لهذا المحصول بعد: بيانات احتياجه المائي غير متوفرة.'**
  String get sNoPlan;

  /// No description provided for @sNoCrop.
  ///
  /// In ar, this message translates to:
  /// **'أضف محصولاً لهذه المزرعة ليظهر جدول الري.'**
  String get sNoCrop;

  /// No description provided for @sFlow.
  ///
  /// In ar, this message translates to:
  /// **'تدفق نظام الري (لتر/ساعة)'**
  String get sFlow;

  /// No description provided for @sFlowHelp.
  ///
  /// In ar, this message translates to:
  /// **'مجموع تدفق كل النقاطات أو الرشاشات في القطعة. مثال: 500 نقاطة × 4 لتر/ساعة = 2000.'**
  String get sFlowHelp;

  /// No description provided for @sSave.
  ///
  /// In ar, this message translates to:
  /// **'احفظ'**
  String get sSave;

  /// No description provided for @sForecastNote.
  ///
  /// In ar, this message translates to:
  /// **'الأيام السبعة الأولى من توقعات الطقس، وما بعدها من متوسطات الموقع الشهرية.'**
  String get sForecastNote;

  /// No description provided for @sOpen.
  ///
  /// In ar, this message translates to:
  /// **'افتح جدول الري'**
  String get sOpen;

  /// No description provided for @sSplitShort.
  ///
  /// In ar, this message translates to:
  /// **'على دفعتين'**
  String get sSplitShort;

  /// No description provided for @rTitle.
  ///
  /// In ar, this message translates to:
  /// **'ري اليوم'**
  String get rTitle;

  /// No description provided for @rLine.
  ///
  /// In ar, this message translates to:
  /// **'{farm}: {litres} لتر'**
  String rLine(String farm, String litres);

  /// No description provided for @rSection.
  ///
  /// In ar, this message translates to:
  /// **'تذكير الري'**
  String get rSection;

  /// No description provided for @rEnabled.
  ///
  /// In ar, this message translates to:
  /// **'ذكّرني كل يوم فيه ري'**
  String get rEnabled;

  /// No description provided for @rAt.
  ///
  /// In ar, this message translates to:
  /// **'وقت التذكير'**
  String get rAt;

  /// No description provided for @rQuiet.
  ///
  /// In ar, this message translates to:
  /// **'أوقات الهدوء: من {from} إلى {to}'**
  String rQuiet(String from, String to);

  /// No description provided for @rQuietFrom.
  ///
  /// In ar, this message translates to:
  /// **'بداية الهدوء'**
  String get rQuietFrom;

  /// No description provided for @rQuietTo.
  ///
  /// In ar, this message translates to:
  /// **'نهاية الهدوء'**
  String get rQuietTo;

  /// No description provided for @rMoved.
  ///
  /// In ar, this message translates to:
  /// **'الوقت داخل أوقات الهدوء؛ سيصل التذكير الساعة {time}.'**
  String rMoved(String time);

  /// No description provided for @rWebNote.
  ///
  /// In ar, this message translates to:
  /// **'التذكيرات تعمل في تطبيق الهاتف، لا في المتصفح.'**
  String get rWebNote;

  /// No description provided for @rDenied.
  ///
  /// In ar, this message translates to:
  /// **'لم يُسمح بالإشعارات. فعّلها من إعدادات الهاتف.'**
  String get rDenied;

  /// No description provided for @unitM2.
  ///
  /// In ar, this message translates to:
  /// **'م²'**
  String get unitM2;

  /// No description provided for @listSep.
  ///
  /// In ar, this message translates to:
  /// **'، '**
  String get listSep;

  /// No description provided for @jForecastNote.
  ///
  /// In ar, this message translates to:
  /// **'حُسب من توقعات طقس اليوم لموقع مزرعتك.'**
  String get jForecastNote;

  /// No description provided for @jTexture.
  ///
  /// In ar, this message translates to:
  /// **'قوام التربة'**
  String get jTexture;

  /// No description provided for @jTextureFromLab.
  ///
  /// In ar, this message translates to:
  /// **'محسوب من نسب الرمل والسلت والطين'**
  String get jTextureFromLab;

  /// No description provided for @jTextureHelp.
  ///
  /// In ar, this message translates to:
  /// **'اختره من تقرير المختبر، أو أدخل نسب الرمل والسلت والطين فيُحسب تلقائياً.'**
  String get jTextureHelp;

  /// No description provided for @tex_sand.
  ///
  /// In ar, this message translates to:
  /// **'رملية'**
  String get tex_sand;

  /// No description provided for @tex_loamySand.
  ///
  /// In ar, this message translates to:
  /// **'رملية طميية'**
  String get tex_loamySand;

  /// No description provided for @tex_sandyLoam.
  ///
  /// In ar, this message translates to:
  /// **'طميية رملية'**
  String get tex_sandyLoam;

  /// No description provided for @tex_loam.
  ///
  /// In ar, this message translates to:
  /// **'طميية'**
  String get tex_loam;

  /// No description provided for @tex_siltLoam.
  ///
  /// In ar, this message translates to:
  /// **'طميية سلتية'**
  String get tex_siltLoam;

  /// No description provided for @tex_silt.
  ///
  /// In ar, this message translates to:
  /// **'سلتية'**
  String get tex_silt;

  /// No description provided for @tex_sandyClayLoam.
  ///
  /// In ar, this message translates to:
  /// **'طميية طينية رملية'**
  String get tex_sandyClayLoam;

  /// No description provided for @tex_clayLoam.
  ///
  /// In ar, this message translates to:
  /// **'طميية طينية'**
  String get tex_clayLoam;

  /// No description provided for @tex_siltyClayLoam.
  ///
  /// In ar, this message translates to:
  /// **'طميية طينية سلتية'**
  String get tex_siltyClayLoam;

  /// No description provided for @tex_sandyClay.
  ///
  /// In ar, this message translates to:
  /// **'طينية رملية'**
  String get tex_sandyClay;

  /// No description provided for @tex_siltyClay.
  ///
  /// In ar, this message translates to:
  /// **'طينية سلتية'**
  String get tex_siltyClay;

  /// No description provided for @tex_clay.
  ///
  /// In ar, this message translates to:
  /// **'طينية'**
  String get tex_clay;

  /// No description provided for @fTitle.
  ///
  /// In ar, this message translates to:
  /// **'جدول التسميد'**
  String get fTitle;

  /// No description provided for @fOpen.
  ///
  /// In ar, this message translates to:
  /// **'جدول التسميد'**
  String get fOpen;

  /// No description provided for @fMethodFertigation.
  ///
  /// In ar, this message translates to:
  /// **'التسميد مع ماء الري'**
  String get fMethodFertigation;

  /// No description provided for @fMethodBroadcast.
  ///
  /// In ar, this message translates to:
  /// **'نثر السماد على التربة'**
  String get fMethodBroadcast;

  /// No description provided for @fYield.
  ///
  /// In ar, this message translates to:
  /// **'الإنتاج المتوقع (طن/هكتار)'**
  String get fYield;

  /// No description provided for @fYieldOman.
  ///
  /// In ar, this message translates to:
  /// **'متوسط عُمان {value} طن/هكتار (الكتاب الإحصائي). عدّله إن كان إنتاجك مختلفاً.'**
  String fYieldOman(String value);

  /// No description provided for @fYieldMine.
  ///
  /// In ar, this message translates to:
  /// **'إنتاجك المتوقع: {value} طن/هكتار'**
  String fYieldMine(String value);

  /// No description provided for @fTrees.
  ///
  /// In ar, this message translates to:
  /// **'عدد الأشجار أو النخيل'**
  String get fTrees;

  /// No description provided for @fTreeAge.
  ///
  /// In ar, this message translates to:
  /// **'عمرها بالسنوات'**
  String get fTreeAge;

  /// No description provided for @fNoCrop.
  ///
  /// In ar, this message translates to:
  /// **'أضف محصولاً لهذه المزرعة ليظهر جدول التسميد.'**
  String get fNoCrop;

  /// No description provided for @fNoData.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد بعد بيانات احتياج سماد لهذا المحصول من مصدر موثق، فلن نخمّن.'**
  String get fNoData;

  /// No description provided for @fNeedsYield.
  ///
  /// In ar, this message translates to:
  /// **'أدخل الإنتاج المتوقع لحساب الجدول.'**
  String get fNeedsYield;

  /// No description provided for @fNeedsTrees.
  ///
  /// In ar, this message translates to:
  /// **'أدخل عدد الأشجار وعمرها لحساب الجدول.'**
  String get fNeedsTrees;

  /// No description provided for @fSoilTest.
  ///
  /// In ar, this message translates to:
  /// **'تحليل التربة والماء'**
  String get fSoilTest;

  /// No description provided for @fSoilNone.
  ///
  /// In ar, this message translates to:
  /// **'بدون تحليل: الكميات تقديرية. التحليل يقلل السماد غالباً.'**
  String get fSoilNone;

  /// No description provided for @fSoilHas.
  ///
  /// In ar, this message translates to:
  /// **'الفوسفور {p} · البوتاسيوم {k} ملغم/كغم'**
  String fSoilHas(String p, String k);

  /// No description provided for @fSoilP.
  ///
  /// In ar, this message translates to:
  /// **'الفوسفور المتاح (أولسن) ملغم/كغم'**
  String get fSoilP;

  /// No description provided for @fSoilK.
  ///
  /// In ar, this message translates to:
  /// **'البوتاسيوم المتبادل ملغم/كغم'**
  String get fSoilK;

  /// No description provided for @fWaterNo3.
  ///
  /// In ar, this message translates to:
  /// **'نيتروجين النترات في ماء الري ملغم/لتر'**
  String get fWaterNo3;

  /// No description provided for @fEnterTests.
  ///
  /// In ar, this message translates to:
  /// **'أدخل التحاليل'**
  String get fEnterTests;

  /// No description provided for @fSeason.
  ///
  /// In ar, this message translates to:
  /// **'كميات الموسم كله'**
  String get fSeason;

  /// No description provided for @fKg.
  ///
  /// In ar, this message translates to:
  /// **'{kg} كغم'**
  String fKg(String kg);

  /// No description provided for @fDose.
  ///
  /// In ar, this message translates to:
  /// **'دفعة {date}'**
  String fDose(String date);

  /// No description provided for @fDone.
  ///
  /// In ar, this message translates to:
  /// **'تم التسميد'**
  String get fDone;

  /// No description provided for @fDoneRecorded.
  ///
  /// In ar, this message translates to:
  /// **'سُجّل: تم التسميد'**
  String get fDoneRecorded;

  /// No description provided for @fWarnCaP.
  ///
  /// In ar, this message translates to:
  /// **'لا تخلط نترات الكالسيوم مع الفوسفات في خزان واحد: يترسب ويسد النقاطات.'**
  String get fWarnCaP;

  /// No description provided for @fWarnCaS.
  ///
  /// In ar, this message translates to:
  /// **'لا تخلط نترات الكالسيوم مع الكبريتات في خزان واحد.'**
  String get fWarnCaS;

  /// No description provided for @fCalcareous.
  ///
  /// In ar, this message translates to:
  /// **'تربتك جيرية: استخدم الحديد والزنك بصيغة مخلبية أو رشاً على الأوراق.'**
  String get fCalcareous;

  /// No description provided for @fLeafTest.
  ///
  /// In ar, this message translates to:
  /// **'للنخيل والأشجار: يُنصح بتحليل أوراق سنوي لتصحيح الجدول.'**
  String get fLeafTest;

  /// No description provided for @fReview.
  ///
  /// In ar, this message translates to:
  /// **'بعض القيم ما زالت قيد مراجعة المهندس الزراعي.'**
  String get fReview;

  /// No description provided for @fNext.
  ///
  /// In ar, this message translates to:
  /// **'التسميد القادم {date}: {what}'**
  String fNext(String date, String what);

  /// No description provided for @fPostponed.
  ///
  /// In ar, this message translates to:
  /// **'أُجّلت بسبب مطر متوقع'**
  String get fPostponed;

  /// No description provided for @fPast.
  ///
  /// In ar, this message translates to:
  /// **'فات موعدها'**
  String get fPast;

  /// No description provided for @rFertBuy.
  ///
  /// In ar, this message translates to:
  /// **'اشترِ لدفعة {date}: {what}'**
  String rFertBuy(String date, String what);

  /// No description provided for @rFertToday.
  ///
  /// In ar, this message translates to:
  /// **'سمّد اليوم: {what}'**
  String rFertToday(String what);

  /// No description provided for @rFertTitle.
  ///
  /// In ar, this message translates to:
  /// **'التسميد'**
  String get rFertTitle;

  /// No description provided for @productGeneric.
  ///
  /// In ar, this message translates to:
  /// **'نوع السماد'**
  String get productGeneric;

  /// No description provided for @productGenericHelp.
  ///
  /// In ar, this message translates to:
  /// **'ليظهر منتجك للمزارعين في جداول التسميد.'**
  String get productGenericHelp;

  /// No description provided for @productPackKg.
  ///
  /// In ar, this message translates to:
  /// **'وزن الكيس (كغم)'**
  String get productPackKg;

  /// No description provided for @invalidPack.
  ///
  /// In ar, this message translates to:
  /// **'وزن غير صحيح'**
  String get invalidPack;

  /// No description provided for @fBuyTitle.
  ///
  /// In ar, this message translates to:
  /// **'أين تشتري أسمدة الموسم'**
  String get fBuyTitle;

  /// No description provided for @fBuyNone.
  ///
  /// In ar, this message translates to:
  /// **'لم يُضِف أي محل هذا السماد في المتجر بعد.'**
  String get fBuyNone;

  /// No description provided for @fBuyOffline.
  ///
  /// In ar, this message translates to:
  /// **'المتجر يحتاج اتصالاً بالإنترنت.'**
  String get fBuyOffline;

  /// No description provided for @fBuyLine.
  ///
  /// In ar, this message translates to:
  /// **'{shop}: {packs} × كيس {pack} كغم = {cost} ر.ع'**
  String fBuyLine(String shop, String packs, String pack, String cost);

  /// No description provided for @fSeasonCost.
  ///
  /// In ar, this message translates to:
  /// **'تكلفة الموسم في أرخص المحلات: {cost} ر.ع'**
  String fSeasonCost(String cost);

  /// No description provided for @fSeasonCostPartial.
  ///
  /// In ar, this message translates to:
  /// **'(بعض الأسمدة بلا سعر في المتجر)'**
  String get fSeasonCostPartial;

  /// No description provided for @fOrderWhatsApp.
  ///
  /// In ar, this message translates to:
  /// **'اطلب من {shop} عبر واتساب'**
  String fOrderWhatsApp(String shop);

  /// No description provided for @fOrderMessage.
  ///
  /// In ar, this message translates to:
  /// **'السلام عليكم، أرغب في طلب أسمدة الموسم:\n{items}\nمن تطبيق مزارع عُمان.'**
  String fOrderMessage(String items);

  /// No description provided for @pAi.
  ///
  /// In ar, this message translates to:
  /// **'المادة الفعالة (كما في الملصق)'**
  String get pAi;

  /// No description provided for @pBanned.
  ///
  /// In ar, this message translates to:
  /// **'هذا المبيد محظور في عُمان (القرار الوزاري 160/2023) ولا يمكن عرضه.'**
  String get pBanned;

  /// No description provided for @pDose.
  ///
  /// In ar, this message translates to:
  /// **'الجرعة من الملصق'**
  String get pDose;

  /// No description provided for @pPerLitre.
  ///
  /// In ar, this message translates to:
  /// **'لكل لتر ماء (مل أو غم)'**
  String get pPerLitre;

  /// No description provided for @pPerHa.
  ///
  /// In ar, this message translates to:
  /// **'لكل هكتار (مل أو غم)'**
  String get pPerHa;

  /// No description provided for @pPhi.
  ///
  /// In ar, this message translates to:
  /// **'فترة الأمان قبل الحصاد (أيام)'**
  String get pPhi;

  /// No description provided for @pRei.
  ///
  /// In ar, this message translates to:
  /// **'منع دخول الحقل بعد الرش (ساعات)'**
  String get pRei;

  /// No description provided for @pRainFree.
  ///
  /// In ar, this message translates to:
  /// **'ساعات بلا مطر بعد الرش'**
  String get pRainFree;

  /// No description provided for @pMoa.
  ///
  /// In ar, this message translates to:
  /// **'مجموعة IRAC أو FRAC'**
  String get pMoa;

  /// No description provided for @pPackSize.
  ///
  /// In ar, this message translates to:
  /// **'حجم العبوة'**
  String get pPackSize;

  /// No description provided for @pLabelNote.
  ///
  /// In ar, this message translates to:
  /// **'تُكتب كما في ملصق العبوة؛ التطبيق لا يغيّر الجرعة.'**
  String get pLabelNote;

  /// No description provided for @spTitle.
  ///
  /// In ar, this message translates to:
  /// **'الرش والوقاية'**
  String get spTitle;

  /// No description provided for @spOpen.
  ///
  /// In ar, this message translates to:
  /// **'الرش'**
  String get spOpen;

  /// No description provided for @spAdd.
  ///
  /// In ar, this message translates to:
  /// **'أضف رشة'**
  String get spAdd;

  /// No description provided for @spNone.
  ///
  /// In ar, this message translates to:
  /// **'لا رشات مسجلة. المكافحة المتكاملة: راقب الآفة أولاً، وارشّ فقط عند الحاجة.'**
  String get spNone;

  /// No description provided for @spPest.
  ///
  /// In ar, this message translates to:
  /// **'الآفة أو المرض'**
  String get spPest;

  /// No description provided for @spProduct.
  ///
  /// In ar, this message translates to:
  /// **'المبيد'**
  String get spProduct;

  /// No description provided for @spFromStore.
  ///
  /// In ar, this message translates to:
  /// **'من المتجر'**
  String get spFromStore;

  /// No description provided for @spManual.
  ///
  /// In ar, this message translates to:
  /// **'أدخل الملصق يدوياً'**
  String get spManual;

  /// No description provided for @spProductName.
  ///
  /// In ar, this message translates to:
  /// **'اسم المبيد التجاري'**
  String get spProductName;

  /// No description provided for @spTank.
  ///
  /// In ar, this message translates to:
  /// **'سعة خزان الرشاش (لتر)'**
  String get spTank;

  /// No description provided for @spPerTree.
  ///
  /// In ar, this message translates to:
  /// **'لتر محلول لكل شجرة'**
  String get spPerTree;

  /// No description provided for @spPerHa.
  ///
  /// In ar, this message translates to:
  /// **'لتر محلول لكل هكتار'**
  String get spPerHa;

  /// No description provided for @spDate.
  ///
  /// In ar, this message translates to:
  /// **'موعد الرش: {date}'**
  String spDate(String date);

  /// No description provided for @spHarvest.
  ///
  /// In ar, this message translates to:
  /// **'موعد الحصاد المخطط (اختياري)'**
  String get spHarvest;

  /// No description provided for @spResult.
  ///
  /// In ar, this message translates to:
  /// **'{litres} لتر محلول = {tanks} خزان، {perTank} {unit} مبيد لكل خزان'**
  String spResult(String litres, String tanks, String perTank, String unit);

  /// No description provided for @spPacks.
  ///
  /// In ar, this message translates to:
  /// **'العبوات اللازمة: {n}'**
  String spPacks(String n);

  /// No description provided for @spFirstHarvest.
  ///
  /// In ar, this message translates to:
  /// **'أول يوم يسمح فيه بالحصاد: {date}'**
  String spFirstHarvest(String date);

  /// No description provided for @spPhiConflict.
  ///
  /// In ar, this message translates to:
  /// **'تنبيه: موعد الحصاد المخطط داخل فترة الأمان. أجّل الحصاد أو اختر مبيداً بفترة أقصر.'**
  String get spPhiConflict;

  /// No description provided for @spRei.
  ///
  /// In ar, this message translates to:
  /// **'لا يُدخل الحقل قبل {date}'**
  String spRei(String date);

  /// No description provided for @spRotation.
  ///
  /// In ar, this message translates to:
  /// **'نفس مجموعة المبيد السابق ({group}): بدّل المجموعة لتجنب المقاومة.'**
  String spRotation(String group);

  /// No description provided for @spBees.
  ///
  /// In ar, this message translates to:
  /// **'المحصول قد يكون مزهراً: ارشّ في المساء أو الفجر لحماية النحل.'**
  String get spBees;

  /// No description provided for @spWindow.
  ///
  /// In ar, this message translates to:
  /// **'أفضل وقت: {from}–{to} (رياح {wind} كم/س، {temp}°، لا مطر)'**
  String spWindow(String from, String to, String wind, String temp);

  /// No description provided for @spNoWindow.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد نافذة رش مناسبة في اليومين القادمين حسب التوقعات.'**
  String get spNoWindow;

  /// No description provided for @spDone.
  ///
  /// In ar, this message translates to:
  /// **'تم الرش'**
  String get spDone;

  /// No description provided for @spDoneAt.
  ///
  /// In ar, this message translates to:
  /// **'رُشّ في {date}'**
  String spDoneAt(String date);

  /// No description provided for @spSave.
  ///
  /// In ar, this message translates to:
  /// **'احفظ'**
  String get spSave;

  /// No description provided for @spBanned.
  ///
  /// In ar, this message translates to:
  /// **'هذا المبيد محظور في عُمان (القرار الوزاري 160/2023).'**
  String get spBanned;

  /// No description provided for @spReminder.
  ///
  /// In ar, this message translates to:
  /// **'رش اليوم في {farm}: {product} لـ {pest}'**
  String spReminder(String farm, String product, String pest);

  /// No description provided for @spReminderTitle.
  ///
  /// In ar, this message translates to:
  /// **'الرش'**
  String get spReminderTitle;

  /// No description provided for @spHow.
  ///
  /// In ar, this message translates to:
  /// **'كيف حُسبت؟'**
  String get spHow;

  /// No description provided for @catGreenhouse.
  ///
  /// In ar, this message translates to:
  /// **'البيوت المحمية والتظليل'**
  String get catGreenhouse;

  /// No description provided for @catServices.
  ///
  /// In ar, this message translates to:
  /// **'الخدمات'**
  String get catServices;

  /// No description provided for @shopCr.
  ///
  /// In ar, this message translates to:
  /// **'رقم السجل التجاري'**
  String get shopCr;

  /// No description provided for @shopLicense.
  ///
  /// In ar, this message translates to:
  /// **'ترخيص الوزارة لبيع الأسمدة أو المبيدات (إن وجد)'**
  String get shopLicense;

  /// No description provided for @shopCrRequired.
  ///
  /// In ar, this message translates to:
  /// **'السجل التجاري مطلوب لاعتماد المحل.'**
  String get shopCrRequired;

  /// No description provided for @adminDocs.
  ///
  /// In ar, this message translates to:
  /// **'السجل: {cr} · الترخيص: {lic}'**
  String adminDocs(String cr, String lic);

  /// No description provided for @seedVariety.
  ///
  /// In ar, this message translates to:
  /// **'الصنف'**
  String get seedVariety;

  /// No description provided for @seedPropagation.
  ///
  /// In ar, this message translates to:
  /// **'نوع الإكثار'**
  String get seedPropagation;

  /// No description provided for @seedHealth.
  ///
  /// In ar, this message translates to:
  /// **'معها شهادة صحية'**
  String get seedHealth;

  /// No description provided for @prop_offshoot.
  ///
  /// In ar, this message translates to:
  /// **'فسيلة'**
  String get prop_offshoot;

  /// No description provided for @prop_tissue_culture.
  ///
  /// In ar, this message translates to:
  /// **'نسيجي'**
  String get prop_tissue_culture;

  /// No description provided for @prop_seed.
  ///
  /// In ar, this message translates to:
  /// **'بذرة'**
  String get prop_seed;

  /// No description provided for @prop_grafted.
  ///
  /// In ar, this message translates to:
  /// **'مطعّمة'**
  String get prop_grafted;

  /// No description provided for @prop_cutting.
  ///
  /// In ar, this message translates to:
  /// **'عُقلة'**
  String get prop_cutting;

  /// No description provided for @storeSearch.
  ///
  /// In ar, this message translates to:
  /// **'ابحث بالاسم أو المادة الفعالة'**
  String get storeSearch;

  /// No description provided for @storeNoResults.
  ///
  /// In ar, this message translates to:
  /// **'لا نتائج.'**
  String get storeNoResults;

  /// No description provided for @needsTitle.
  ///
  /// In ar, this message translates to:
  /// **'احتياجاتي الآن'**
  String get needsTitle;

  /// No description provided for @needsNone.
  ///
  /// In ar, this message translates to:
  /// **'لا تسميد ولا رش مخطط في الأسبوعين القادمين.'**
  String get needsNone;

  /// No description provided for @needsFert.
  ///
  /// In ar, this message translates to:
  /// **'{farm}: دفعة {date} — {what}'**
  String needsFert(String farm, String date, String what);

  /// No description provided for @needsSpray.
  ///
  /// In ar, this message translates to:
  /// **'{farm}: رش {date} — {product} ({ai})'**
  String needsSpray(String farm, String date, String product, String ai);

  /// No description provided for @needsCompare.
  ///
  /// In ar, this message translates to:
  /// **'قارن الأسعار'**
  String get needsCompare;

  /// No description provided for @plTitle.
  ///
  /// In ar, this message translates to:
  /// **'مكتبة الآفات والأمراض'**
  String get plTitle;

  /// No description provided for @plOpen.
  ///
  /// In ar, this message translates to:
  /// **'الآفات'**
  String get plOpen;

  /// No description provided for @plIntro.
  ///
  /// In ar, this message translates to:
  /// **'آفات وأمراض كل محصول من مصادر علمية مراجَعة، مع علاماتها وطرق الوقاية منها. الآفات النشطة هذا الشهر تظهر أولاً.'**
  String get plIntro;

  /// No description provided for @plEmpty.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد آفات منشورة بعد. المكتبة قيد المراجعة.'**
  String get plEmpty;

  /// No description provided for @plActiveOnly.
  ///
  /// In ar, this message translates to:
  /// **'النشطة هذا الشهر فقط'**
  String get plActiveOnly;

  /// No description provided for @plNoneActive.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد آفات مسجلة بأنها نشطة هذا الشهر لهذا المحصول.'**
  String get plNoneActive;

  /// No description provided for @plActiveNow.
  ///
  /// In ar, this message translates to:
  /// **'نشطة هذا الشهر'**
  String get plActiveNow;

  /// No description provided for @plReferMinistryShort.
  ///
  /// In ar, this message translates to:
  /// **'بلّغ الوزارة'**
  String get plReferMinistryShort;

  /// No description provided for @plReferEngineerShort.
  ///
  /// In ar, this message translates to:
  /// **'يحتاج مهندساً'**
  String get plReferEngineerShort;

  /// No description provided for @plReferMinistry.
  ///
  /// In ar, this message translates to:
  /// **'بلّغ وزارة الثروة الزراعية فوراً، ولا تعالج بمبيد قبل التأكيد'**
  String get plReferMinistry;

  /// No description provided for @plReferEngineer.
  ///
  /// In ar, this message translates to:
  /// **'اعرضها على مهندس زراعي أو مختبر للتأكيد قبل أي مبيد'**
  String get plReferEngineer;

  /// No description provided for @plSymptoms.
  ///
  /// In ar, this message translates to:
  /// **'العلامات'**
  String get plSymptoms;

  /// No description provided for @plPrevention.
  ///
  /// In ar, this message translates to:
  /// **'الوقاية (بدون مبيدات)'**
  String get plPrevention;

  /// No description provided for @plOnCrop.
  ///
  /// In ar, this message translates to:
  /// **'على {crop}'**
  String plOnCrop(String crop);

  /// No description provided for @plParts.
  ///
  /// In ar, this message translates to:
  /// **'الجزء المصاب: {parts}'**
  String plParts(String parts);

  /// No description provided for @plMonthsUnknown.
  ///
  /// In ar, this message translates to:
  /// **'أشهر النشاط في عُمان غير موثقة في المصدر بعد.'**
  String get plMonthsUnknown;

  /// No description provided for @plNoPesticideNote.
  ///
  /// In ar, this message translates to:
  /// **'لا يذكر التطبيق مبيداً قبل تأكيد التشخيص. بعد التأكيد: استخدم مبيداً غير محظور في عُمان، والجرعة وفترة الأمان قبل الحصاد من الملصق فقط.'**
  String get plNoPesticideNote;

  /// No description provided for @plLibraryCard.
  ///
  /// In ar, this message translates to:
  /// **'تصفّح آفات وأمراض محاصيلك وعلاماتها'**
  String get plLibraryCard;

  /// No description provided for @pkInsect.
  ///
  /// In ar, this message translates to:
  /// **'حشرة'**
  String get pkInsect;

  /// No description provided for @pkMite.
  ///
  /// In ar, this message translates to:
  /// **'حلم (أكاروس)'**
  String get pkMite;

  /// No description provided for @pkFungus.
  ///
  /// In ar, this message translates to:
  /// **'مرض فطري'**
  String get pkFungus;

  /// No description provided for @pkOomycete.
  ///
  /// In ar, this message translates to:
  /// **'مرض فطري (أوميسيت)'**
  String get pkOomycete;

  /// No description provided for @pkBacterium.
  ///
  /// In ar, this message translates to:
  /// **'مرض بكتيري'**
  String get pkBacterium;

  /// No description provided for @pkPhytoplasma.
  ///
  /// In ar, this message translates to:
  /// **'فيتوبلازما'**
  String get pkPhytoplasma;

  /// No description provided for @pkVirus.
  ///
  /// In ar, this message translates to:
  /// **'مرض فيروسي'**
  String get pkVirus;

  /// No description provided for @pkNematode.
  ///
  /// In ar, this message translates to:
  /// **'نيماتودا'**
  String get pkNematode;

  /// No description provided for @csTopicDiagnosis.
  ///
  /// In ar, this message translates to:
  /// **'مرض أو آفة'**
  String get csTopicDiagnosis;

  /// No description provided for @csTopicIrrigation.
  ///
  /// In ar, this message translates to:
  /// **'الري'**
  String get csTopicIrrigation;

  /// No description provided for @csTopicFertilizer.
  ///
  /// In ar, this message translates to:
  /// **'التسميد'**
  String get csTopicFertilizer;

  /// No description provided for @csTopicSpray.
  ///
  /// In ar, this message translates to:
  /// **'الرش والوقاية'**
  String get csTopicSpray;

  /// No description provided for @csTopicOther.
  ///
  /// In ar, this message translates to:
  /// **'سؤال آخر'**
  String get csTopicOther;

  /// No description provided for @csStatusOpen.
  ///
  /// In ar, this message translates to:
  /// **'بانتظار مهندس'**
  String get csStatusOpen;

  /// No description provided for @csStatusClaimed.
  ///
  /// In ar, this message translates to:
  /// **'عند المهندس'**
  String get csStatusClaimed;

  /// No description provided for @csStatusAnswered.
  ///
  /// In ar, this message translates to:
  /// **'تم الرد'**
  String get csStatusAnswered;

  /// No description provided for @csStatusClosed.
  ///
  /// In ar, this message translates to:
  /// **'مغلقة'**
  String get csStatusClosed;

  /// No description provided for @csOutcomeConfirmedPest.
  ///
  /// In ar, this message translates to:
  /// **'آفة أو مرض من المكتبة'**
  String get csOutcomeConfirmedPest;

  /// No description provided for @csOutcomeUnlistedPest.
  ///
  /// In ar, this message translates to:
  /// **'آفة أو مرض ليس في المكتبة'**
  String get csOutcomeUnlistedPest;

  /// No description provided for @csOutcomeNutrient.
  ///
  /// In ar, this message translates to:
  /// **'نقص أو زيادة عناصر غذائية'**
  String get csOutcomeNutrient;

  /// No description provided for @csOutcomeWater.
  ///
  /// In ar, this message translates to:
  /// **'عطش أو غرق أو ملوحة'**
  String get csOutcomeWater;

  /// No description provided for @csOutcomeOther.
  ///
  /// In ar, this message translates to:
  /// **'سبب آخر (حرارة، رياح، مبيد أعشاب...)'**
  String get csOutcomeOther;

  /// No description provided for @csOutcomeUnsure.
  ///
  /// In ar, this message translates to:
  /// **'غير متأكد: يحتاج زيارة'**
  String get csOutcomeUnsure;

  /// No description provided for @csNeedAccount.
  ///
  /// In ar, this message translates to:
  /// **'الاستشارة تحتاج حساباً حتى يعرف المهندس من يجيب. سجّل الدخول أو أنشئ حساباً.'**
  String get csNeedAccount;

  /// No description provided for @csAskTitle.
  ///
  /// In ar, this message translates to:
  /// **'اسأل مهندساً'**
  String get csAskTitle;

  /// No description provided for @csAskIntro.
  ///
  /// In ar, this message translates to:
  /// **'يصل سؤالك وصورك وبيانات مزرعتك إلى مهندس زراعي معتمد، ويرد عليك هنا.'**
  String get csAskIntro;

  /// No description provided for @csTopic.
  ///
  /// In ar, this message translates to:
  /// **'موضوع السؤال'**
  String get csTopic;

  /// No description provided for @csSuspected.
  ///
  /// In ar, this message translates to:
  /// **'تشتبه في: {pest}'**
  String csSuspected(String pest);

  /// No description provided for @csMinistryNote.
  ///
  /// In ar, this message translates to:
  /// **'هذه آفة يجب إبلاغ وزارة الثروة الزراعية عنها. لا تنقل أجزاء النبات المصاب ولا تعالجه بنفسك. سيتابع المهندس الحالة، ويمكنك أيضاً إبلاغ دائرة وقاية النبات في مديرية ولايتك مباشرة.'**
  String get csMinistryNote;

  /// No description provided for @csMinistryEngineer.
  ///
  /// In ar, this message translates to:
  /// **'اشتباه بآفة حجرية: أكّد التشخيص وأبلغ الوزارة، ثم سجّل ذلك عند التأكيد.'**
  String get csMinistryEngineer;

  /// No description provided for @csFarm.
  ///
  /// In ar, this message translates to:
  /// **'المزرعة'**
  String get csFarm;

  /// No description provided for @csFarmHelp.
  ///
  /// In ar, this message translates to:
  /// **'نرسل للمهندس بيانات المزرعة (المساحة، الري، التربة، ملوحة الماء) حتى لا يسألك عنها.'**
  String get csFarmHelp;

  /// No description provided for @csNoFarm.
  ///
  /// In ar, this message translates to:
  /// **'بدون مزرعة'**
  String get csNoFarm;

  /// No description provided for @csQuestion.
  ///
  /// In ar, this message translates to:
  /// **'سؤالك'**
  String get csQuestion;

  /// No description provided for @csQuestionHint.
  ///
  /// In ar, this message translates to:
  /// **'صف ما تراه: منذ متى؟ أي جزء من النبات؟ هل انتشر؟'**
  String get csQuestionHint;

  /// No description provided for @csQuestionTooShort.
  ///
  /// In ar, this message translates to:
  /// **'اكتب سؤالك أولاً.'**
  String get csQuestionTooShort;

  /// No description provided for @csPhotos.
  ///
  /// In ar, this message translates to:
  /// **'الصور (حتى 3)'**
  String get csPhotos;

  /// No description provided for @csPhotosHint.
  ///
  /// In ar, this message translates to:
  /// **'صورة للنبات كاملاً، وصورة قريبة للجزء المصاب، وصورة لظهر الورقة، في ضوء النهار.'**
  String get csPhotosHint;

  /// No description provided for @csCamera.
  ///
  /// In ar, this message translates to:
  /// **'صوّر'**
  String get csCamera;

  /// No description provided for @csGallery.
  ///
  /// In ar, this message translates to:
  /// **'من المعرض'**
  String get csGallery;

  /// No description provided for @csRemovePhoto.
  ///
  /// In ar, this message translates to:
  /// **'احذف الصورة'**
  String get csRemovePhoto;

  /// No description provided for @csConsent.
  ///
  /// In ar, this message translates to:
  /// **'أسمح باستخدام صوري لتحسين التشخيص'**
  String get csConsent;

  /// No description provided for @csConsentHelp.
  ///
  /// In ar, this message translates to:
  /// **'بعد أن يؤكد المهندس التشخيص، تُستخدم الصور دون اسمك لاختبار دقة التشخيص بالصور على آفات عُمان.'**
  String get csConsentHelp;

  /// No description provided for @csSendFailed.
  ///
  /// In ar, this message translates to:
  /// **'لم يتم الإرسال. تحقق من الاتصال وحاول مرة أخرى.'**
  String get csSendFailed;

  /// No description provided for @csSubmit.
  ///
  /// In ar, this message translates to:
  /// **'أرسل للمهندس'**
  String get csSubmit;

  /// No description provided for @csEmergency.
  ///
  /// In ar, this message translates to:
  /// **'في حالة تسمم بمبيد اتصل بالطوارئ فوراً: 9999.'**
  String get csEmergency;

  /// No description provided for @csMineTitle.
  ///
  /// In ar, this message translates to:
  /// **'استشاراتي'**
  String get csMineTitle;

  /// No description provided for @csMineEmpty.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد استشارات بعد. اسأل مهندساً عن أي مشكلة في مزرعتك.'**
  String get csMineEmpty;

  /// No description provided for @csLoadFailed.
  ///
  /// In ar, this message translates to:
  /// **'تعذر التحميل. تحقق من الاتصال.'**
  String get csLoadFailed;

  /// No description provided for @csCaseTitle.
  ///
  /// In ar, this message translates to:
  /// **'الاستشارة'**
  String get csCaseTitle;

  /// No description provided for @csRateTitle.
  ///
  /// In ar, this message translates to:
  /// **'كيف كانت الإجابة؟'**
  String get csRateTitle;

  /// No description provided for @csRateSkip.
  ///
  /// In ar, this message translates to:
  /// **'إغلاق دون تقييم'**
  String get csRateSkip;

  /// No description provided for @csConfirmed.
  ///
  /// In ar, this message translates to:
  /// **'حُفظ التشخيص المؤكد.'**
  String get csConfirmed;

  /// No description provided for @csWaiting.
  ///
  /// In ar, this message translates to:
  /// **'سؤالك في قائمة المهندسين. ستصلك الإجابة هنا.'**
  String get csWaiting;

  /// No description provided for @csNoMessages.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد رسائل بعد.'**
  String get csNoMessages;

  /// No description provided for @csReplyHint.
  ///
  /// In ar, this message translates to:
  /// **'اكتب رسالة'**
  String get csReplyHint;

  /// No description provided for @csSend.
  ///
  /// In ar, this message translates to:
  /// **'أرسل'**
  String get csSend;

  /// No description provided for @csClaim.
  ///
  /// In ar, this message translates to:
  /// **'استلم الحالة'**
  String get csClaim;

  /// No description provided for @csRelease.
  ///
  /// In ar, this message translates to:
  /// **'أعدها للقائمة'**
  String get csRelease;

  /// No description provided for @csConfirm.
  ///
  /// In ar, this message translates to:
  /// **'سجّل التشخيص المؤكد'**
  String get csConfirm;

  /// No description provided for @csClose.
  ///
  /// In ar, this message translates to:
  /// **'أغلق الاستشارة'**
  String get csClose;

  /// No description provided for @csFarmContext.
  ///
  /// In ar, this message translates to:
  /// **'بيانات المزرعة'**
  String get csFarmContext;

  /// No description provided for @csCtxArea.
  ///
  /// In ar, this message translates to:
  /// **'المساحة'**
  String get csCtxArea;

  /// No description provided for @csCtxPlanted.
  ///
  /// In ar, this message translates to:
  /// **'تاريخ الزراعة'**
  String get csCtxPlanted;

  /// No description provided for @csCtxIrrigation.
  ///
  /// In ar, this message translates to:
  /// **'طريقة الري'**
  String get csCtxIrrigation;

  /// No description provided for @csCtxWater.
  ///
  /// In ar, this message translates to:
  /// **'الماء'**
  String get csCtxWater;

  /// No description provided for @csCtxSoil.
  ///
  /// In ar, this message translates to:
  /// **'التربة'**
  String get csCtxSoil;

  /// No description provided for @csCtxTrees.
  ///
  /// In ar, this message translates to:
  /// **'عدد الأشجار'**
  String get csCtxTrees;

  /// No description provided for @csCtxLocation.
  ///
  /// In ar, this message translates to:
  /// **'الموقع'**
  String get csCtxLocation;

  /// No description provided for @csConfirmTitle.
  ///
  /// In ar, this message translates to:
  /// **'التشخيص المؤكد'**
  String get csConfirmTitle;

  /// No description provided for @csOutcome.
  ///
  /// In ar, this message translates to:
  /// **'النتيجة'**
  String get csOutcome;

  /// No description provided for @csPest.
  ///
  /// In ar, this message translates to:
  /// **'الآفة أو المرض'**
  String get csPest;

  /// No description provided for @csOtherName.
  ///
  /// In ar, this message translates to:
  /// **'الاسم أو الوصف'**
  String get csOtherName;

  /// No description provided for @csMinistryReported.
  ///
  /// In ar, this message translates to:
  /// **'أُبلغت الوزارة'**
  String get csMinistryReported;

  /// No description provided for @csNote.
  ///
  /// In ar, this message translates to:
  /// **'ملاحظة للفريق (لا تظهر للمزارع)'**
  String get csNote;

  /// No description provided for @csSave.
  ///
  /// In ar, this message translates to:
  /// **'احفظ'**
  String get csSave;

  /// No description provided for @csEngineerTitle.
  ///
  /// In ar, this message translates to:
  /// **'لوحة المهندس'**
  String get csEngineerTitle;

  /// No description provided for @csQueue.
  ///
  /// In ar, this message translates to:
  /// **'بانتظار مهندس ({n})'**
  String csQueue(int n);

  /// No description provided for @csAssigned.
  ///
  /// In ar, this message translates to:
  /// **'حالاتي ({n})'**
  String csAssigned(int n);

  /// No description provided for @csQueueEmpty.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد استشارات جديدة.'**
  String get csQueueEmpty;

  /// No description provided for @csAssignedEmpty.
  ///
  /// In ar, this message translates to:
  /// **'لم تستلم أي حالة بعد.'**
  String get csAssignedEmpty;

  /// No description provided for @csPending.
  ///
  /// In ar, this message translates to:
  /// **'طلبك باسم {name} قيد المراجعة. ستفتح لوحة المهندس بعد أن تعتمدك الإدارة.'**
  String csPending(String name);

  /// No description provided for @csApplyIntro.
  ///
  /// In ar, this message translates to:
  /// **'للمهندسين والمرشدين الزراعيين: سجّل بياناتك، وتراجعها الإدارة قبل أن تستقبل الاستشارات.'**
  String get csApplyIntro;

  /// No description provided for @csFullName.
  ///
  /// In ar, this message translates to:
  /// **'الاسم الكامل'**
  String get csFullName;

  /// No description provided for @csBio.
  ///
  /// In ar, this message translates to:
  /// **'خبرتك وجهة عملك'**
  String get csBio;

  /// No description provided for @csApply.
  ///
  /// In ar, this message translates to:
  /// **'أرسل الطلب'**
  String get csApply;

  /// No description provided for @csSpecProtection.
  ///
  /// In ar, this message translates to:
  /// **'وقاية النبات'**
  String get csSpecProtection;

  /// No description provided for @csSpecIrrigation.
  ///
  /// In ar, this message translates to:
  /// **'الري'**
  String get csSpecIrrigation;

  /// No description provided for @csSpecSoil.
  ///
  /// In ar, this message translates to:
  /// **'التربة والتسميد'**
  String get csSpecSoil;

  /// No description provided for @csSpecPalm.
  ///
  /// In ar, this message translates to:
  /// **'النخيل'**
  String get csSpecPalm;

  /// No description provided for @csSpecVegetables.
  ///
  /// In ar, this message translates to:
  /// **'الخضروات'**
  String get csSpecVegetables;

  /// No description provided for @csSpecFruit.
  ///
  /// In ar, this message translates to:
  /// **'الأشجار المثمرة'**
  String get csSpecFruit;

  /// No description provided for @csAdminEngineers.
  ///
  /// In ar, this message translates to:
  /// **'المهندسون'**
  String get csAdminEngineers;

  /// No description provided for @csAdminNone.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد طلبات.'**
  String get csAdminNone;

  /// No description provided for @csEntryAsk.
  ///
  /// In ar, this message translates to:
  /// **'اسأل مهندساً'**
  String get csEntryAsk;

  /// No description provided for @csEntryAskSub.
  ///
  /// In ar, this message translates to:
  /// **'أرسل سؤالك وصورك لمهندس زراعي معتمد.'**
  String get csEntryAskSub;

  /// No description provided for @csEntryMine.
  ///
  /// In ar, this message translates to:
  /// **'استشاراتي'**
  String get csEntryMine;

  /// No description provided for @csEntryEngineer.
  ///
  /// In ar, this message translates to:
  /// **'لوحة المهندس'**
  String get csEntryEngineer;

  /// No description provided for @csEntryEngineerSub.
  ///
  /// In ar, this message translates to:
  /// **'للمهندسين: استقبال الاستشارات والرد عليها.'**
  String get csEntryEngineerSub;

  /// No description provided for @csDiagnoseCard.
  ///
  /// In ar, this message translates to:
  /// **'صوّر النبات وأرسله لمهندس'**
  String get csDiagnoseCard;

  /// No description provided for @csDiagnoseCardSub.
  ///
  /// In ar, this message translates to:
  /// **'التشخيص الآلي بالصور يعمل بعد أن تثبت دقته على صور عُمانية. حتى ذلك الحين يشخّص مهندس زراعي.'**
  String get csDiagnoseCardSub;

  /// No description provided for @advChatTitle.
  ///
  /// In ar, this message translates to:
  /// **'المرشد الذكي'**
  String get advChatTitle;

  /// No description provided for @advChatEntrySub.
  ///
  /// In ar, this message translates to:
  /// **'اسأل عن مزرعتك: الري والتسميد والآفات'**
  String get advChatEntrySub;

  /// No description provided for @advChatDisclaimer.
  ///
  /// In ar, this message translates to:
  /// **'إجابات آلية من مكتبة التطبيق. الكميات من محرك الحسابات المختبَر، وتأكيد أي مرض يكون من مهندس.'**
  String get advChatDisclaimer;

  /// No description provided for @advChatHint.
  ///
  /// In ar, this message translates to:
  /// **'اكتب سؤالك…'**
  String get advChatHint;

  /// No description provided for @advChatSend.
  ///
  /// In ar, this message translates to:
  /// **'إرسال'**
  String get advChatSend;

  /// No description provided for @advChatNew.
  ///
  /// In ar, this message translates to:
  /// **'محادثة جديدة'**
  String get advChatNew;

  /// No description provided for @advChatThinking.
  ///
  /// In ar, this message translates to:
  /// **'المرشد يبحث في المكتبة…'**
  String get advChatThinking;

  /// No description provided for @advChatEx1.
  ///
  /// In ar, this message translates to:
  /// **'كم ماء تحتاج مزرعتي هذا الأسبوع؟'**
  String get advChatEx1;

  /// No description provided for @advChatEx2.
  ///
  /// In ar, this message translates to:
  /// **'أوراق الطماطم صفراء، ما الأسباب المحتملة؟'**
  String get advChatEx2;

  /// No description provided for @advChatEx3.
  ///
  /// In ar, this message translates to:
  /// **'متى أضع السماد القادم؟'**
  String get advChatEx3;

  /// No description provided for @advChatReferTitle.
  ///
  /// In ar, this message translates to:
  /// **'يُنصح باستشارة مهندس زراعي'**
  String get advChatReferTitle;

  /// No description provided for @advChatReferButton.
  ///
  /// In ar, this message translates to:
  /// **'اكتب للمهندس'**
  String get advChatReferButton;

  /// No description provided for @advNoticeRefused.
  ///
  /// In ar, this message translates to:
  /// **'لا يستطيع المرشد الإجابة عن هذا السؤال. جرّب صياغة أخرى أو اسأل مهندساً.'**
  String get advNoticeRefused;

  /// No description provided for @advNoticeUnfinished.
  ///
  /// In ar, this message translates to:
  /// **'لم يكمل المرشد الإجابة. أعد السؤال بصيغة أقصر.'**
  String get advNoticeUnfinished;

  /// No description provided for @advNoticeCutShort.
  ///
  /// In ar, this message translates to:
  /// **'توقفت الإجابة لطولها. اكتب «أكمل» لتكملتها.'**
  String get advNoticeCutShort;

  /// No description provided for @advFailNotConfigured.
  ///
  /// In ar, this message translates to:
  /// **'المرشد الذكي غير مفعّل بعد.'**
  String get advFailNotConfigured;

  /// No description provided for @advFailSignIn.
  ///
  /// In ar, this message translates to:
  /// **'سجّل الدخول لاستخدام المرشد.'**
  String get advFailSignIn;

  /// No description provided for @advFailDailyLimit.
  ///
  /// In ar, this message translates to:
  /// **'وصلت إلى حد الأسئلة اليومي. حاول غداً.'**
  String get advFailDailyLimit;

  /// No description provided for @advFailBusy.
  ///
  /// In ar, this message translates to:
  /// **'المرشد مشغول الآن. حاول بعد قليل.'**
  String get advFailBusy;

  /// No description provided for @advFailTooLong.
  ///
  /// In ar, this message translates to:
  /// **'المحادثة طويلة. ابدأ محادثة جديدة.'**
  String get advFailTooLong;

  /// No description provided for @advFailNetwork.
  ///
  /// In ar, this message translates to:
  /// **'تعذّر الاتصال. تحقّق من الإنترنت وحاول مرة أخرى.'**
  String get advFailNetwork;

  /// No description provided for @advChatFull.
  ///
  /// In ar, this message translates to:
  /// **'المحادثة طويلة. ابدأ محادثة جديدة لتسأل مجدداً.'**
  String get advChatFull;

  /// No description provided for @advNeedAccount.
  ///
  /// In ar, this message translates to:
  /// **'المرشد الذكي يحتاج حساباً، فلكل حساب عدد محدود من الأسئلة يومياً. سجّل الدخول أو أنشئ حساباً.'**
  String get advNeedAccount;

  /// No description provided for @csNew.
  ///
  /// In ar, this message translates to:
  /// **'جديد'**
  String get csNew;

  /// No description provided for @labTitle.
  ///
  /// In ar, this message translates to:
  /// **'التحاليل'**
  String get labTitle;

  /// No description provided for @labEntrySub.
  ///
  /// In ar, this message translates to:
  /// **'تربة ومياه وأوراق: أدخل النتائج واعرف معناها'**
  String get labEntrySub;

  /// No description provided for @labOpen.
  ///
  /// In ar, this message translates to:
  /// **'التحاليل'**
  String get labOpen;

  /// No description provided for @labPickFarm.
  ///
  /// In ar, this message translates to:
  /// **'اختر المزرعة'**
  String get labPickFarm;

  /// No description provided for @labNoFarm.
  ///
  /// In ar, this message translates to:
  /// **'أضف مزرعتك أولاً لتربط التحاليل بها.'**
  String get labNoFarm;

  /// No description provided for @labSoil.
  ///
  /// In ar, this message translates to:
  /// **'تحليل التربة'**
  String get labSoil;

  /// No description provided for @labWater.
  ///
  /// In ar, this message translates to:
  /// **'تحليل المياه'**
  String get labWater;

  /// No description provided for @labLeaf.
  ///
  /// In ar, this message translates to:
  /// **'تحليل الأوراق'**
  String get labLeaf;

  /// No description provided for @labLeafBody.
  ///
  /// In ar, this message translates to:
  /// **'تفسير تحليل الأوراق يحتاج مديات كفاية خاصة بكل محصول لم نعتمدها بعد. أرسل التقرير لمهندس ليقرأه لك.'**
  String get labLeafBody;

  /// No description provided for @labLeafAsk.
  ///
  /// In ar, this message translates to:
  /// **'اسأل مهندساً عن تحليل الأوراق'**
  String get labLeafAsk;

  /// No description provided for @labAddSoil.
  ///
  /// In ar, this message translates to:
  /// **'أضف نتيجة تحليل تربة'**
  String get labAddSoil;

  /// No description provided for @labNoSoil.
  ///
  /// In ar, this message translates to:
  /// **'لا يوجد تحليل تربة محفوظ لهذه المزرعة بعد.'**
  String get labNoSoil;

  /// No description provided for @labLatest.
  ///
  /// In ar, this message translates to:
  /// **'آخر تحليل: {date}'**
  String labLatest(String date);

  /// No description provided for @labHistory.
  ///
  /// In ar, this message translates to:
  /// **'التحاليل السابقة'**
  String get labHistory;

  /// No description provided for @labDelete.
  ///
  /// In ar, this message translates to:
  /// **'حذف هذا التحليل'**
  String get labDelete;

  /// No description provided for @labDate.
  ///
  /// In ar, this message translates to:
  /// **'تاريخ أخذ العينة'**
  String get labDate;

  /// No description provided for @labName.
  ///
  /// In ar, this message translates to:
  /// **'اسم المختبر (اختياري)'**
  String get labName;

  /// No description provided for @labEc.
  ///
  /// In ar, this message translates to:
  /// **'ملوحة التربة EC (dS/m)'**
  String get labEc;

  /// No description provided for @labEcBasis.
  ///
  /// In ar, this message translates to:
  /// **'طريقة قياس الملوحة كما في التقرير'**
  String get labEcBasis;

  /// No description provided for @labBasisPaste.
  ///
  /// In ar, this message translates to:
  /// **'عجينة مشبعة (ECe)'**
  String get labBasisPaste;

  /// No description provided for @labBasis11.
  ///
  /// In ar, this message translates to:
  /// **'مستخلص 1:1'**
  String get labBasis11;

  /// No description provided for @labBasis15.
  ///
  /// In ar, this message translates to:
  /// **'مستخلص 1:5'**
  String get labBasis15;

  /// No description provided for @labBasisUnknown.
  ///
  /// In ar, this message translates to:
  /// **'غير مذكورة'**
  String get labBasisUnknown;

  /// No description provided for @labPh.
  ///
  /// In ar, this message translates to:
  /// **'حموضة التربة pH'**
  String get labPh;

  /// No description provided for @labOm.
  ///
  /// In ar, this message translates to:
  /// **'المادة العضوية %'**
  String get labOm;

  /// No description provided for @labLime.
  ///
  /// In ar, this message translates to:
  /// **'الجير (كربونات الكالسيوم) %'**
  String get labLime;

  /// No description provided for @labP.
  ///
  /// In ar, this message translates to:
  /// **'الفوسفور المتاح (أولسن) mg/kg'**
  String get labP;

  /// No description provided for @labK.
  ///
  /// In ar, this message translates to:
  /// **'البوتاسيوم المتبادل mg/kg'**
  String get labK;

  /// No description provided for @labSand.
  ///
  /// In ar, this message translates to:
  /// **'الرمل %'**
  String get labSand;

  /// No description provided for @labSilt.
  ///
  /// In ar, this message translates to:
  /// **'السلت %'**
  String get labSilt;

  /// No description provided for @labClay.
  ///
  /// In ar, this message translates to:
  /// **'الطين %'**
  String get labClay;

  /// No description provided for @labSave.
  ///
  /// In ar, this message translates to:
  /// **'احفظ النتيجة'**
  String get labSave;

  /// No description provided for @labEmpty.
  ///
  /// In ar, this message translates to:
  /// **'أدخل قيمة واحدة على الأقل من التقرير.'**
  String get labEmpty;

  /// No description provided for @labBadValue.
  ///
  /// In ar, this message translates to:
  /// **'قيمة غير معقولة؛ راجعها من التقرير.'**
  String get labBadValue;

  /// No description provided for @labSumBad.
  ///
  /// In ar, this message translates to:
  /// **'مجموع الرمل والسلت والطين يجب أن يقارب 100.'**
  String get labSumBad;

  /// No description provided for @labSaved.
  ///
  /// In ar, this message translates to:
  /// **'حُفظ التحليل وحُدّثت بيانات تربة المزرعة.'**
  String get labSaved;

  /// No description provided for @labToneGood.
  ///
  /// In ar, this message translates to:
  /// **'مناسب'**
  String get labToneGood;

  /// No description provided for @labToneWatch.
  ///
  /// In ar, this message translates to:
  /// **'انتبه'**
  String get labToneWatch;

  /// No description provided for @labToneProblem.
  ///
  /// In ar, this message translates to:
  /// **'مشكلة'**
  String get labToneProblem;

  /// No description provided for @labSalinity.
  ///
  /// In ar, this message translates to:
  /// **'الملوحة'**
  String get labSalinity;

  /// No description provided for @labSalNeedsPaste.
  ///
  /// In ar, this message translates to:
  /// **'هذه القراءة ليست بطريقة العجينة المشبعة، فلا تُقارن بتحمّل المحصول. اطلب من المختبر قيمة ECe.'**
  String get labSalNeedsPaste;

  /// No description provided for @labSalClassVeryLow.
  ///
  /// In ar, this message translates to:
  /// **'منخفضة جداً: تناسب حتى النباتات الحساسة.'**
  String get labSalClassVeryLow;

  /// No description provided for @labSalClassLow.
  ///
  /// In ar, this message translates to:
  /// **'منخفضة: تناسب النباتات متوسطة الحساسية.'**
  String get labSalClassLow;

  /// No description provided for @labSalClassModerate.
  ///
  /// In ar, this message translates to:
  /// **'متوسطة: تناسب النباتات متوسطة التحمّل.'**
  String get labSalClassModerate;

  /// No description provided for @labSalClassHigh.
  ///
  /// In ar, this message translates to:
  /// **'عالية: تناسب النباتات المتحمّلة فقط.'**
  String get labSalClassHigh;

  /// No description provided for @labSalClassVeryHigh.
  ///
  /// In ar, this message translates to:
  /// **'عالية جداً: تناسب النباتات شديدة التحمّل فقط.'**
  String get labSalClassVeryHigh;

  /// No description provided for @labSalYield.
  ///
  /// In ar, this message translates to:
  /// **'عند هذه الملوحة يُتوقع أن يعطي {crop} نحو {pct}% من إنتاجه الكامل.'**
  String labSalYield(String crop, int pct);

  /// No description provided for @labSalFull.
  ///
  /// In ar, this message translates to:
  /// **'أقل من حد تحمّل {crop}: لا يُتوقع نقص في الإنتاج بسبب الملوحة.'**
  String labSalFull(String crop);

  /// No description provided for @labSalAction.
  ///
  /// In ar, this message translates to:
  /// **'اغسل الأملاح بري إضافي بماء أقل ملوحة إذا كان صرف التربة جيداً، وأدخل تحليل مياه الري ليحسب جدول الري ماء الغسيل.'**
  String get labSalAction;

  /// No description provided for @labPhLabel.
  ///
  /// In ar, this message translates to:
  /// **'الحموضة'**
  String get labPhLabel;

  /// No description provided for @labPhStronglyAcid.
  ///
  /// In ar, this message translates to:
  /// **'حامضية قوية'**
  String get labPhStronglyAcid;

  /// No description provided for @labPhModeratelyAcid.
  ///
  /// In ar, this message translates to:
  /// **'حامضية متوسطة'**
  String get labPhModeratelyAcid;

  /// No description provided for @labPhSlightlyAcid.
  ///
  /// In ar, this message translates to:
  /// **'حامضية خفيفة'**
  String get labPhSlightlyAcid;

  /// No description provided for @labPhNeutral.
  ///
  /// In ar, this message translates to:
  /// **'متعادلة'**
  String get labPhNeutral;

  /// No description provided for @labPhSlightlyAlkaline.
  ///
  /// In ar, this message translates to:
  /// **'قلوية خفيفة'**
  String get labPhSlightlyAlkaline;

  /// No description provided for @labPhModeratelyAlkaline.
  ///
  /// In ar, this message translates to:
  /// **'قلوية متوسطة'**
  String get labPhModeratelyAlkaline;

  /// No description provided for @labPhStronglyAlkaline.
  ///
  /// In ar, this message translates to:
  /// **'قلوية قوية'**
  String get labPhStronglyAlkaline;

  /// No description provided for @labPhAbove.
  ///
  /// In ar, this message translates to:
  /// **'أعلى من المدى المناسب لـ{crop}.'**
  String labPhAbove(String crop);

  /// No description provided for @labPhBelow.
  ///
  /// In ar, this message translates to:
  /// **'أقل من المدى المناسب لـ{crop}.'**
  String labPhBelow(String crop);

  /// No description provided for @labPhWithin.
  ///
  /// In ar, this message translates to:
  /// **'داخل المدى المناسب لـ{crop}.'**
  String labPhWithin(String crop);

  /// No description provided for @labPhIronZinc.
  ///
  /// In ar, this message translates to:
  /// **'فوق 7.5 قد يظهر نقص الحديد والزنك (اصفرار بين عروق الأوراق الحديثة) في المحاصيل الحساسة.'**
  String get labPhIronZinc;

  /// No description provided for @labLimeLabel.
  ///
  /// In ar, this message translates to:
  /// **'الجير'**
  String get labLimeLabel;

  /// No description provided for @labLimeLow.
  ///
  /// In ar, this message translates to:
  /// **'منخفض'**
  String get labLimeLow;

  /// No description provided for @labLimeMedium.
  ///
  /// In ar, this message translates to:
  /// **'متوسط'**
  String get labLimeMedium;

  /// No description provided for @labLimeHigh.
  ///
  /// In ar, this message translates to:
  /// **'مرتفع: يصعب تغيير حموضة هذه التربة، وقد يسبب اصفرار الأوراق في النباتات الحساسة.'**
  String get labLimeHigh;

  /// No description provided for @labOmLabel.
  ///
  /// In ar, this message translates to:
  /// **'المادة العضوية'**
  String get labOmLabel;

  /// No description provided for @labOmVeryLow.
  ///
  /// In ar, this message translates to:
  /// **'منخفضة جداً'**
  String get labOmVeryLow;

  /// No description provided for @labOmLow.
  ///
  /// In ar, this message translates to:
  /// **'منخفضة'**
  String get labOmLow;

  /// No description provided for @labOmMedium.
  ///
  /// In ar, this message translates to:
  /// **'متوسطة'**
  String get labOmMedium;

  /// No description provided for @labOmHigh.
  ///
  /// In ar, this message translates to:
  /// **'مرتفعة'**
  String get labOmHigh;

  /// No description provided for @labOmVeryHigh.
  ///
  /// In ar, this message translates to:
  /// **'مرتفعة جداً'**
  String get labOmVeryHigh;

  /// No description provided for @labOmNeedsTexture.
  ///
  /// In ar, this message translates to:
  /// **'نحتاج قوام التربة (الرمل والسلت والطين) لتقييمها.'**
  String get labOmNeedsTexture;

  /// No description provided for @labOmAction.
  ///
  /// In ar, this message translates to:
  /// **'السماد العضوي المتحلل وبقايا المحاصيل ترفعها وتحسّن حفظ الماء في التربة الرملية.'**
  String get labOmAction;

  /// No description provided for @labPLabel.
  ///
  /// In ar, this message translates to:
  /// **'الفوسفور'**
  String get labPLabel;

  /// No description provided for @labKLabel.
  ///
  /// In ar, this message translates to:
  /// **'البوتاسيوم'**
  String get labKLabel;

  /// No description provided for @labClassVeryLow.
  ///
  /// In ar, this message translates to:
  /// **'منخفض جداً'**
  String get labClassVeryLow;

  /// No description provided for @labClassLow.
  ///
  /// In ar, this message translates to:
  /// **'منخفض'**
  String get labClassLow;

  /// No description provided for @labClassMedium.
  ///
  /// In ar, this message translates to:
  /// **'متوسط'**
  String get labClassMedium;

  /// No description provided for @labClassHigh.
  ///
  /// In ar, this message translates to:
  /// **'مرتفع'**
  String get labClassHigh;

  /// No description provided for @labClassVeryHigh.
  ///
  /// In ar, this message translates to:
  /// **'مرتفع جداً'**
  String get labClassVeryHigh;

  /// No description provided for @labNutrientEffect.
  ///
  /// In ar, this message translates to:
  /// **'جدول التسميد يأخذ هذه القيمة تلقائياً ويعدّل الكمية.'**
  String get labNutrientEffect;

  /// No description provided for @labOpenFert.
  ///
  /// In ar, this message translates to:
  /// **'افتح جدول التسميد'**
  String get labOpenFert;

  /// No description provided for @labSources.
  ///
  /// In ar, this message translates to:
  /// **'المصادر: جامعة ولاية نيومكسيكو، النشرة CR-676 (2015) للحموضة والجير والملوحة والمادة العضوية؛ FAO النشرة 16 الجدول 13 للفوسفور والبوتاسيوم؛ FAO 29 لتحمّل المحاصيل للملوحة. قيم أولية تنتظر مراجعة المهندس.'**
  String get labSources;

  /// No description provided for @labCompare.
  ///
  /// In ar, this message translates to:
  /// **'مقارنة السنوات'**
  String get labCompare;

  /// No description provided for @labGuide.
  ///
  /// In ar, this message translates to:
  /// **'كيف تأخذ عينة التربة'**
  String get labGuide;

  /// No description provided for @labGuide1.
  ///
  /// In ar, this message translates to:
  /// **'قسّم المزرعة إلى أجزاء متشابهة (نوع التربة، المحصول، الميل) وخذ عينة مركّبة من كل جزء: واحدة لكل نصف هكتار تقريباً، ولا تزيد عن واحدة لكل 4 هكتارات.'**
  String get labGuide1;

  /// No description provided for @labGuide2.
  ///
  /// In ar, this message translates to:
  /// **'امشِ في الجزء على شكل متعرّج وخذ 10 إلى 20 عينة صغيرة متساوية الحجم، بعد إزالة ما على السطح من بقايا.'**
  String get labGuide2;

  /// No description provided for @labGuide3Field.
  ///
  /// In ar, this message translates to:
  /// **'العمق للخضار والمحاصيل الحقلية: من 0 إلى 15 سم.'**
  String get labGuide3Field;

  /// No description provided for @labGuide3Tree.
  ///
  /// In ar, this message translates to:
  /// **'العمق للنخيل والأشجار: ثلاث عينات منفصلة من 0–30 و30–60 و60–90 سم.'**
  String get labGuide3Tree;

  /// No description provided for @labGuide4.
  ///
  /// In ar, this message translates to:
  /// **'تجنب أطراف الحقل والممرات وأماكن السماد الحديث والمواضع الرطبة أو الحجرية.'**
  String get labGuide4;

  /// No description provided for @labGuide5.
  ///
  /// In ar, this message translates to:
  /// **'اخلط العينات الصغيرة في دلو بلاستيك نظيف، وجففها في الظل لا في الشمس، ثم ضعها في كيس بلاستيك مزدوج.'**
  String get labGuide5;

  /// No description provided for @labGuide6.
  ///
  /// In ar, this message translates to:
  /// **'اكتب على الكيس: اسم المزرعة والموقع، التاريخ، العمق، المحصول السابق والقادم، والأسمدة المضافة.'**
  String get labGuide6;

  /// No description provided for @labGuide7.
  ///
  /// In ar, this message translates to:
  /// **'اطلب من المختبر: الملوحة بطريقة العجينة المشبعة (ECe)، والحموضة، والجير، والمادة العضوية، والفوسفور (أولسن)، والبوتاسيوم، والقوام. واسأل المديرية الزراعية في ولايتك عن أقرب مختبر.'**
  String get labGuide7;

  /// No description provided for @labGuideSource.
  ///
  /// In ar, this message translates to:
  /// **'المصدر: إرشادات أخذ عينات التربة، شبكة مختبرات تحليل التربة في المحيط الهادئ (CSIRO/ACIAR، 2021).'**
  String get labGuideSource;

  /// No description provided for @labUnitDsm.
  ///
  /// In ar, this message translates to:
  /// **'ديسيسيمنز/م'**
  String get labUnitDsm;

  /// No description provided for @labUnitMgKg.
  ///
  /// In ar, this message translates to:
  /// **'ملغم/كغم'**
  String get labUnitMgKg;

  /// No description provided for @labFarmsHint.
  ///
  /// In ar, this message translates to:
  /// **'اختر المزرعة لترى نتائج تحاليلها أو تضيف نتيجة جديدة.'**
  String get labFarmsHint;

  /// No description provided for @pmTitle.
  ///
  /// In ar, this message translates to:
  /// **'خريطة الإصابات'**
  String get pmTitle;

  /// No description provided for @pmEntrySub.
  ///
  /// In ar, this message translates to:
  /// **'آفات أكدها مهندس في ولايات عُمان، وتنبيه إذا ظهرت في ولايتك'**
  String get pmEntrySub;

  /// No description provided for @pmPeriod7.
  ///
  /// In ar, this message translates to:
  /// **'أسبوع'**
  String get pmPeriod7;

  /// No description provided for @pmPeriod30.
  ///
  /// In ar, this message translates to:
  /// **'شهر'**
  String get pmPeriod30;

  /// No description provided for @pmPeriod90.
  ///
  /// In ar, this message translates to:
  /// **'3 أشهر'**
  String get pmPeriod90;

  /// No description provided for @pmMine.
  ///
  /// In ar, this message translates to:
  /// **'ولايتك'**
  String get pmMine;

  /// No description provided for @pmMineNone.
  ///
  /// In ar, this message translates to:
  /// **'لا إصابات مؤكدة في ولايتك خلال هذه الفترة.'**
  String get pmMineNone;

  /// No description provided for @pmMineNoFarm.
  ///
  /// In ar, this message translates to:
  /// **'أضف مزرعتك لنخبرك بالإصابات المؤكدة في ولايتك.'**
  String get pmMineNoFarm;

  /// No description provided for @pmCases.
  ///
  /// In ar, this message translates to:
  /// **'حالات مؤكدة: {n} · آخرها {date}'**
  String pmCases(int n, String date);

  /// No description provided for @pmAlert.
  ///
  /// In ar, this message translates to:
  /// **'ظهور {pest} في ولايتك هذا الأسبوع'**
  String pmAlert(String pest);

  /// No description provided for @pmAlertMore.
  ///
  /// In ar, this message translates to:
  /// **'افحص مزرعتك، واسأل مهندساً إذا رأيت أعراضاً.'**
  String get pmAlertMore;

  /// No description provided for @pmEmpty.
  ///
  /// In ar, this message translates to:
  /// **'لا إصابات مؤكدة في هذه الفترة.'**
  String get pmEmpty;

  /// No description provided for @pmOffline.
  ///
  /// In ar, this message translates to:
  /// **'دون إنترنت: آخر تحديث {date}'**
  String pmOffline(String date);

  /// No description provided for @pmAbout.
  ///
  /// In ar, this message translates to:
  /// **'تظهر هنا فقط التشخيصات التي أكدها مهندس، مجمّعة حسب الولاية، دون اسم المزارع أو موقع مزرعته. الآفات الحجرية تعلن عنها الوزارة رسمياً ولا تظهر في هذه الخريطة.'**
  String get pmAbout;

  /// No description provided for @pmApprox.
  ///
  /// In ar, this message translates to:
  /// **'تُحدَّد الولاية بأقرب مركز ولاية لموقع المزرعة، فقد تختلف قرب الحدود.'**
  String get pmApprox;

  /// No description provided for @pmLegend.
  ///
  /// In ar, this message translates to:
  /// **'حجم الدائرة يزيد مع عدد الحالات المؤكدة'**
  String get pmLegend;

  /// No description provided for @pmOpenPest.
  ///
  /// In ar, this message translates to:
  /// **'عن الآفة'**
  String get pmOpenPest;

  /// No description provided for @pmAsk.
  ///
  /// In ar, this message translates to:
  /// **'اسأل مهندساً'**
  String get pmAsk;

  /// No description provided for @pmAllWilayats.
  ///
  /// In ar, this message translates to:
  /// **'كل الولايات'**
  String get pmAllWilayats;

  /// No description provided for @authMethodEmail.
  ///
  /// In ar, this message translates to:
  /// **'البريد الإلكتروني'**
  String get authMethodEmail;

  /// No description provided for @authMethodPhone.
  ///
  /// In ar, this message translates to:
  /// **'رقم الهاتف'**
  String get authMethodPhone;

  /// No description provided for @authPhone.
  ///
  /// In ar, this message translates to:
  /// **'رقم الهاتف العُماني'**
  String get authPhone;

  /// No description provided for @authPhoneHint.
  ///
  /// In ar, this message translates to:
  /// **'مثل 9123 4567'**
  String get authPhoneHint;

  /// No description provided for @authSendCode.
  ///
  /// In ar, this message translates to:
  /// **'أرسل رمز التحقق'**
  String get authSendCode;

  /// No description provided for @authCodeSent.
  ///
  /// In ar, this message translates to:
  /// **'أرسلنا رمزاً من 6 أرقام برسالة نصية إلى {phone}.'**
  String authCodeSent(String phone);

  /// No description provided for @authCode.
  ///
  /// In ar, this message translates to:
  /// **'رمز التحقق'**
  String get authCode;

  /// No description provided for @authVerify.
  ///
  /// In ar, this message translates to:
  /// **'تأكيد الدخول'**
  String get authVerify;

  /// No description provided for @authResend.
  ///
  /// In ar, this message translates to:
  /// **'أعد إرسال الرمز'**
  String get authResend;

  /// No description provided for @authChangeNumber.
  ///
  /// In ar, this message translates to:
  /// **'غيّر الرقم'**
  String get authChangeNumber;

  /// No description provided for @authInvalidPhone.
  ///
  /// In ar, this message translates to:
  /// **'اكتب رقم هاتف عُماني صحيحاً: 8 أرقام تبدأ بـ 9 أو 7.'**
  String get authInvalidPhone;

  /// No description provided for @authBadCode.
  ///
  /// In ar, this message translates to:
  /// **'الرمز 6 أرقام.'**
  String get authBadCode;

  /// No description provided for @authWrongCode.
  ///
  /// In ar, this message translates to:
  /// **'الرمز غير صحيح أو انتهت صلاحيته. اطلب رمزاً جديداً.'**
  String get authWrongCode;

  /// No description provided for @authTooMany.
  ///
  /// In ar, this message translates to:
  /// **'طلبات كثيرة. انتظر دقيقة ثم حاول مرة أخرى.'**
  String get authTooMany;

  /// No description provided for @authSmsUnavailable.
  ///
  /// In ar, this message translates to:
  /// **'إرسال الرسائل غير متاح الآن. استعمل البريد الإلكتروني.'**
  String get authSmsUnavailable;

  /// No description provided for @authPhoneNote.
  ///
  /// In ar, this message translates to:
  /// **'رقمك يُستعمل للدخول فقط، ولا يظهر لأي مهندس أو محل.'**
  String get authPhoneNote;

  /// No description provided for @accountDelete.
  ///
  /// In ar, this message translates to:
  /// **'حذف حسابي'**
  String get accountDelete;

  /// No description provided for @accountDeleteTitle.
  ///
  /// In ar, this message translates to:
  /// **'حذف الحساب نهائياً؟'**
  String get accountDeleteTitle;

  /// No description provided for @accountDeleteBody.
  ///
  /// In ar, this message translates to:
  /// **'سنحذف من الخادم حسابك ومزارعك المحفوظة واستشاراتك وصورها وتنبيهاتك. لا يمكن التراجع. التشخيصات التي أكدها مهندس تبقى في خريطة الإصابات دون اسمك. ما حُفظ على هذا الهاتف يبقى حتى تحذفه أو تحذف التطبيق.'**
  String get accountDeleteBody;

  /// No description provided for @accountDeleteCancel.
  ///
  /// In ar, this message translates to:
  /// **'تراجع'**
  String get accountDeleteCancel;

  /// No description provided for @accountDeleteConfirm.
  ///
  /// In ar, this message translates to:
  /// **'احذف نهائياً'**
  String get accountDeleteConfirm;

  /// No description provided for @accountDeleted.
  ///
  /// In ar, this message translates to:
  /// **'حُذف حسابك وبياناتك من الخادم.'**
  String get accountDeleted;

  /// No description provided for @privacyTitle.
  ///
  /// In ar, this message translates to:
  /// **'الخصوصية وشروط الاستخدام'**
  String get privacyTitle;

  /// No description provided for @privacyEntry.
  ///
  /// In ar, this message translates to:
  /// **'الخصوصية وشروط الاستخدام'**
  String get privacyEntry;

  /// No description provided for @privacyUpdated.
  ///
  /// In ar, this message translates to:
  /// **'آخر تحديث: 16 ديسمبر 2026'**
  String get privacyUpdated;

  /// No description provided for @privacyCollectH.
  ///
  /// In ar, this message translates to:
  /// **'ما نجمعه'**
  String get privacyCollectH;

  /// No description provided for @privacyCollect.
  ///
  /// In ar, this message translates to:
  /// **'• دون حساب: لا يُرسل شيء عنك؛ مزارعك وجداولك محفوظة على هاتفك فقط.\n• مع حساب: بريدك أو رقم هاتفك، ومزارعك (الاسم والموقع والمحاصيل)، واستشاراتك وصورها، ونتائج تحاليلك إن حفظتها.\n• الموقع: يُستخدم فقط حين تحدد مزرعتك على الخريطة، ولا يُتتبَّع في الخلفية.\n• الإشعارات: رمز الجهاز لإرسال تذكيرات الري وردود المهندس.'**
  String get privacyCollect;

  /// No description provided for @privacyUseH.
  ///
  /// In ar, this message translates to:
  /// **'كيف نستخدمه'**
  String get privacyUseH;

  /// No description provided for @privacyUse.
  ///
  /// In ar, this message translates to:
  /// **'• لحساب جداول الري والتسميد لمزرعتك، ولعرض ملاءمة المحاصيل لموقعك.\n• لإيصال استشارتك وصورها إلى مهندس زراعي، وإرسال رده إليك.\n• خريطة الإصابات تعرض عدد الحالات المؤكدة لكل ولاية فقط، دون اسمك أو موقع مزرعتك.\n• لا نبيع بياناتك ولا نعرض إعلانات.'**
  String get privacyUse;

  /// No description provided for @privacyShareH.
  ///
  /// In ar, this message translates to:
  /// **'مع من نشاركه'**
  String get privacyShareH;

  /// No description provided for @privacyShare.
  ///
  /// In ar, this message translates to:
  /// **'• المهندس الذي يتولى استشارتك يرى سؤالك وصورك ومحصولك وولايتك.\n• مزودو الخدمة الذين يشغّلون التطبيق: Supabase (قاعدة البيانات والتخزين)، وخدمات الإشعارات (Firebase وHuawei)، ومزود الرسائل النصية لرمز الدخول، وAnthropic لإجابات المرشد الذكي (تُرسل أسئلتك إليه دون اسمك).\n• الجهات الرسمية إذا طلبها القانون العُماني، أو للإبلاغ عن آفة حجرية بلا بياناتك الشخصية.'**
  String get privacyShare;

  /// No description provided for @privacyKeepH.
  ///
  /// In ar, this message translates to:
  /// **'الحفظ والحذف'**
  String get privacyKeepH;

  /// No description provided for @privacyKeep.
  ///
  /// In ar, this message translates to:
  /// **'تبقى بياناتك ما دام حسابك قائماً. تستطيع حذف حسابك وكل بياناتك من الخادم في أي وقت من «الحساب» ← «حذف حسابي».'**
  String get privacyKeep;

  /// No description provided for @privacyTermsH.
  ///
  /// In ar, this message translates to:
  /// **'شروط الاستخدام'**
  String get privacyTermsH;

  /// No description provided for @privacyTerms.
  ///
  /// In ar, this message translates to:
  /// **'• التطبيق إرشادي؛ الأرقام تقديرات من مصادر علمية مذكورة، والقرار النهائي لك أو لمهندس يعاين مزرعتك.\n• المبيدات: اتبع ملصق العبوة وفترة الأمان قبل الحصاد، ولا تستخدم مبيداً محظوراً في عُمان.\n• لا تُرسل صوراً أو نصوصاً لا تخصك أو تسيء لغيرك.'**
  String get privacyTerms;

  /// No description provided for @privacyContactH.
  ///
  /// In ar, this message translates to:
  /// **'التواصل'**
  String get privacyContactH;

  /// No description provided for @privacyContact.
  ///
  /// In ar, this message translates to:
  /// **'للأسئلة عن خصوصيتك: {email}'**
  String privacyContact(String email);

  /// No description provided for @plantingWindowTitle.
  ///
  /// In ar, this message translates to:
  /// **'مواعيد الزراعة في التجارب العُمانية'**
  String get plantingWindowTitle;

  /// No description provided for @plantingWindowAllOman.
  ///
  /// In ar, this message translates to:
  /// **'كل عُمان'**
  String get plantingWindowAllOman;

  /// No description provided for @plantingWindowRange.
  ///
  /// In ar, this message translates to:
  /// **'من {start} إلى {end}'**
  String plantingWindowRange(String start, String end);

  /// No description provided for @growthDiagramSemantics.
  ///
  /// In ar, this message translates to:
  /// **'مخطط مرسوم لنمو النبات من الزراعة إلى الحصاد خلال {days} يوماً'**
  String growthDiagramSemantics(int days);

  /// No description provided for @partRoot.
  ///
  /// In ar, this message translates to:
  /// **'الجذر'**
  String get partRoot;

  /// No description provided for @partStem.
  ///
  /// In ar, this message translates to:
  /// **'الساق'**
  String get partStem;

  /// No description provided for @partLeaf.
  ///
  /// In ar, this message translates to:
  /// **'الورقة'**
  String get partLeaf;

  /// No description provided for @partFlower.
  ///
  /// In ar, this message translates to:
  /// **'الزهرة'**
  String get partFlower;

  /// No description provided for @partFruit.
  ///
  /// In ar, this message translates to:
  /// **'الثمرة'**
  String get partFruit;

  /// No description provided for @partTrunk.
  ///
  /// In ar, this message translates to:
  /// **'الجذع'**
  String get partTrunk;

  /// No description provided for @partCanopy.
  ///
  /// In ar, this message translates to:
  /// **'التاج'**
  String get partCanopy;

  /// No description provided for @growthDay.
  ///
  /// In ar, this message translates to:
  /// **'يوم {day}'**
  String growthDay(int day);

  /// No description provided for @growthYouAreHere.
  ///
  /// In ar, this message translates to:
  /// **'مزرعتك: يوم {day}'**
  String growthYouAreHere(int day);

  /// No description provided for @statLitres.
  ///
  /// In ar, this message translates to:
  /// **'لتر'**
  String get statLitres;

  /// No description provided for @statWaterToday.
  ///
  /// In ar, this message translates to:
  /// **'ري اليوم'**
  String get statWaterToday;

  /// No description provided for @statToday.
  ///
  /// In ar, this message translates to:
  /// **'اليوم'**
  String get statToday;

  /// No description provided for @statDays.
  ///
  /// In ar, this message translates to:
  /// **'يوم'**
  String get statDays;

  /// No description provided for @statNextSpray.
  ///
  /// In ar, this message translates to:
  /// **'الرش القادم'**
  String get statNextSpray;

  /// No description provided for @storeSponsored.
  ///
  /// In ar, this message translates to:
  /// **'ممول'**
  String get storeSponsored;

  /// No description provided for @storeSponsoredNote.
  ///
  /// In ar, this message translates to:
  /// **'«ممول» يعني أن المحل دفع ليظهر أولاً في قائمة المحلات فقط. توصيات التطبيق (المنتج والجرعة وأرخص محل) لا تتأثر بالدفع.'**
  String get storeSponsoredNote;

  /// No description provided for @spBuyTitle.
  ///
  /// In ar, this message translates to:
  /// **'أين تشتري هذا المبيد'**
  String get spBuyTitle;

  /// No description provided for @spBuyNone.
  ///
  /// In ar, this message translates to:
  /// **'لا يبيع أي محل في المتجر منتجاً بهذه المادة الفعالة بعد.'**
  String get spBuyNone;

  /// No description provided for @spBuyLine.
  ///
  /// In ar, this message translates to:
  /// **'{shop}: {packs} × عبوة {pack} {unit} = {cost} ر.ع'**
  String spBuyLine(
    String shop,
    String packs,
    String pack,
    String unit,
    String cost,
  );

  /// No description provided for @spBuyNote.
  ///
  /// In ar, this message translates to:
  /// **'الكمية حُسبت من ملصق هذا المنتج نفسه؛ اقرأ الملصق قبل الرش.'**
  String get spBuyNote;

  /// No description provided for @spOrderMessage.
  ///
  /// In ar, this message translates to:
  /// **'السلام عليكم، أرغب في طلب:\n{items}\nمن تطبيق مزارع عُمان.'**
  String spOrderMessage(String items);

  /// No description provided for @ipTitle.
  ///
  /// In ar, this message translates to:
  /// **'حلول مبتكرة'**
  String get ipTitle;

  /// No description provided for @ipEntrySub.
  ///
  /// In ar, this message translates to:
  /// **'الزراعة البينية، الزراعة تحت النخيل، الدورة الزراعية، الزراعة بدون تربة'**
  String get ipEntrySub;

  /// No description provided for @ipIntro.
  ///
  /// In ar, this message translates to:
  /// **'طرق زراعة تحسّن استعمال الأرض والماء وتقلل الآفات. لكل طريقة فوائدها وما يجب الانتباه له، ومصدرها العلمي.'**
  String get ipIntro;

  /// No description provided for @ipEmpty.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد حلول منشورة بعد. يراجعها المهندس الزراعي قبل نشرها.'**
  String get ipEmpty;

  /// No description provided for @ipBenefits.
  ///
  /// In ar, this message translates to:
  /// **'الفائدة'**
  String get ipBenefits;

  /// No description provided for @ipCautions.
  ///
  /// In ar, this message translates to:
  /// **'انتبه'**
  String get ipCautions;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
