// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get appTitle => 'مزارع عُمان';

  @override
  String get tabHome => 'الرئيسية';

  @override
  String get tabMap => 'الخريطة';

  @override
  String get tabCalendar => 'التقويم';

  @override
  String get tabFarm => 'مزرعتي';

  @override
  String get tabStore => 'المتجر';

  @override
  String get settings => 'الإعدادات';

  @override
  String get language => 'اللغة';

  @override
  String get arabic => 'العربية';

  @override
  String get english => 'English';

  @override
  String get comingSoon => 'قريباً';

  @override
  String get draftBanner => 'مسودة — قيد المراجعة';

  @override
  String get source => 'المصدر';

  @override
  String get emptyCrops => 'لا توجد محاصيل منشورة بعد';

  @override
  String get searchCrops => 'ابحث عن محصول';

  @override
  String get allCategories => 'الكل';

  @override
  String get categoryVegetable => 'خضروات';

  @override
  String get categoryFruit => 'فواكه';

  @override
  String get categoryLegume => 'بقوليات';

  @override
  String get categoryCereal => 'حبوب';

  @override
  String get categoryForage => 'أعلاف';

  @override
  String get categoryOrnamental => 'زينة';

  @override
  String get categoryMedicinalAromatic => 'نباتات طبية وعطرية';

  @override
  String get categoryTree => 'أشجار';

  @override
  String get loading => 'جارٍ التحميل…';

  @override
  String get loadError => 'تعذّر تحميل البيانات. حاول مرة أخرى.';

  @override
  String get noData => 'لا توجد بيانات';

  @override
  String get noMatches => 'لا توجد نتائج مطابقة';

  @override
  String get scientificName => 'الاسم العلمي';

  @override
  String get categories => 'الفئات';

  @override
  String get requirements => 'متطلبات المحصول';

  @override
  String get tMin => 'درجة الحرارة الدنيا (°م)';

  @override
  String get tOptLow => 'درجة الحرارة المثلى الدنيا (°م)';

  @override
  String get tOptHigh => 'درجة الحرارة المثلى العليا (°م)';

  @override
  String get tMax => 'درجة الحرارة العظمى (°م)';

  @override
  String get chillHours => 'ساعات البرودة';

  @override
  String get eceThreshold => 'حد تحمّل الملوحة (dS/m)';

  @override
  String get phRange => 'درجة الحموضة (pH)';

  @override
  String get soilTexture => 'قوام التربة';

  @override
  String get textureSand => 'رملية';

  @override
  String get textureLoam => 'طميية';

  @override
  String get textureClay => 'طينية';

  @override
  String get altitude => 'الارتفاع (م)';

  @override
  String get seasonLength => 'طول الموسم (يوم)';

  @override
  String get growthStages => 'مراحل النمو';

  @override
  String get stageName => 'المرحلة';

  @override
  String get stageDays => 'المدة (يوم)';

  @override
  String get stageKc => 'معامل المحصول Kc';

  @override
  String get stageInitial => 'أولية';

  @override
  String get stageDevelopment => 'نمو خضري';

  @override
  String get stageMid => 'منتصف الموسم';

  @override
  String get stageLate => 'نهاية الموسم';

  @override
  String get sourcePublisher => 'الناشر';

  @override
  String get sourceYear => 'السنة';

  @override
  String get sourcePage => 'الصفحة';

  @override
  String get openLink => 'فتح الرابط';

  @override
  String get linkOpenFailed => 'تعذّر فتح الرابط';

  @override
  String get close => 'إغلاق';

  @override
  String get admin => 'المدير';

  @override
  String get adminNeedsBackend => 'لوحة المدير تتطلب الاتصال بالخادم';

  @override
  String get adminNotAuthorized => 'هذا الحساب ليس لديه صلاحية المدير';

  @override
  String get email => 'البريد الإلكتروني';

  @override
  String get password => 'كلمة المرور';

  @override
  String get signIn => 'تسجيل الدخول';

  @override
  String get signInFailed => 'فشل تسجيل الدخول';

  @override
  String get signOut => 'تسجيل الخروج';

  @override
  String get publishReviewed => 'نشر المراجَع';

  @override
  String get publishConfirmTitle => 'تأكيد النشر';

  @override
  String publishConfirmBody(String table) {
    return 'سيتم نشر جميع الصفوف التي تمت مراجعتها في «$table». هل تريد المتابعة؟';
  }

  @override
  String get cancel => 'إلغاء';

  @override
  String get confirm => 'تأكيد';

  @override
  String publishedRows(int count) {
    return 'تم نشر $count صفاً';
  }

  @override
  String get operationFailed => 'فشلت العملية. حاول مرة أخرى.';

  @override
  String get statusDraft => 'مسودة';

  @override
  String get statusReviewed => 'تمت المراجعة';

  @override
  String get statusPublished => 'منشور';

  @override
  String get tableGovernorates => 'المحافظات';

  @override
  String get tableWilayats => 'الولايات';

  @override
  String get tableCrops => 'المحاصيل';

  @override
  String get tableCropRequirements => 'متطلبات المحاصيل';

  @override
  String get tableCropStages => 'مراحل النمو';

  @override
  String get tableLabel => 'الجدول';

  @override
  String get monthlyKc => 'معامل المحصول الشهري';

  @override
  String monthName(String month) {
    String _temp0 = intl.Intl.selectLogic(month, {
      'm1': 'يناير',
      'm2': 'فبراير',
      'm3': 'مارس',
      'm4': 'أبريل',
      'm5': 'مايو',
      'm6': 'يونيو',
      'm7': 'يوليو',
      'm8': 'أغسطس',
      'm9': 'سبتمبر',
      'm10': 'أكتوبر',
      'm11': 'نوفمبر',
      'm12': 'ديسمبر',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String get monthColumn => 'الشهر';

  @override
  String get kcMonthlyPartial => 'القيم متاحة لبعض الأشهر فقط';

  @override
  String get tableCropKcMonthly => 'معامل المحصول الشهري';

  @override
  String get homeTagline => 'دليل المحاصيل لمزارع عُمان، وكل معلومة بمصدرها';

  @override
  String get glanceOptTemp => 'الحرارة المثلى';

  @override
  String get glanceSeason => 'طول الموسم';

  @override
  String get glanceSalinity => 'تحمّل ملوحة التربة';

  @override
  String get unitDays => 'يوم';

  @override
  String get unitCelsius => '°م';

  @override
  String get unitSalinity => 'dS/m';

  @override
  String get waterNeedTitle => 'احتياج الماء خلال الموسم';

  @override
  String get waterNeedHelp =>
      'معامل المحصول Kc يبيّن كم يحتاج المحصول من الماء مقارنةً بعشب مرجعي: 1 يعني مثله، وأقل من 1 يعني أقل منه.';

  @override
  String seasonTotal(int days) {
    return 'مدة الموسم $days يوم';
  }

  @override
  String get groupTemperature => 'الحرارة';

  @override
  String get groupSoil => 'التربة والماء';

  @override
  String get groupPlace => 'الموقع والموسم';

  @override
  String get comingMap => 'أي المحاصيل تناسب ولايتك وأرضك.';

  @override
  String get comingCalendar => 'مواعيد الزراعة والري لكل محصول على مدار السنة.';

  @override
  String get comingFarm => 'سجّل محاصيلك واحصل على تذكير بمواعيد العناية بها.';

  @override
  String get comingStore => 'محلات البذور والأسمدة والمستلزمات القريبة منك.';

  @override
  String get salinityShort => 'ملوحة';

  @override
  String get greetingMorning => 'صباح الخير';

  @override
  String get greetingEvening => 'مساء الخير';

  @override
  String get homeHeadline => 'ماذا ستزرع اليوم؟';

  @override
  String get farmTitle => 'مزرعتي';

  @override
  String get farmEmptyTitle => 'لم تضف محاصيل بعد';

  @override
  String get farmEmptyBody =>
      'أضف ما زرعته وتاريخ زراعته، وسيخبرك التطبيق بمرحلته واحتياجه من الماء وموعد حصاده.';

  @override
  String get farmAdd => 'أضف محصولاً';

  @override
  String get farmPickCrop => 'ماذا زرعت؟';

  @override
  String get farmPickDate => 'متى زرعته؟';

  @override
  String get farmSave => 'أضف إلى مزرعتي';

  @override
  String get farmRemove => 'احذف من مزرعتي';

  @override
  String farmRemoveConfirm(String crop) {
    return 'هل تريد حذف $crop من مزرعتي؟';
  }

  @override
  String farmRemoved(String crop) {
    return 'حُذف $crop';
  }

  @override
  String farmPlantedOn(String date) {
    return 'زُرع في $date';
  }

  @override
  String farmDayOf(int day, int total) {
    return 'اليوم $day من $total';
  }

  @override
  String farmNotStarted(String date) {
    return 'يبدأ موسمه في $date';
  }

  @override
  String get farmFinished => 'انتهى الموسم: وقت الحصاد';

  @override
  String farmDaysToHarvest(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'الحصاد بعد $n يوم',
      many: 'الحصاد بعد $n يومًا',
      few: 'الحصاد بعد $n أيام',
      two: 'الحصاد بعد يومين',
      one: 'الحصاد بعد يوم واحد',
      zero: 'الحصاد اليوم',
    );
    return '$_temp0';
  }

  @override
  String get farmKcToday => 'حاجة الماء اليوم';

  @override
  String get farmKcMonth => 'حاجة الماء هذا الشهر';

  @override
  String farmDaysSince(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'منذ $n يوم',
      many: 'منذ $n يومًا',
      few: 'منذ $n أيام',
      two: 'منذ يومين',
      one: 'منذ يوم واحد',
      zero: 'زُرع اليوم',
    );
    return '$_temp0';
  }

  @override
  String get farmNoStageData => 'لا توجد بعد بيانات مراحل نمو لهذا المحصول';

  @override
  String get undo => 'تراجع';

  @override
  String get calendarTitle => 'التقويم';

  @override
  String get calendarHijriNote =>
      'حسب تقويم أم القرى، وقد يختلف يوماً عن رؤية الهلال في عُمان، إلى أن يُدخل المدير بداية الشهر المعلنة رسمياً.';

  @override
  String get calendarHijriSuffix => 'هـ';

  @override
  String get calendarUpcoming => 'القادم في مزرعتي';

  @override
  String get calendarDayEvents => 'في هذا اليوم';

  @override
  String get calendarNoEventsDay => 'لا مواعيد في هذا اليوم';

  @override
  String get calendarEmptyFarm =>
      'أضف محاصيلك في «مزرعتي» لترى هنا مواعيد مراحل نموها وحصادها.';

  @override
  String get calendarGoToFarm => 'اذهب إلى مزرعتي';

  @override
  String get calendarPlantNowLater =>
      '«ماذا أزرع هذا الشهر في منطقتي» يُضاف عند اعتماد مصدر موثّق لمواعيد الزراعة في كل منطقة.';

  @override
  String eventPlanted(String crop) {
    return 'زراعة $crop';
  }

  @override
  String eventStageStarts(String crop, String stage) {
    return '$crop: تبدأ مرحلة $stage';
  }

  @override
  String eventHarvest(String crop) {
    return '$crop: موعد الحصاد';
  }

  @override
  String inDays(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'بعد $n يوم',
      many: 'بعد $n يومًا',
      few: 'بعد $n أيام',
      two: 'بعد يومين',
      one: 'غداً',
      zero: 'اليوم',
    );
    return '$_temp0';
  }

  @override
  String get previousMonth => 'الشهر السابق';

  @override
  String get nextMonth => 'الشهر التالي';

  @override
  String get calendarHijriOfficial =>
      'حسب الإعلان الرسمي لبداية الشهر في سلطنة عُمان.';

  @override
  String get hijriAdminTitle => 'بداية الشهر الهجري في عُمان';

  @override
  String get hijriAdminHelp =>
      'أدخل بداية كل شهر كما أُعلنت رسمياً في عُمان، ليظهر التاريخ الهجري الصحيح في التقويم.';

  @override
  String get hijriAdminAdd => 'أدخل بداية شهر';

  @override
  String get hijriYear => 'السنة الهجرية';

  @override
  String get hijriMonth => 'الشهر الهجري';

  @override
  String get hijriStartsOn => 'أول أيامه (ميلادي)';

  @override
  String get hijriSource => 'مصدر الإعلان';

  @override
  String hijriSaved(String month, int year) {
    return 'حُفظت بداية $month $year';
  }

  @override
  String get save => 'احفظ';

  @override
  String get storeTitle => 'المتجر';

  @override
  String get storeNeedsInternet =>
      'المتجر يحتاج اتصالاً بالإنترنت لعرض المحلات وأسعارها.';

  @override
  String get storeEmpty => 'لا توجد محلات معتمدة بعد';

  @override
  String get storeEmptyBody =>
      'عندما تسجّل المحلات ويعتمدها المدير ستظهر هنا مع منتجاتها وأسعارها.';

  @override
  String get storeOwnerCta => 'هل لديك محل مستلزمات زراعية؟';

  @override
  String get storeRegisterButton => 'سجّل محلك';

  @override
  String get storeMyShopButton => 'محلي';

  @override
  String get shopCall => 'اتصل';

  @override
  String get shopWhatsapp => 'واتساب';

  @override
  String get shopNoProducts => 'لم يضف المحل منتجات بعد';

  @override
  String get productUnavailable => 'غير متوفر حالياً';

  @override
  String priceOmr(String price) {
    return '$price ر.ع.';
  }

  @override
  String get priceOnRequest => 'السعر عند الاتصال';

  @override
  String get catSeeds => 'بذور';

  @override
  String get catSeedlings => 'شتلات';

  @override
  String get catFertilizer => 'أسمدة';

  @override
  String get catPesticide => 'مبيدات';

  @override
  String get catIrrigation => 'ري';

  @override
  String get catTools => 'أدوات';

  @override
  String get catOther => 'أخرى';

  @override
  String get myShopTitle => 'محلي';

  @override
  String get signInToRegister => 'سجّل الدخول أو أنشئ حساباً لتسجيل محلك.';

  @override
  String get createAccount => 'أنشئ حساباً';

  @override
  String get haveAccount => 'لدي حساب';

  @override
  String get confirmEmailSent =>
      'أرسلنا رسالة إلى بريدك. افتحها لتأكيد الحساب، ثم سجّل الدخول.';

  @override
  String get shopName => 'اسم المحل';

  @override
  String get shopWilayat => 'الولاية';

  @override
  String get shopPhone => 'رقم الهاتف';

  @override
  String get shopWhatsappField => 'رقم الواتساب (اختياري)';

  @override
  String get shopAddress => 'العنوان (اختياري)';

  @override
  String get registerShop => 'أرسل للاعتماد';

  @override
  String get saveShop => 'احفظ التعديلات';

  @override
  String get shopPendingNote =>
      'محلك بانتظار اعتماد المدير. أضف منتجاتك الآن، وستظهر للمزارعين بعد الاعتماد.';

  @override
  String get shopApprovedNote => 'محلك معتمد وظاهر للمزارعين.';

  @override
  String get shopSuspendedNote =>
      'أوقف المدير ظهور محلك. تواصل معه لمعرفة السبب.';

  @override
  String get productsTitle => 'المنتجات';

  @override
  String get addProduct => 'أضف منتجاً';

  @override
  String get productName => 'اسم المنتج';

  @override
  String get productCategory => 'النوع';

  @override
  String get productPrice => 'السعر (ر.ع.)';

  @override
  String get productUnit => 'الوحدة، مثل: كيس 50 كغ';

  @override
  String get productAvailable => 'متوفر';

  @override
  String get delete => 'احذف';

  @override
  String get fieldRequired => 'هذا الحقل مطلوب';

  @override
  String get invalidPhone => 'اكتب رقماً صحيحاً، مثل 9123 4567';

  @override
  String get invalidPrice => 'اكتب سعراً صحيحاً';

  @override
  String get pendingShops => 'محلات بانتظار الاعتماد';

  @override
  String get approveShop => 'اعتمد';

  @override
  String get suspendShop => 'أوقف';

  @override
  String get noPendingShops => 'لا محلات بانتظار الاعتماد';

  @override
  String get saved => 'حُفظ';

  @override
  String get mapTitle => 'الخريطة';

  @override
  String get mapPickCrop => 'اختر محصولاً';

  @override
  String get mapPlantIn => 'الزراعة في';

  @override
  String get mapTapHint => 'اضغط على أي مكان في الخريطة لترى التفاصيل.';

  @override
  String get mapModelNote =>
      'تقدير بالنموذج من الحرارة الشهرية والارتفاع فقط، ولا يشمل التربة والملوحة والمياه بعد.';

  @override
  String get mapNoRequirements =>
      'لا توجد بعد متطلبات حرارة موثّقة لهذا المحصول، فلا يمكن حساب ملاءمته.';

  @override
  String get envElevation => 'الارتفاع';

  @override
  String get envTavg => 'متوسط الحرارة';

  @override
  String get envTmin => 'متوسط الصغرى';

  @override
  String get envTmax => 'متوسط العظمى';

  @override
  String get mapScore => 'درجة الملاءمة';

  @override
  String get mapSources =>
      'المناخ والارتفاع: WorldClim 2.1 (Fick & Hijmans 2017). القوام والحموضة: SoilGrids 2.0 (Poggio وآخرون 2021، ISRIC). الملوحة: HWSD v2.0 (FAO و IIASA 2023، CC BY-NC-SA 3.0 IGO). صلاحية الأرض: الخريطة العامة للتربة في سلطنة عُمان (وزارة الزراعة والثروة السمكية والفاو، 1990)، رُقمنت من صور الأطلس. حدود عُمان: © مساهمو OpenStreetMap.';

  @override
  String get mapLoading => 'جارٍ تحميل الخريطة…';

  @override
  String get mapLayerSuit => 'الملاءمة';

  @override
  String get mapLayerTexture => 'القوام';

  @override
  String get mapLayerPh => 'الحموضة';

  @override
  String get soilUnknown => 'لا بيانات';

  @override
  String get phUpTo7 => '7.0 أو أقل';

  @override
  String get ph7to75 => '7.0 – 7.5';

  @override
  String get ph75to8 => '7.5 – 8.0';

  @override
  String get phAbove8 => 'أعلى من 8.0';

  @override
  String get soilTitle => 'التربة (أعلى 30 سم)';

  @override
  String soilSandClay(String sand, String clay) {
    return 'رمل $sand% · طين $clay%';
  }

  @override
  String get soilConditionsTitle => 'شروط التربة لهذا المحصول';

  @override
  String condTexture(String texture) {
    return 'قوام التربة هنا ($texture) ليس من الأنواع المناسبة للمحصول';
  }

  @override
  String condPhHigh(String value, String limit) {
    return 'التربة قلوية: pH $value أعلى من حد المحصول $limit';
  }

  @override
  String condPhLow(String value, String limit) {
    return 'التربة حمضية: pH $value أقل من حد المحصول $limit';
  }

  @override
  String get soilNoConditions => 'لا شروط تربة لهذا المحصول هنا';

  @override
  String get soilNote =>
      'القوام والحموضة من SoilGrids (تقدير عالمي بدقة 5 كم)، والملوحة من قاعدة HWSD v2.0 (خرائط أقدم وأخشن، والملوحة تتغير بالري ومياه الآبار). قد لا تمثّل تربة مزرعتك؛ افحص التربة والماء قبل الزراعة.';

  @override
  String get mapLayerSalinity => 'الملوحة';

  @override
  String get soilSalinity => 'الملوحة';

  @override
  String get salNone => 'غير مالحة (أقل من 2)';

  @override
  String get salSlight => 'خفيفة (2–4)';

  @override
  String get salModerate => 'متوسطة (4–8)';

  @override
  String get salStrong => 'شديدة (8–16)';

  @override
  String get salVeryStrong => 'شديدة جدًا (أكثر من 16)';

  @override
  String condSalinity(String value, String limit) {
    return 'ملوحة التربة $value أعلى من حد تحمّل المحصول $limit، فيُتوقع نقص في الإنتاج';
  }

  @override
  String get waterTitle => 'ماء الري';

  @override
  String get waterEmptyBody =>
      'أدخل نتيجة فحص المختبر لماء البئر أو الفلج، وسيخبرك التطبيق بجودته وأثره على محاصيلك.';

  @override
  String get waterAddTest => 'أدخل نتيجة فحص الماء';

  @override
  String get waterNewTest => 'فحص جديد';

  @override
  String get waterSheetTitle => 'نتيجة فحص الماء';

  @override
  String get waterSourceLabel => 'مصدر الماء';

  @override
  String get waterSourceWell => 'بئر';

  @override
  String get waterSourceFalaj => 'فلج';

  @override
  String get waterSourceDesal => 'مياه محلاة';

  @override
  String get waterSourceOther => 'أخرى';

  @override
  String get waterDate => 'تاريخ الفحص';

  @override
  String get waterEcLabel => 'الملوحة (أهم قيمة في الفحص)';

  @override
  String get waterEcField => 'EC أو TDS كما في ورقة المختبر';

  @override
  String get waterEcRequired => 'أدخل الملوحة بالوحدة المكتوبة في ورقة الفحص';

  @override
  String get waterOptional => 'قيم إضافية إن وُجدت في الفحص';

  @override
  String get waterInvalid => 'قيمة غير صحيحة';

  @override
  String get waterSprinkler => 'أروي بالرش';

  @override
  String get waterSprinklerHint => 'الرش يبلل الأوراق، فتنخفض حدود الكلوريد';

  @override
  String get waterSave => 'احفظ الفحص';

  @override
  String get waterVerdictNone => 'صالح للري دون قيود';

  @override
  String get waterVerdictSlight => 'صالح للري مع الحذر';

  @override
  String get waterVerdictSevere => 'قيود شديدة على استخدامه للري';

  @override
  String get paramSalinity => 'الملوحة';

  @override
  String get paramInfiltration => 'نفاذية التربة';

  @override
  String get paramSodium => 'الصوديوم';

  @override
  String get paramChloride => 'الكلوريد';

  @override
  String get paramBoron => 'البورون';

  @override
  String get sevNone => 'لا قيود';

  @override
  String get sevSlight => 'قيود خفيفة إلى متوسطة';

  @override
  String get sevSevere => 'قيود شديدة';

  @override
  String get adviceSalinity =>
      'أعطِ ماءً زائدًا لغسل الأملاح من منطقة الجذور، واختر محاصيل تتحمل الملوحة.';

  @override
  String get adviceInfiltration =>
      'قد تتكوّن قشرة على سطح التربة تمنع تسرب الماء؛ الجبس الزراعي يحسّن النفاذية.';

  @override
  String get adviceSodium => 'خطر تسمم الجذور بالصوديوم، خاصة في الأشجار.';

  @override
  String get adviceChloride =>
      'قد يحرق أطراف الأوراق، خاصة في الحمضيات والعنب.';

  @override
  String get adviceBoron =>
      'البورون الزائد يضر المحاصيل الحساسة كالحمضيات والبقوليات.';

  @override
  String get advicePh =>
      'خارج المدى الطبيعي (6.5–8.4)؛ اطلب من المختبر فحص البيكربونات.';

  @override
  String get waterOnCrops => 'أثره على محاصيلك';

  @override
  String waterYield(String pct) {
    return 'الإنتاج المتوقع نحو $pct';
  }

  @override
  String get waterWithinTolerance => 'ضمن تحمّله';

  @override
  String get waterAboveTolerance => 'فوق تحمّله: يُتوقع نقص في الإنتاج';

  @override
  String get waterNoThreshold => 'لا يوجد حد ملوحة موثّق';

  @override
  String waterCropMax(String ec) {
    return 'يتحمّل حتى $ec في ماء الري';
  }

  @override
  String get waterAddCropsHint => 'أضف محاصيلك لترى أثر هذا الماء عليها.';

  @override
  String get waterHistory => 'الفحوصات السابقة';

  @override
  String get waterDelete => 'احذف الفحص';

  @override
  String get waterDeleteConfirm => 'هل تريد حذف هذا الفحص؟';

  @override
  String get waterNote =>
      'المعايير: نشرة الفاو للري والصرف رقم 29 (أيرز وويستكوت، 1985). يُقدَّر الإنتاج بمعادلة ماس وهوفمان على افتراض أن ملوحة التربة تبلغ مرة ونصف ملوحة الماء (غسيل 15–20%). يبقى الفحص على جهازك فقط.';

  @override
  String get mapLayerLand => 'صلاحية الأرض';

  @override
  String get landS1 => 'صالحة (S1)';

  @override
  String get landS2 => 'صالحة بقيود (S2)';

  @override
  String get landN => 'غير صالحة للري (N)';

  @override
  String get landNoSheet => 'لوحة غير متوفرة';

  @override
  String get siteTitle => 'تقييم الموقع';

  @override
  String get sitePotential => 'الإمكانيات';

  @override
  String get siteChallenges => 'التحديات';

  @override
  String get siteClimateTitle => 'المناخ والارتفاع';

  @override
  String get siteLandS1 =>
      'أرض صالحة للزراعة المروية بدرجة عالية إلى متوسطة (أطلس التربة 1990)';

  @override
  String get siteLandS2 =>
      'أرض صالحة للزراعة المروية بقيود تحتاج معالجة (أطلس التربة 1990)';

  @override
  String get siteLandN =>
      'أرض غير صالحة للزراعة المروية الواسعة (أطلس التربة 1990)؛ قد تصلح مساحات صغيرة بعد فحص التربة';

  @override
  String get siteLandNoSheet => 'لوحة أطلس التربة لهذه المنطقة غير متوفرة بعد';

  @override
  String siteNonSaline(String v) {
    return 'تربة غير مالحة ($v)';
  }

  @override
  String siteSalineSlight(String v) {
    return 'ملوحة خفيفة ($v): تتأثر المحاصيل الحساسة';
  }

  @override
  String siteSalineModerate(String v) {
    return 'ملوحة متوسطة ($v): اختر محاصيل متحملة واغسل الأملاح بالري';
  }

  @override
  String siteSalineStrong(String v) {
    return 'ملوحة شديدة ($v): لا يصلح إلا القليل من المحاصيل المتحملة';
  }

  @override
  String get siteLoam => 'قوام طميي: احتفاظ جيد بالماء والعناصر';

  @override
  String get siteSandy =>
      'تربة رملية: تحتفظ بالماء والسماد قليلًا، والري بالتنقيط أنسب';

  @override
  String get siteClayey => 'تربة طينية: صرف بطيء، احذر تجمع الماء والأملاح';

  @override
  String siteAlkaline(String v) {
    return 'تربة قلوية (pH $v): قد يقل امتصاص الحديد والزنك والفوسفور';
  }

  @override
  String siteMountainous(String v) {
    return 'تضاريس جبلية (فرق ارتفاع $v م في المحيط): منحدرات وتربة ضحلة';
  }

  @override
  String siteRolling(String v) {
    return 'أرض متموجة (فرق ارتفاع $v م في المحيط)';
  }

  @override
  String siteHighland(String v) {
    return 'مرتفعات ($v م): صيف أقل حرارة';
  }

  @override
  String siteSummerHeat(String v, String month) {
    return 'حرارة صيف شديدة: متوسط العظمى $v° في $month';
  }

  @override
  String siteWinterCold(String v, String month) {
    return 'برودة شتاء: متوسط الصغرى $v° في $month، خطر على المحاصيل الحساسة';
  }

  @override
  String siteMildWinter(String v, String month) {
    return 'شتاء معتدل (متوسط الصغرى $v° في $month) مناسب لموسم الخضار';
  }

  @override
  String siteCropsNow(String month, String crops) {
    return 'محاصيل تناسب حرارتها الزراعة في $month: $crops';
  }

  @override
  String get listSeparator => '، ';

  @override
  String get calendarSubtitle => 'مواعيد مزرعتك بالتاريخين الهجري والميلادي';

  @override
  String get farmSubtitle => 'محاصيلك وماء ريّها في مكان واحد';

  @override
  String get mapSubtitle => 'اختر محصولًا وشهرًا لترى أين يناسب في عُمان';

  @override
  String get storeSubtitle => 'محلات المستلزمات الزراعية في ولايتك';

  @override
  String get storeOfflineTitle => 'المتجر يحتاج اتصالًا بالإنترنت';

  @override
  String cropsHeading(int n) {
    return 'المحاصيل ($n)';
  }

  @override
  String tempBand(String range) {
    return 'الحرارة المثلى $range°';
  }

  @override
  String get settingsSubtitle => 'اللغة والإدارة';

  @override
  String get settingsAbout => 'عن التطبيق';

  @override
  String get settingsAboutBody =>
      'بيانات المحاصيل من الفاو ومصادر محكّمة، يراجعها مالك المشروع قبل نشرها.';

  @override
  String get retry => 'أعد المحاولة';

  @override
  String get mapAboutData => 'عن البيانات ومصادرها';

  @override
  String get mapChangeCrop => 'تغيير';

  @override
  String mapSuitShare(String share, String month) {
    return 'ملائم أو ملائم جداً في $share من أراضي عُمان عند الزراعة في $month';
  }

  @override
  String get mapTapHintShort => 'اضغط على أي مكان لتقييمه';

  @override
  String get farmOverviewCrops => 'محاصيل في مزرعتك';

  @override
  String get farmNextHarvest => 'أقرب حصاد';

  @override
  String get farmWaterStatus => 'ماء الري';

  @override
  String get farmWaterUntested => 'لم يُفحص بعد';

  @override
  String get farmNoHarvestSoon => 'لا مواعيد بعد';

  @override
  String get waterSourcesTitle => 'المعايير والمصدر';

  @override
  String get mapLayerTerrain => 'التضاريس';

  @override
  String get unitMeters => 'م';

  @override
  String get calendarJumpToday => 'اليوم';

  @override
  String get calendarGregorian => 'ميلادي';

  @override
  String get calendarHijri => 'هجري';

  @override
  String calendarMoonAge(int n) {
    return 'عمر القمر $n يوم';
  }

  @override
  String get storeWhatTitle => 'ماذا ستجد في المتجر';

  @override
  String get storeFeatShops => 'محلات المستلزمات الزراعية في ولايتك';

  @override
  String get storeFeatPrices => 'منتجاتها وأسعارها';

  @override
  String get storeFeatContact => 'الاتصال بالمحل أو مراسلته بواتساب مباشرة';

  @override
  String get mapZoomHint => 'كبّر الخريطة بإصبعين لترى أسماء كل الولايات.';

  @override
  String get homeSetLocationTitle => 'أين مزرعتك؟';

  @override
  String get homeSetLocationBody =>
      'اختر ولايتك ليقترح التطبيق ما يناسب الزراعة الآن في منطقتك ومواعيده.';

  @override
  String get homePickWilayat => 'اختر ولايتك';

  @override
  String get homeOrMap => 'أو حدّد الموقع بدقة على الخريطة';

  @override
  String homeFarmIn(String place) {
    return 'مزرعتك في $place';
  }

  @override
  String get homeChange => 'تغيير';

  @override
  String get wilayatSearch => 'ابحث عن ولاية';

  @override
  String homePlantNow(String month) {
    return 'يناسب الزراعة في $month في منطقتك';
  }

  @override
  String get homePlantNowNote =>
      'حسب حرارة منطقتك فقط؛ افحص التربة والماء قبل الزراعة.';

  @override
  String get homePlantNone =>
      'لا محاصيل موثّقة تناسب حرارة منطقتك للزراعة في هذا الشهر.';

  @override
  String get homeTasks => 'القادم في مزرعتك';

  @override
  String get homeAllCrops => 'كل المحاصيل';

  @override
  String cropMonthsTitle(String place) {
    return 'أفضل أشهر الزراعة في $place';
  }

  @override
  String get cropMonthsNoLocation =>
      'حدّد موقع مزرعتك لترى أفضل أشهر زراعة هذا المحصول في منطقتك.';

  @override
  String cropMonthsBest(String months) {
    return 'أفضل بدء للزراعة: $months';
  }

  @override
  String get cropMonthsNone =>
      'حرارة منطقتك لا تناسب هذا المحصول في أي شهر حسب النموذج.';

  @override
  String get mapSetFarm => 'اجعل هذا موقع مزرعتي';

  @override
  String get mapFarmSaved => 'حُفظ موقع مزرعتك';

  @override
  String get dururLabel => 'الدرّ الآن';

  @override
  String dururNext(String name, String date) {
    return 'التالي: $name يبدأ $date';
  }

  @override
  String get dururBatinah => 'حسبة مسقط والباطنة';

  @override
  String get dururInterior => 'حسبة الداخلية والظاهرة';

  @override
  String get dururOutside =>
      'الكتاب يوثّق حسبتي مسقط والباطنة، والداخلية والظاهرة (ومعها الرستاق والعوابي ونخل ووادي المعاول). مزرعتك خارجهما، فاختر الأقرب لمنطقتك.';

  @override
  String get dururSource =>
      'المصدر: المويتي (2012)، «الحساب المأثور في مواسم الدرور»، هيئة الوثائق والمحفوظات الوطنية.';

  @override
  String get map2d => 'خريطة';

  @override
  String get map3d => 'مجسّم ثلاثي الأبعاد';

  @override
  String get map3dHint => 'اسحب لتدوير المجسّم';

  @override
  String get map3dReset => 'إعادة الزاوية';

  @override
  String get photoCredits => 'مصادر الصور';

  @override
  String photoCreditLine(String author, String license) {
    return 'تصوير $author — رخصة $license — ويكيميديا كومنز';
  }

  @override
  String get lifeCycleTitle => 'دورة حياة المحصول';

  @override
  String get stageSeedling => 'الإنبات والشتلة';

  @override
  String get stageYoungPlant => 'الغرسة الصغيرة';

  @override
  String get stageVegetative => 'النمو الخضري';

  @override
  String get stageFlowering => 'الإزهار والعقد';

  @override
  String get stageHarvest => 'النضج والحصاد';

  @override
  String get stageInitialText =>
      'من الزراعة حتى يغطي النبات نحو 10% من سطح الأرض. الجذور قصيرة ومعظم الماء يتبخر من سطح التربة، فالري خفيف ومتقارب.';

  @override
  String get stageDevelopmentText =>
      'من 10% تغطية حتى يغطي النبات الأرض تغطية كاملة، وغالباً مع بدء الإزهار. يزداد استهلاك الماء بسرعة كلما اتسعت الأوراق.';

  @override
  String get stageMidText =>
      'من التغطية الكاملة حتى بداية النضج، وفيها الإزهار وعقد الثمار. هي أعلى مراحل الموسم استهلاكاً للماء وأطولها في كثير من المحاصيل.';

  @override
  String get stageLateText =>
      'من بداية النضج حتى الحصاد أو جفاف النبات. يقل استهلاك الماء، ويختلف مقدار الري في هذه المرحلة من محصول لآخر.';

  @override
  String lifeCycleTotal(int days) {
    return 'الدورة كاملة نحو $days يوماً من الزراعة إلى الحصاد';
  }

  @override
  String lifeCyclePlantedAgo(int days) {
    return 'زرعته في مزرعتك منذ $days يوماً';
  }

  @override
  String get lifeCycleNow => 'الآن';

  @override
  String lifeCycleDays(int from, int to) {
    return 'اليوم $from – $to';
  }

  @override
  String get lifeCycleSource =>
      'مدة المراحل ومعناها: الفاو، النشرة 56 (Allen وآخرون، 1998)، الفصل 6. الصور: ويكيميديا كومنز.';

  @override
  String get photoMain => 'الصورة الرئيسية';

  @override
  String get tabDiagnose => 'شخّص';

  @override
  String get tabAdvisor => 'المرشد';

  @override
  String get diagnoseTitle => 'شخّص';

  @override
  String get diagnoseSubtitle => 'صوّر النبات واعرف ما به وكيف تعالجه';

  @override
  String get diagnoseComingTitle => 'تشخيص الآفات والأمراض بالصورة';

  @override
  String get diagnosePoint1 =>
      'تصوّر النبات من زاويتين أو ثلاث، فيقترح التطبيق التشخيص الأرجح مع نسبة الثقة.';

  @override
  String get diagnosePoint2 =>
      'جدول علاجي بالترتيب: إجراءات فورية، ثم زراعية، ثم حيوية، ثم مبيد مسجل في عُمان.';

  @override
  String get diagnosePoint3 =>
      'إذا كانت الثقة أقل من 70% أو الآفة حجرية، يُحوَّل التشخيص إلى مهندس زراعي.';

  @override
  String get advisorTitle => 'المرشد';

  @override
  String get advisorSubtitle => 'اسأل عن مزرعتك واطلب مهندساً';

  @override
  String get advisorComingTitle => 'المرشد الزراعي والاستشارات';

  @override
  String get advisorPoint1 =>
      'مرشد ذكي يعرف مزرعتك ويجيب بالعربية من مصادر معتمدة يذكرها.';

  @override
  String get advisorPoint2 => 'محادثة مع مهندس زراعي، وطلب زيارة ميدانية.';

  @override
  String get advisorPoint3 =>
      'تحاليل التربة والمياه والأوراق وتفسيرها، والمكتبة الزراعية.';

  @override
  String comingInPhase(int phase) {
    return 'قريباً · المرحلة $phase';
  }

  @override
  String get homeShortcutMap => 'خريطة الملاءمة';

  @override
  String get homeShortcutCalendar => 'التقويم والدرور';

  @override
  String get designTitle => 'نظام التصميم';

  @override
  String get designSubtitle =>
      'كل عناصر الواجهة في صفحة واحدة للمراجعة: الألوان والخطوط والأزرار والبطاقات، نهاراً وليلاً.';

  @override
  String get designEntry => 'نظام التصميم (للمراجعة)';

  @override
  String get designDay => 'نهاري';

  @override
  String get designNight => 'ليلي';

  @override
  String get designColors => 'الألوان';

  @override
  String get designType => 'الخطوط';

  @override
  String get designButtons => 'الأزرار';

  @override
  String get designControls => 'أدوات الاختيار';

  @override
  String get designInputs => 'حقول الإدخال';

  @override
  String get designCards => 'البطاقات';

  @override
  String designContrast(String ratio) {
    return 'التباين $ratio:1 على الخلفية';
  }

  @override
  String get colorPalm => 'أخضر النخيل';

  @override
  String get colorPalmRole => 'اللون الرئيسي: الأزرار والعناوين المهمة';

  @override
  String get colorSand => 'بيج رملي';

  @override
  String get colorSandRole => 'خلفية الصفحات';

  @override
  String get colorFalaj => 'تركواز الأفلاج';

  @override
  String get colorFalajRole => 'كل ما يخص الري: نصوص وروابط';

  @override
  String get colorFalajGraphic => 'تركواز الأفلاج الفاتح';

  @override
  String get colorFalajGraphicRole => 'للأيقونات والرسوم البيانية فقط، لا للنص';

  @override
  String get colorRed => 'أحمر هادئ';

  @override
  String get colorRedRole => 'التحذيرات والأخطاء';

  @override
  String get colorSarooj => 'لون الصاروج';

  @override
  String get colorSaroojRole => 'الحرارة والتنبيهات الموسمية';

  @override
  String get colorInk => 'لون النص';

  @override
  String get colorInkRole => 'النص الأساسي';

  @override
  String get colorMuted => 'النص الثانوي';

  @override
  String get colorMutedRole => 'المصادر والتواريخ والملاحظات';

  @override
  String get designSampleScreenTitle => 'مزرعتي';

  @override
  String get designSampleSection => 'مهام اليوم';

  @override
  String get designSampleCardTitle => 'ري النخيل';

  @override
  String get designSampleBody =>
      'مثال توضيحي: شغّل التنقيط 45 دقيقة صباحاً، ثم أعد الري بعد يومين.';

  @override
  String get designSampleButton => 'تم الري';

  @override
  String get designSampleSecondary => 'المصدر: الفاو، النشرة 56 · تقديري';

  @override
  String get designDoneWatering => 'تم الري';

  @override
  String get designSecondaryAction => 'صوّر النبات';

  @override
  String get designHowCalculated => 'كيف حُسبت؟';

  @override
  String get designCancel => 'إلغاء';

  @override
  String get designDisabled => 'غير متاح';

  @override
  String get designSaved => 'تم الحفظ';

  @override
  String get designChipVegetables => 'خضروات';

  @override
  String get designChipFruit => 'فواكه';

  @override
  String get designChipForage => 'أعلاف';

  @override
  String get designDrip => 'تنقيط';

  @override
  String get designFlood => 'غمر';

  @override
  String get designQuietHours => 'أوقات الهدوء للإشعارات';

  @override
  String get designDontKnow => 'لا أعرف';

  @override
  String get designAreaLabel => 'مساحة القطعة (م²)';

  @override
  String get designAreaHint => 'مثال: 2500';

  @override
  String get designAreaError => 'أدخل رقماً أكبر من صفر';

  @override
  String get designWaterTitle => 'ري اليوم';

  @override
  String get designWaterBody => 'مثال توضيحي لبطاقة الري.';

  @override
  String get designWarnTitle => 'تحذير من الأرصاد';

  @override
  String get designWarnBody => 'مثال توضيحي: رياح نشطة غداً، أجّل الرش.';

  @override
  String get designHeatTitle => 'موجة حر';

  @override
  String get designHeatBody =>
      'مثال توضيحي: ارتفاع الحرارة يزيد حاجة النبات للماء.';

  @override
  String get accountTitle => 'حسابي';

  @override
  String get accountEntry => 'حسابي';

  @override
  String get accountEntrySignedOut =>
      'غير مسجّل: بياناتك محفوظة على هذا الجهاز';

  @override
  String accountEntrySignedIn(String email) {
    return 'مسجّل باسم $email';
  }

  @override
  String get accountOffline =>
      'الحساب يحتاج اتصالاً بخادم التطبيق، وهو غير مفعّل في هذه النسخة. كل ما تدخله محفوظ على جهازك ويعمل دون إنترنت.';

  @override
  String get accountSignedInAs => 'أنت مسجّل الدخول بالبريد';

  @override
  String get accountWhatIsSaved =>
      'عند إضافة مزرعتك تُحفظ في حسابك، فتجدها على أي جهاز تسجّل منه. لا يرى أحد غيرك بيانات مزرعتك.';

  @override
  String get accountWhy =>
      'سجّل الدخول لتحفظ مزرعتك وجداولها في حسابك. التطبيق يعمل أيضاً دون حساب، وتبقى بياناتك على هذا الجهاز.';

  @override
  String get accountCreate => 'حساب جديد';

  @override
  String get accountPhoneLater =>
      'الدخول برقم الهاتف العُماني ورمز التحقق سيُضاف لاحقاً.';

  @override
  String get authWrongCredentials => 'البريد أو كلمة المرور غير صحيحة.';

  @override
  String get authEmailTaken => 'هذا البريد مسجّل من قبل. اختر «تسجيل الدخول».';

  @override
  String authWeakPassword(int min) {
    return 'كلمة المرور يجب أن تكون $min أحرف على الأقل.';
  }

  @override
  String get authInvalidEmail =>
      'اكتب بريداً إلكترونياً صحيحاً، مثل name@example.com';

  @override
  String get authNotConfirmed =>
      'أكّد بريدك أولاً من الرسالة التي أرسلناها لك.';

  @override
  String get authNetwork => 'تعذّر الاتصال. تأكد من الإنترنت وحاول مرة أخرى.';

  @override
  String get authOther => 'حدث خطأ غير متوقع. حاول مرة أخرى.';

  @override
  String authCheckEmail(String email) {
    return 'أرسلنا رسالة تأكيد إلى $email. افتحها ثم سجّل الدخول.';
  }

  @override
  String authResetSent(String email) {
    return 'أرسلنا رابط تغيير كلمة المرور إلى $email.';
  }

  @override
  String get authForgotPassword => 'نسيت كلمة المرور؟';

  @override
  String authPasswordHelp(int min) {
    return '$min أحرف على الأقل';
  }

  @override
  String get landS1Label => 'ملائم جداً';

  @override
  String get landS2Label => 'ملائم';

  @override
  String get landS3Label => 'ملائم بشروط';

  @override
  String get landNLabel => 'غير ملائم';

  @override
  String get suitYearTitle => 'الملاءمة على مدار السنة';

  @override
  String suitPeriodRange(String from, String to) {
    return 'من $from إلى $to';
  }

  @override
  String suitPeriodSingle(String month) {
    return 'في $month';
  }

  @override
  String get suitPeriodJoin => ' و';

  @override
  String suitWhyAllYear(String crop) {
    return 'زراعة $crop ملائمة هنا طوال السنة.';
  }

  @override
  String suitWhyAllYearBut(String crop, String reason) {
    return 'زراعة $crop ممكنة هنا طوال السنة، لكن $reason.';
  }

  @override
  String suitWhyMonths(String crop, String period, String reason) {
    return 'زراعة $crop ملائمة $period فقط، لأن $reason.';
  }

  @override
  String suitWhyConditional(String crop, String period, String reason) {
    return 'زراعة $crop ملائمة بشروط $period، لأن $reason.';
  }

  @override
  String suitWhyNever(String crop, String reason) {
    return 'زراعة $crop غير ملائمة هنا في أي موعد، لأن $reason.';
  }

  @override
  String reasonHeat(String month, String value, String limit) {
    return 'حرارة $month هنا ($value°) تتجاوز حد المحصول ($limit°)';
  }

  @override
  String reasonCold(String month, String value, String limit) {
    return 'برد $month هنا ($value°) أقل مما يتحمله المحصول ($limit°)';
  }

  @override
  String reasonAltitude(String value, String limit) {
    return 'الارتفاع هنا ($value م) أعلى من حد المحصول ($limit م)';
  }

  @override
  String reasonSalinity(String value, String limit) {
    return 'ملوحة التربة أو الماء ($value) تتجاوز ما يتحمله المحصول ($limit) فينقص الإنتاج';
  }

  @override
  String reasonPhHigh(String value, String limit) {
    return 'قلوية التربة (pH $value) أعلى من حد المحصول ($limit)';
  }

  @override
  String reasonPhLow(String value, String limit) {
    return 'حموضة التربة (pH $value) أقل من حد المحصول ($limit)';
  }

  @override
  String get reasonTexture => 'قوام التربة هنا ليس من القوام المناسب للمحصول';

  @override
  String reasonChill(String value, String limit) {
    return 'ساعات البرودة في الشتاء هنا ($value) أقل من حاجة المحصول ($limit)';
  }

  @override
  String get fieldTrialBadge => 'يحتاج تجربة ميدانية';

  @override
  String get fieldTrialNote =>
      'لم تُنشر بعد تجارب عُمانية تثبت نجاح هذا المحصول؛ ابدأ بمساحة صغيرة واستشر مهندس الإرشاد.';

  @override
  String suitUnknownFactors(String factors) {
    return 'لم يدخل في الحكم لعدم توفر بياناته: $factors';
  }

  @override
  String get factorChill => 'ساعات البرودة';

  @override
  String get factorSalinity => 'الملوحة';

  @override
  String get factorPh => 'حموضة التربة';

  @override
  String get factorTexture => 'قوام التربة';

  @override
  String get factorAltitude => 'الارتفاع';

  @override
  String get factorTemperature => 'الحرارة';

  @override
  String get suitPeriodAllYear => 'طوال السنة';

  @override
  String suitPlantingIn(String month) {
    return 'الزراعة في $month';
  }

  @override
  String get suitMonthNoLimit => 'لا يوجد عامل يحدّ من الزراعة في هذا الشهر';

  @override
  String get jTitle => 'إضافة مزرعة';

  @override
  String jStep(String n, String total) {
    return 'الخطوة $n من $total';
  }

  @override
  String get jNext => 'التالي';

  @override
  String get jBack => 'السابق';

  @override
  String get jSave => 'احفظ المزرعة';

  @override
  String get jLocTitle => 'أين مزرعتك؟';

  @override
  String get jLocHint =>
      'اضغط على مكان المزرعة في الخريطة، أو استخدم موقعك الحالي.';

  @override
  String get jMyLocation => 'موقعي الحالي';

  @override
  String get jLocFailed => 'تعذّر تحديد موقعك. اضغط على الخريطة بدلاً من ذلك.';

  @override
  String get jOutsideOman =>
      'هذه النقطة خارج عُمان. التطبيق مخصص لمزارع عُمان.';

  @override
  String jPlaceNear(String place) {
    return 'قرب $place';
  }

  @override
  String get jAreaTitle => 'ما مساحة القطعة؟';

  @override
  String get jDraw => 'ارسم الحدود';

  @override
  String get jType => 'اكتب المساحة';

  @override
  String get jDrawHint => 'اضغط على أركان القطعة واحداً بعد الآخر حولها.';

  @override
  String get jUndo => 'تراجع';

  @override
  String get jClear => 'امسح';

  @override
  String get jAreaM2 => 'المساحة بالمتر المربع';

  @override
  String jAreaIs(String area) {
    return 'المساحة: $area';
  }

  @override
  String get jCornersNeeded => 'أضف ثلاثة أركان على الأقل.';

  @override
  String get jBoundaryCrosses =>
      'الحدود تتقاطع؛ اضغط الأركان بالترتيب حول القطعة.';

  @override
  String get jBoundaryTooBig => 'القطعة كبيرة جداً؛ ارسم قطعة واحدة في كل مرة.';

  @override
  String get jAreaInvalid => 'اكتب مساحة أكبر من صفر.';

  @override
  String get jCropTitle => 'ماذا تزرع؟';

  @override
  String get jSuggest => 'اقترح لي';

  @override
  String get jSuggestNote =>
      'مرتبة حسب ملاءمتها للزراعة في موقع مزرعتك هذا الشهر.';

  @override
  String get jNoSuggest =>
      'لا توجد محاصيل ملائمة للزراعة هذا الشهر في هذا الموقع.';

  @override
  String get jAllCrops => 'كل المحاصيل';

  @override
  String get jSearchCrop => 'ابحث عن محصول';

  @override
  String jPlantedOn(String date) {
    return 'تاريخ الزراعة: $date';
  }

  @override
  String get jChangeDate => 'غيّر التاريخ';

  @override
  String get jIrrTitle => 'كيف تسقي؟';

  @override
  String get irrDrip => 'تنقيط';

  @override
  String get irrBubbler => 'نافورات (ببلر)';

  @override
  String get irrSprinkler => 'رشاشات';

  @override
  String get irrFlood => 'غمر أو أحواض';

  @override
  String get irrFalaj => 'فلج';

  @override
  String get jSoilTitle => 'التربة والماء';

  @override
  String get jSoilOptional => 'اختياري: كل معلومة تزيد دقة الجداول.';

  @override
  String get jSoilDontKnow => 'لا أعرف';

  @override
  String get jSoilDontKnowNote =>
      'سنقرأ تربة موقعك من الخريطة، والنتائج تقديرية.';

  @override
  String get jSoilSimple => 'وصف بسيط';

  @override
  String get jSoilLab => 'تحليل مختبر';

  @override
  String get jHandTitle => 'خذ قبضة من التربة المبللة وافركها بين أصابعك:';

  @override
  String get jHandSandy => 'خشنة ولا تتماسك (رملية)';

  @override
  String get jHandLoamy => 'ناعمة وتتماسك قليلاً (طميية)';

  @override
  String get jHandClayey => 'لزجة وتتشكل كالعجين (طينية)';

  @override
  String get jGravel => 'فيها حصى';

  @override
  String get jSaltCrust => 'قشرة ملح بيضاء على السطح';

  @override
  String get jInfilTitle => 'صبّ دلو ماء: كم يحتاج ليتشرّب؟';

  @override
  String get jInfilFast => 'دقيقة أو أقل';

  @override
  String get jInfilMedium => 'بضع دقائق';

  @override
  String get jInfilSlow => 'يبقى طويلاً';

  @override
  String get jLabSand => 'الرمل %';

  @override
  String get jLabSilt => 'السلت %';

  @override
  String get jLabClay => 'الطين %';

  @override
  String get jLabEc => 'ملوحة التربة EC (dS/m)';

  @override
  String get jLabPh => 'حموضة التربة pH';

  @override
  String get jLabOm => 'المادة العضوية %';

  @override
  String get jLabSum => 'مجموع الرمل والسلت والطين يجب أن يقارب 100.';

  @override
  String get jLabRange => 'قيمة غير معقولة؛ راجعها من التقرير.';

  @override
  String get jWaterTitle => 'مصدر ماء الري';

  @override
  String get srcWell => 'بئر';

  @override
  String get srcFalaj => 'فلج';

  @override
  String get srcMunicipal => 'بلدية';

  @override
  String get srcDesalinated => 'محلاة';

  @override
  String get srcOther => 'أخرى';

  @override
  String get jWaterEc => 'ملوحة الماء EC (dS/m) من جهاز القياس';

  @override
  String get jWaterEcNote =>
      'إن لم تعرفها اتركها فارغة، لكن قياسها مهم خاصة في الباطنة.';

  @override
  String get jDoneTitle => 'مزرعتك جاهزة';

  @override
  String get jName => 'اسم المزرعة';

  @override
  String get jDefaultName => 'مزرعتي';

  @override
  String get jTodayWater => 'ماء اليوم لكامل القطعة';

  @override
  String jLitres(String n) {
    return '$n لتر';
  }

  @override
  String jEveryDays(String n, String litres) {
    return 'رية كل $n أيام، $litres لتر في كل رية';
  }

  @override
  String get jEveryDay => 'رية كل يوم';

  @override
  String get jSplit => 'التربة رملية: قسّم الرية إلى نصفين، صباحاً ومساءً.';

  @override
  String get jNoKc =>
      'لا توجد بعد بيانات الاحتياج المائي لهذا المحصول، فلن نخمّن رقماً.';

  @override
  String get jHow => 'كيف حُسبت؟';

  @override
  String jConfidence(String level) {
    return 'درجة الثقة: $level';
  }

  @override
  String get confEstimate => 'تقديرية';

  @override
  String get confMedium => 'متوسطة';

  @override
  String get confPrecise => 'دقيقة';

  @override
  String get jEstimateNote =>
      'حُسب اليوم من متوسطات الحرارة الشهرية لموقعك، ويصبح أدق عند ربط الطقس اليومي.';

  @override
  String get jSavedLocal => 'حُفظت المزرعة في هاتفك.';

  @override
  String get jSavedSynced => 'حُفظت المزرعة في هاتفك وفي حسابك.';

  @override
  String get farmAddJourney => 'أضف مزرعتك';

  @override
  String get farmAddJourneyNote =>
      'أقل من دقيقتين: الموقع، المساحة، المحصول، الري.';

  @override
  String get farmMyFarms => 'مزارعي';

  @override
  String farmArea(String area, String feddan) {
    return '$area م² ($feddan فدان)';
  }

  @override
  String get wTitle => 'طقس مزرعتك اليوم';

  @override
  String wMaxMin(String max, String min) {
    return 'العظمى $max° · الصغرى $min°';
  }

  @override
  String wHumidity(String n) {
    return 'الرطوبة $n%';
  }

  @override
  String wWind(String n) {
    return 'الرياح $n كم/س';
  }

  @override
  String wRain(String n) {
    return 'مطر $n مم';
  }

  @override
  String get wNoRain => 'لا مطر';

  @override
  String get wSourceOpen => 'المصدر: Open-Meteo (مصدر احتياطي مفتوح)';

  @override
  String get wSourceOman => 'المصدر: الأرصاد العُمانية';

  @override
  String wStale(String when) {
    return 'دون إنترنت: آخر تحديث $when';
  }

  @override
  String get wOfficial => 'التنبيهات الرسمية من الأرصاد العُمانية فقط';

  @override
  String get wOfficialOpen => 'افتح تنبيهات الأرصاد العُمانية';

  @override
  String get wNoLocation => 'حدّد موقع مزرعتك لترى طقسها.';

  @override
  String get wUnavailable => 'تعذّر جلب الطقس الآن. سنحاول لاحقاً.';

  @override
  String get wRetry => 'أعد المحاولة';

  @override
  String get waterNeedPlain =>
      'يتغير احتياج المحصول للماء مع مراحل نموه. ترى كميات الري باللترات في جدول مزرعتك.';

  @override
  String get sTitle => 'جدول الري';

  @override
  String sTodayWater(String litres) {
    return 'اسقِ اليوم $litres لتر';
  }

  @override
  String sTodayMinutes(String minutes) {
    return 'شغّل المضخة $minutes دقيقة';
  }

  @override
  String get sNoFlow => 'أدخل تدفق نظام الري لمعرفة الدقائق';

  @override
  String sNoToday(String date, String litres) {
    return 'لا ري اليوم. الرية القادمة $date: $litres لتر';
  }

  @override
  String get sDone => 'تم الري';

  @override
  String get sDoneToday => 'سُجّل: تم الري اليوم';

  @override
  String get sUndo => 'تراجع';

  @override
  String sCovers(String n) {
    return 'تكفي $n أيام';
  }

  @override
  String get sEveryDay => 'يومياً';

  @override
  String get sNoPlan =>
      'لا يمكن حساب جدول لهذا المحصول بعد: بيانات احتياجه المائي غير متوفرة.';

  @override
  String get sNoCrop => 'أضف محصولاً لهذه المزرعة ليظهر جدول الري.';

  @override
  String get sFlow => 'تدفق نظام الري (لتر/ساعة)';

  @override
  String get sFlowHelp =>
      'مجموع تدفق كل النقاطات أو الرشاشات في القطعة. مثال: 500 نقاطة × 4 لتر/ساعة = 2000.';

  @override
  String get sSave => 'احفظ';

  @override
  String get sForecastNote =>
      'الأيام السبعة الأولى من توقعات الطقس، وما بعدها من متوسطات الموقع الشهرية.';

  @override
  String get sOpen => 'افتح جدول الري';

  @override
  String get sSplitShort => 'على دفعتين';

  @override
  String get rTitle => 'ري اليوم';

  @override
  String rLine(String farm, String litres) {
    return '$farm: $litres لتر';
  }

  @override
  String get rSection => 'تذكير الري';

  @override
  String get rEnabled => 'ذكّرني كل يوم فيه ري';

  @override
  String get rAt => 'وقت التذكير';

  @override
  String rQuiet(String from, String to) {
    return 'أوقات الهدوء: من $from إلى $to';
  }

  @override
  String get rQuietFrom => 'بداية الهدوء';

  @override
  String get rQuietTo => 'نهاية الهدوء';

  @override
  String rMoved(String time) {
    return 'الوقت داخل أوقات الهدوء؛ سيصل التذكير الساعة $time.';
  }

  @override
  String get rWebNote => 'التذكيرات تعمل في تطبيق الهاتف، لا في المتصفح.';

  @override
  String get rDenied => 'لم يُسمح بالإشعارات. فعّلها من إعدادات الهاتف.';

  @override
  String get unitM2 => 'م²';

  @override
  String get listSep => '، ';

  @override
  String get jForecastNote => 'حُسب من توقعات طقس اليوم لموقع مزرعتك.';

  @override
  String get jTexture => 'قوام التربة';

  @override
  String get jTextureFromLab => 'محسوب من نسب الرمل والسلت والطين';

  @override
  String get jTextureHelp =>
      'اختره من تقرير المختبر، أو أدخل نسب الرمل والسلت والطين فيُحسب تلقائياً.';

  @override
  String get tex_sand => 'رملية';

  @override
  String get tex_loamySand => 'رملية طميية';

  @override
  String get tex_sandyLoam => 'طميية رملية';

  @override
  String get tex_loam => 'طميية';

  @override
  String get tex_siltLoam => 'طميية سلتية';

  @override
  String get tex_silt => 'سلتية';

  @override
  String get tex_sandyClayLoam => 'طميية طينية رملية';

  @override
  String get tex_clayLoam => 'طميية طينية';

  @override
  String get tex_siltyClayLoam => 'طميية طينية سلتية';

  @override
  String get tex_sandyClay => 'طينية رملية';

  @override
  String get tex_siltyClay => 'طينية سلتية';

  @override
  String get tex_clay => 'طينية';

  @override
  String get fTitle => 'جدول التسميد';

  @override
  String get fOpen => 'جدول التسميد';

  @override
  String get fMethodFertigation => 'التسميد مع ماء الري';

  @override
  String get fMethodBroadcast => 'نثر السماد على التربة';

  @override
  String get fYield => 'الإنتاج المتوقع (طن/هكتار)';

  @override
  String fYieldOman(String value) {
    return 'متوسط عُمان $value طن/هكتار (الكتاب الإحصائي). عدّله إن كان إنتاجك مختلفاً.';
  }

  @override
  String fYieldMine(String value) {
    return 'إنتاجك المتوقع: $value طن/هكتار';
  }

  @override
  String get fTrees => 'عدد الأشجار أو النخيل';

  @override
  String get fTreeAge => 'عمرها بالسنوات';

  @override
  String get fNoCrop => 'أضف محصولاً لهذه المزرعة ليظهر جدول التسميد.';

  @override
  String get fNoData =>
      'لا توجد بعد بيانات احتياج سماد لهذا المحصول من مصدر موثق، فلن نخمّن.';

  @override
  String get fNeedsYield => 'أدخل الإنتاج المتوقع لحساب الجدول.';

  @override
  String get fNeedsTrees => 'أدخل عدد الأشجار وعمرها لحساب الجدول.';

  @override
  String get fSoilTest => 'تحليل التربة والماء';

  @override
  String get fSoilNone =>
      'بدون تحليل: الكميات تقديرية. التحليل يقلل السماد غالباً.';

  @override
  String fSoilHas(String p, String k) {
    return 'الفوسفور $p · البوتاسيوم $k ملغم/كغم';
  }

  @override
  String get fSoilP => 'الفوسفور المتاح (أولسن) ملغم/كغم';

  @override
  String get fSoilK => 'البوتاسيوم المتبادل ملغم/كغم';

  @override
  String get fWaterNo3 => 'نيتروجين النترات في ماء الري ملغم/لتر';

  @override
  String get fEnterTests => 'أدخل التحاليل';

  @override
  String get fSeason => 'كميات الموسم كله';

  @override
  String fKg(String kg) {
    return '$kg كغم';
  }

  @override
  String fDose(String date) {
    return 'دفعة $date';
  }

  @override
  String get fDone => 'تم التسميد';

  @override
  String get fDoneRecorded => 'سُجّل: تم التسميد';

  @override
  String get fWarnCaP =>
      'لا تخلط نترات الكالسيوم مع الفوسفات في خزان واحد: يترسب ويسد النقاطات.';

  @override
  String get fWarnCaS => 'لا تخلط نترات الكالسيوم مع الكبريتات في خزان واحد.';

  @override
  String get fCalcareous =>
      'تربتك جيرية: استخدم الحديد والزنك بصيغة مخلبية أو رشاً على الأوراق.';

  @override
  String get fLeafTest =>
      'للنخيل والأشجار: يُنصح بتحليل أوراق سنوي لتصحيح الجدول.';

  @override
  String get fReview => 'بعض القيم ما زالت قيد مراجعة المهندس الزراعي.';

  @override
  String fNext(String date, String what) {
    return 'التسميد القادم $date: $what';
  }

  @override
  String get fPostponed => 'أُجّلت بسبب مطر متوقع';

  @override
  String get fPast => 'فات موعدها';

  @override
  String rFertBuy(String date, String what) {
    return 'اشترِ لدفعة $date: $what';
  }

  @override
  String rFertToday(String what) {
    return 'سمّد اليوم: $what';
  }

  @override
  String get rFertTitle => 'التسميد';

  @override
  String get productGeneric => 'نوع السماد';

  @override
  String get productGenericHelp => 'ليظهر منتجك للمزارعين في جداول التسميد.';

  @override
  String get productPackKg => 'وزن الكيس (كغم)';

  @override
  String get invalidPack => 'وزن غير صحيح';

  @override
  String get fBuyTitle => 'أين تشتري أسمدة الموسم';

  @override
  String get fBuyNone => 'لم يُضِف أي محل هذا السماد في المتجر بعد.';

  @override
  String get fBuyOffline => 'المتجر يحتاج اتصالاً بالإنترنت.';

  @override
  String fBuyLine(String shop, String packs, String pack, String cost) {
    return '$shop: $packs × كيس $pack كغم = $cost ر.ع';
  }

  @override
  String fSeasonCost(String cost) {
    return 'تكلفة الموسم في أرخص المحلات: $cost ر.ع';
  }

  @override
  String get fSeasonCostPartial => '(بعض الأسمدة بلا سعر في المتجر)';

  @override
  String fOrderWhatsApp(String shop) {
    return 'اطلب من $shop عبر واتساب';
  }

  @override
  String fOrderMessage(String items) {
    return 'السلام عليكم، أرغب في طلب أسمدة الموسم:\n$items\nمن تطبيق مزارع عُمان.';
  }

  @override
  String get pAi => 'المادة الفعالة (كما في الملصق)';

  @override
  String get pBanned =>
      'هذا المبيد محظور في عُمان (القرار الوزاري 160/2023) ولا يمكن عرضه.';

  @override
  String get pDose => 'الجرعة من الملصق';

  @override
  String get pPerLitre => 'لكل لتر ماء (مل أو غم)';

  @override
  String get pPerHa => 'لكل هكتار (مل أو غم)';

  @override
  String get pPhi => 'فترة الأمان قبل الحصاد (أيام)';

  @override
  String get pRei => 'منع دخول الحقل بعد الرش (ساعات)';

  @override
  String get pRainFree => 'ساعات بلا مطر بعد الرش';

  @override
  String get pMoa => 'مجموعة IRAC أو FRAC';

  @override
  String get pPackSize => 'حجم العبوة';

  @override
  String get pLabelNote => 'تُكتب كما في ملصق العبوة؛ التطبيق لا يغيّر الجرعة.';

  @override
  String get spTitle => 'الرش والوقاية';

  @override
  String get spOpen => 'الرش';

  @override
  String get spAdd => 'أضف رشة';

  @override
  String get spNone =>
      'لا رشات مسجلة. المكافحة المتكاملة: راقب الآفة أولاً، وارشّ فقط عند الحاجة.';

  @override
  String get spPest => 'الآفة أو المرض';

  @override
  String get spProduct => 'المبيد';

  @override
  String get spFromStore => 'من المتجر';

  @override
  String get spManual => 'أدخل الملصق يدوياً';

  @override
  String get spProductName => 'اسم المبيد التجاري';

  @override
  String get spTank => 'سعة خزان الرشاش (لتر)';

  @override
  String get spPerTree => 'لتر محلول لكل شجرة';

  @override
  String get spPerHa => 'لتر محلول لكل هكتار';

  @override
  String spDate(String date) {
    return 'موعد الرش: $date';
  }

  @override
  String get spHarvest => 'موعد الحصاد المخطط (اختياري)';

  @override
  String spResult(String litres, String tanks, String perTank, String unit) {
    return '$litres لتر محلول = $tanks خزان، $perTank $unit مبيد لكل خزان';
  }

  @override
  String spPacks(String n) {
    return 'العبوات اللازمة: $n';
  }

  @override
  String spFirstHarvest(String date) {
    return 'أول يوم يسمح فيه بالحصاد: $date';
  }

  @override
  String get spPhiConflict =>
      'تنبيه: موعد الحصاد المخطط داخل فترة الأمان. أجّل الحصاد أو اختر مبيداً بفترة أقصر.';

  @override
  String spRei(String date) {
    return 'لا يُدخل الحقل قبل $date';
  }

  @override
  String spRotation(String group) {
    return 'نفس مجموعة المبيد السابق ($group): بدّل المجموعة لتجنب المقاومة.';
  }

  @override
  String get spBees =>
      'المحصول قد يكون مزهراً: ارشّ في المساء أو الفجر لحماية النحل.';

  @override
  String spWindow(String from, String to, String wind, String temp) {
    return 'أفضل وقت: $from–$to (رياح $wind كم/س، $temp°، لا مطر)';
  }

  @override
  String get spNoWindow =>
      'لا توجد نافذة رش مناسبة في اليومين القادمين حسب التوقعات.';

  @override
  String get spDone => 'تم الرش';

  @override
  String spDoneAt(String date) {
    return 'رُشّ في $date';
  }

  @override
  String get spSave => 'احفظ';

  @override
  String get spBanned => 'هذا المبيد محظور في عُمان (القرار الوزاري 160/2023).';

  @override
  String spReminder(String farm, String product, String pest) {
    return 'رش اليوم في $farm: $product لـ $pest';
  }

  @override
  String get spReminderTitle => 'الرش';

  @override
  String get spHow => 'كيف حُسبت؟';

  @override
  String get catGreenhouse => 'البيوت المحمية والتظليل';

  @override
  String get catServices => 'الخدمات';

  @override
  String get shopCr => 'رقم السجل التجاري';

  @override
  String get shopLicense => 'ترخيص الوزارة لبيع الأسمدة أو المبيدات (إن وجد)';

  @override
  String get shopCrRequired => 'السجل التجاري مطلوب لاعتماد المحل.';

  @override
  String adminDocs(String cr, String lic) {
    return 'السجل: $cr · الترخيص: $lic';
  }

  @override
  String get seedVariety => 'الصنف';

  @override
  String get seedPropagation => 'نوع الإكثار';

  @override
  String get seedHealth => 'معها شهادة صحية';

  @override
  String get prop_offshoot => 'فسيلة';

  @override
  String get prop_tissue_culture => 'نسيجي';

  @override
  String get prop_seed => 'بذرة';

  @override
  String get prop_grafted => 'مطعّمة';

  @override
  String get prop_cutting => 'عُقلة';

  @override
  String get storeSearch => 'ابحث بالاسم أو المادة الفعالة';

  @override
  String get storeNoResults => 'لا نتائج.';

  @override
  String get needsTitle => 'احتياجاتي الآن';

  @override
  String get needsNone => 'لا تسميد ولا رش مخطط في الأسبوعين القادمين.';

  @override
  String needsFert(String farm, String date, String what) {
    return '$farm: دفعة $date — $what';
  }

  @override
  String needsSpray(String farm, String date, String product, String ai) {
    return '$farm: رش $date — $product ($ai)';
  }

  @override
  String get needsCompare => 'قارن الأسعار';

  @override
  String get plTitle => 'مكتبة الآفات والأمراض';

  @override
  String get plOpen => 'الآفات';

  @override
  String get plIntro =>
      'آفات وأمراض كل محصول من مصادر علمية مراجَعة، مع علاماتها وطرق الوقاية منها. الآفات النشطة هذا الشهر تظهر أولاً.';

  @override
  String get plEmpty => 'لا توجد آفات منشورة بعد. المكتبة قيد المراجعة.';

  @override
  String get plActiveOnly => 'النشطة هذا الشهر فقط';

  @override
  String get plNoneActive =>
      'لا توجد آفات مسجلة بأنها نشطة هذا الشهر لهذا المحصول.';

  @override
  String get plActiveNow => 'نشطة هذا الشهر';

  @override
  String get plReferMinistryShort => 'بلّغ الوزارة';

  @override
  String get plReferEngineerShort => 'يحتاج مهندساً';

  @override
  String get plReferMinistry =>
      'بلّغ وزارة الثروة الزراعية فوراً، ولا تعالج بمبيد قبل التأكيد';

  @override
  String get plReferEngineer =>
      'اعرضها على مهندس زراعي أو مختبر للتأكيد قبل أي مبيد';

  @override
  String get plSymptoms => 'العلامات';

  @override
  String get plPrevention => 'الوقاية (بدون مبيدات)';

  @override
  String plOnCrop(String crop) {
    return 'على $crop';
  }

  @override
  String plParts(String parts) {
    return 'الجزء المصاب: $parts';
  }

  @override
  String get plMonthsUnknown => 'أشهر النشاط في عُمان غير موثقة في المصدر بعد.';

  @override
  String get plNoPesticideNote =>
      'لا يذكر التطبيق مبيداً قبل تأكيد التشخيص. بعد التأكيد: استخدم مبيداً غير محظور في عُمان، والجرعة وفترة الأمان قبل الحصاد من الملصق فقط.';

  @override
  String get plLibraryCard => 'تصفّح آفات وأمراض محاصيلك وعلاماتها';

  @override
  String get pkInsect => 'حشرة';

  @override
  String get pkMite => 'حلم (أكاروس)';

  @override
  String get pkFungus => 'مرض فطري';

  @override
  String get pkOomycete => 'مرض فطري (أوميسيت)';

  @override
  String get pkBacterium => 'مرض بكتيري';

  @override
  String get pkPhytoplasma => 'فيتوبلازما';

  @override
  String get pkVirus => 'مرض فيروسي';

  @override
  String get pkNematode => 'نيماتودا';

  @override
  String get csTopicDiagnosis => 'مرض أو آفة';

  @override
  String get csTopicIrrigation => 'الري';

  @override
  String get csTopicFertilizer => 'التسميد';

  @override
  String get csTopicSpray => 'الرش والوقاية';

  @override
  String get csTopicOther => 'سؤال آخر';

  @override
  String get csStatusOpen => 'بانتظار مهندس';

  @override
  String get csStatusClaimed => 'عند المهندس';

  @override
  String get csStatusAnswered => 'تم الرد';

  @override
  String get csStatusClosed => 'مغلقة';

  @override
  String get csOutcomeConfirmedPest => 'آفة أو مرض من المكتبة';

  @override
  String get csOutcomeUnlistedPest => 'آفة أو مرض ليس في المكتبة';

  @override
  String get csOutcomeNutrient => 'نقص أو زيادة عناصر غذائية';

  @override
  String get csOutcomeWater => 'عطش أو غرق أو ملوحة';

  @override
  String get csOutcomeOther => 'سبب آخر (حرارة، رياح، مبيد أعشاب...)';

  @override
  String get csOutcomeUnsure => 'غير متأكد: يحتاج زيارة';

  @override
  String get csNeedAccount =>
      'الاستشارة تحتاج حساباً حتى يعرف المهندس من يجيب. سجّل الدخول أو أنشئ حساباً.';

  @override
  String get csAskTitle => 'اسأل مهندساً';

  @override
  String get csAskIntro =>
      'يصل سؤالك وصورك وبيانات مزرعتك إلى مهندس زراعي معتمد، ويرد عليك هنا.';

  @override
  String get csTopic => 'موضوع السؤال';

  @override
  String csSuspected(String pest) {
    return 'تشتبه في: $pest';
  }

  @override
  String get csMinistryNote =>
      'هذه آفة يجب إبلاغ وزارة الثروة الزراعية عنها. لا تنقل أجزاء النبات المصاب ولا تعالجه بنفسك. سيتابع المهندس الحالة، ويمكنك أيضاً إبلاغ دائرة وقاية النبات في مديرية ولايتك مباشرة.';

  @override
  String get csMinistryEngineer =>
      'اشتباه بآفة حجرية: أكّد التشخيص وأبلغ الوزارة، ثم سجّل ذلك عند التأكيد.';

  @override
  String get csFarm => 'المزرعة';

  @override
  String get csFarmHelp =>
      'نرسل للمهندس بيانات المزرعة (المساحة، الري، التربة، ملوحة الماء) حتى لا يسألك عنها.';

  @override
  String get csNoFarm => 'بدون مزرعة';

  @override
  String get csQuestion => 'سؤالك';

  @override
  String get csQuestionHint =>
      'صف ما تراه: منذ متى؟ أي جزء من النبات؟ هل انتشر؟';

  @override
  String get csQuestionTooShort => 'اكتب سؤالك أولاً.';

  @override
  String get csPhotos => 'الصور (حتى 3)';

  @override
  String get csPhotosHint =>
      'صورة للنبات كاملاً، وصورة قريبة للجزء المصاب، وصورة لظهر الورقة، في ضوء النهار.';

  @override
  String get csCamera => 'صوّر';

  @override
  String get csGallery => 'من المعرض';

  @override
  String get csRemovePhoto => 'احذف الصورة';

  @override
  String get csConsent => 'أسمح باستخدام صوري لتحسين التشخيص';

  @override
  String get csConsentHelp =>
      'بعد أن يؤكد المهندس التشخيص، تُستخدم الصور دون اسمك لاختبار دقة التشخيص بالصور على آفات عُمان.';

  @override
  String get csSendFailed => 'لم يتم الإرسال. تحقق من الاتصال وحاول مرة أخرى.';

  @override
  String get csSubmit => 'أرسل للمهندس';

  @override
  String get csEmergency => 'في حالة تسمم بمبيد اتصل بالطوارئ فوراً: 9999.';

  @override
  String get csMineTitle => 'استشاراتي';

  @override
  String get csMineEmpty =>
      'لا توجد استشارات بعد. اسأل مهندساً عن أي مشكلة في مزرعتك.';

  @override
  String get csLoadFailed => 'تعذر التحميل. تحقق من الاتصال.';

  @override
  String get csCaseTitle => 'الاستشارة';

  @override
  String get csRateTitle => 'كيف كانت الإجابة؟';

  @override
  String get csRateSkip => 'إغلاق دون تقييم';

  @override
  String get csConfirmed => 'حُفظ التشخيص المؤكد.';

  @override
  String get csWaiting => 'سؤالك في قائمة المهندسين. ستصلك الإجابة هنا.';

  @override
  String get csNoMessages => 'لا توجد رسائل بعد.';

  @override
  String get csReplyHint => 'اكتب رسالة';

  @override
  String get csSend => 'أرسل';

  @override
  String get csClaim => 'استلم الحالة';

  @override
  String get csRelease => 'أعدها للقائمة';

  @override
  String get csConfirm => 'سجّل التشخيص المؤكد';

  @override
  String get csClose => 'أغلق الاستشارة';

  @override
  String get csFarmContext => 'بيانات المزرعة';

  @override
  String get csCtxArea => 'المساحة';

  @override
  String get csCtxPlanted => 'تاريخ الزراعة';

  @override
  String get csCtxIrrigation => 'طريقة الري';

  @override
  String get csCtxWater => 'الماء';

  @override
  String get csCtxSoil => 'التربة';

  @override
  String get csCtxTrees => 'عدد الأشجار';

  @override
  String get csCtxLocation => 'الموقع';

  @override
  String get csConfirmTitle => 'التشخيص المؤكد';

  @override
  String get csOutcome => 'النتيجة';

  @override
  String get csPest => 'الآفة أو المرض';

  @override
  String get csOtherName => 'الاسم أو الوصف';

  @override
  String get csMinistryReported => 'أُبلغت الوزارة';

  @override
  String get csNote => 'ملاحظة للفريق (لا تظهر للمزارع)';

  @override
  String get csSave => 'احفظ';

  @override
  String get csEngineerTitle => 'لوحة المهندس';

  @override
  String csQueue(int n) {
    return 'بانتظار مهندس ($n)';
  }

  @override
  String csAssigned(int n) {
    return 'حالاتي ($n)';
  }

  @override
  String get csQueueEmpty => 'لا توجد استشارات جديدة.';

  @override
  String get csAssignedEmpty => 'لم تستلم أي حالة بعد.';

  @override
  String csPending(String name) {
    return 'طلبك باسم $name قيد المراجعة. ستفتح لوحة المهندس بعد أن تعتمدك الإدارة.';
  }

  @override
  String get csApplyIntro =>
      'للمهندسين والمرشدين الزراعيين: سجّل بياناتك، وتراجعها الإدارة قبل أن تستقبل الاستشارات.';

  @override
  String get csFullName => 'الاسم الكامل';

  @override
  String get csBio => 'خبرتك وجهة عملك';

  @override
  String get csApply => 'أرسل الطلب';

  @override
  String get csSpecProtection => 'وقاية النبات';

  @override
  String get csSpecIrrigation => 'الري';

  @override
  String get csSpecSoil => 'التربة والتسميد';

  @override
  String get csSpecPalm => 'النخيل';

  @override
  String get csSpecVegetables => 'الخضروات';

  @override
  String get csSpecFruit => 'الأشجار المثمرة';

  @override
  String get csAdminEngineers => 'المهندسون';

  @override
  String get csAdminNone => 'لا توجد طلبات.';

  @override
  String get csEntryAsk => 'اسأل مهندساً';

  @override
  String get csEntryAskSub => 'أرسل سؤالك وصورك لمهندس زراعي معتمد.';

  @override
  String get csEntryMine => 'استشاراتي';

  @override
  String get csEntryEngineer => 'لوحة المهندس';

  @override
  String get csEntryEngineerSub => 'للمهندسين: استقبال الاستشارات والرد عليها.';

  @override
  String get csDiagnoseCard => 'صوّر النبات وأرسله لمهندس';

  @override
  String get csDiagnoseCardSub =>
      'التشخيص الآلي بالصور يعمل بعد أن تثبت دقته على صور عُمانية. حتى ذلك الحين يشخّص مهندس زراعي.';

  @override
  String get advChatTitle => 'المرشد الذكي';

  @override
  String get advChatEntrySub => 'اسأل عن مزرعتك: الري والتسميد والآفات';

  @override
  String get advChatDisclaimer =>
      'إجابات آلية من مكتبة التطبيق. الكميات من محرك الحسابات المختبَر، وتأكيد أي مرض يكون من مهندس.';

  @override
  String get advChatHint => 'اكتب سؤالك…';

  @override
  String get advChatSend => 'إرسال';

  @override
  String get advChatNew => 'محادثة جديدة';

  @override
  String get advChatThinking => 'المرشد يبحث في المكتبة…';

  @override
  String get advChatEx1 => 'كم ماء تحتاج مزرعتي هذا الأسبوع؟';

  @override
  String get advChatEx2 => 'أوراق الطماطم صفراء، ما الأسباب المحتملة؟';

  @override
  String get advChatEx3 => 'متى أضع السماد القادم؟';

  @override
  String get advChatReferTitle => 'يُنصح باستشارة مهندس زراعي';

  @override
  String get advChatReferButton => 'اكتب للمهندس';

  @override
  String get advNoticeRefused =>
      'لا يستطيع المرشد الإجابة عن هذا السؤال. جرّب صياغة أخرى أو اسأل مهندساً.';

  @override
  String get advNoticeUnfinished =>
      'لم يكمل المرشد الإجابة. أعد السؤال بصيغة أقصر.';

  @override
  String get advNoticeCutShort => 'توقفت الإجابة لطولها. اكتب «أكمل» لتكملتها.';

  @override
  String get advFailNotConfigured => 'المرشد الذكي غير مفعّل بعد.';

  @override
  String get advFailSignIn => 'سجّل الدخول لاستخدام المرشد.';

  @override
  String get advFailDailyLimit => 'وصلت إلى حد الأسئلة اليومي. حاول غداً.';

  @override
  String get advFailBusy => 'المرشد مشغول الآن. حاول بعد قليل.';

  @override
  String get advFailTooLong => 'المحادثة طويلة. ابدأ محادثة جديدة.';

  @override
  String get advFailNetwork =>
      'تعذّر الاتصال. تحقّق من الإنترنت وحاول مرة أخرى.';

  @override
  String get advChatFull => 'المحادثة طويلة. ابدأ محادثة جديدة لتسأل مجدداً.';

  @override
  String get advNeedAccount =>
      'المرشد الذكي يحتاج حساباً، فلكل حساب عدد محدود من الأسئلة يومياً. سجّل الدخول أو أنشئ حساباً.';

  @override
  String get csNew => 'جديد';

  @override
  String get labTitle => 'التحاليل';

  @override
  String get labEntrySub => 'تربة ومياه وأوراق: أدخل النتائج واعرف معناها';

  @override
  String get labOpen => 'التحاليل';

  @override
  String get labPickFarm => 'اختر المزرعة';

  @override
  String get labNoFarm => 'أضف مزرعتك أولاً لتربط التحاليل بها.';

  @override
  String get labSoil => 'تحليل التربة';

  @override
  String get labWater => 'تحليل المياه';

  @override
  String get labLeaf => 'تحليل الأوراق';

  @override
  String get labLeafBody =>
      'تفسير تحليل الأوراق يحتاج مديات كفاية خاصة بكل محصول لم نعتمدها بعد. أرسل التقرير لمهندس ليقرأه لك.';

  @override
  String get labLeafAsk => 'اسأل مهندساً عن تحليل الأوراق';

  @override
  String get labAddSoil => 'أضف نتيجة تحليل تربة';

  @override
  String get labNoSoil => 'لا يوجد تحليل تربة محفوظ لهذه المزرعة بعد.';

  @override
  String labLatest(String date) {
    return 'آخر تحليل: $date';
  }

  @override
  String get labHistory => 'التحاليل السابقة';

  @override
  String get labDelete => 'حذف هذا التحليل';

  @override
  String get labDate => 'تاريخ أخذ العينة';

  @override
  String get labName => 'اسم المختبر (اختياري)';

  @override
  String get labEc => 'ملوحة التربة EC (dS/m)';

  @override
  String get labEcBasis => 'طريقة قياس الملوحة كما في التقرير';

  @override
  String get labBasisPaste => 'عجينة مشبعة (ECe)';

  @override
  String get labBasis11 => 'مستخلص 1:1';

  @override
  String get labBasis15 => 'مستخلص 1:5';

  @override
  String get labBasisUnknown => 'غير مذكورة';

  @override
  String get labPh => 'حموضة التربة pH';

  @override
  String get labOm => 'المادة العضوية %';

  @override
  String get labLime => 'الجير (كربونات الكالسيوم) %';

  @override
  String get labP => 'الفوسفور المتاح (أولسن) mg/kg';

  @override
  String get labK => 'البوتاسيوم المتبادل mg/kg';

  @override
  String get labSand => 'الرمل %';

  @override
  String get labSilt => 'السلت %';

  @override
  String get labClay => 'الطين %';

  @override
  String get labSave => 'احفظ النتيجة';

  @override
  String get labEmpty => 'أدخل قيمة واحدة على الأقل من التقرير.';

  @override
  String get labBadValue => 'قيمة غير معقولة؛ راجعها من التقرير.';

  @override
  String get labSumBad => 'مجموع الرمل والسلت والطين يجب أن يقارب 100.';

  @override
  String get labSaved => 'حُفظ التحليل وحُدّثت بيانات تربة المزرعة.';

  @override
  String get labToneGood => 'مناسب';

  @override
  String get labToneWatch => 'انتبه';

  @override
  String get labToneProblem => 'مشكلة';

  @override
  String get labSalinity => 'الملوحة';

  @override
  String get labSalNeedsPaste =>
      'هذه القراءة ليست بطريقة العجينة المشبعة، فلا تُقارن بتحمّل المحصول. اطلب من المختبر قيمة ECe.';

  @override
  String get labSalClassVeryLow => 'منخفضة جداً: تناسب حتى النباتات الحساسة.';

  @override
  String get labSalClassLow => 'منخفضة: تناسب النباتات متوسطة الحساسية.';

  @override
  String get labSalClassModerate => 'متوسطة: تناسب النباتات متوسطة التحمّل.';

  @override
  String get labSalClassHigh => 'عالية: تناسب النباتات المتحمّلة فقط.';

  @override
  String get labSalClassVeryHigh =>
      'عالية جداً: تناسب النباتات شديدة التحمّل فقط.';

  @override
  String labSalYield(String crop, int pct) {
    return 'عند هذه الملوحة يُتوقع أن يعطي $crop نحو $pct% من إنتاجه الكامل.';
  }

  @override
  String labSalFull(String crop) {
    return 'أقل من حد تحمّل $crop: لا يُتوقع نقص في الإنتاج بسبب الملوحة.';
  }

  @override
  String get labSalAction =>
      'اغسل الأملاح بري إضافي بماء أقل ملوحة إذا كان صرف التربة جيداً، وأدخل تحليل مياه الري ليحسب جدول الري ماء الغسيل.';

  @override
  String get labPhLabel => 'الحموضة';

  @override
  String get labPhStronglyAcid => 'حامضية قوية';

  @override
  String get labPhModeratelyAcid => 'حامضية متوسطة';

  @override
  String get labPhSlightlyAcid => 'حامضية خفيفة';

  @override
  String get labPhNeutral => 'متعادلة';

  @override
  String get labPhSlightlyAlkaline => 'قلوية خفيفة';

  @override
  String get labPhModeratelyAlkaline => 'قلوية متوسطة';

  @override
  String get labPhStronglyAlkaline => 'قلوية قوية';

  @override
  String labPhAbove(String crop) {
    return 'أعلى من المدى المناسب لـ$crop.';
  }

  @override
  String labPhBelow(String crop) {
    return 'أقل من المدى المناسب لـ$crop.';
  }

  @override
  String labPhWithin(String crop) {
    return 'داخل المدى المناسب لـ$crop.';
  }

  @override
  String get labPhIronZinc =>
      'فوق 7.5 قد يظهر نقص الحديد والزنك (اصفرار بين عروق الأوراق الحديثة) في المحاصيل الحساسة.';

  @override
  String get labLimeLabel => 'الجير';

  @override
  String get labLimeLow => 'منخفض';

  @override
  String get labLimeMedium => 'متوسط';

  @override
  String get labLimeHigh =>
      'مرتفع: يصعب تغيير حموضة هذه التربة، وقد يسبب اصفرار الأوراق في النباتات الحساسة.';

  @override
  String get labOmLabel => 'المادة العضوية';

  @override
  String get labOmVeryLow => 'منخفضة جداً';

  @override
  String get labOmLow => 'منخفضة';

  @override
  String get labOmMedium => 'متوسطة';

  @override
  String get labOmHigh => 'مرتفعة';

  @override
  String get labOmVeryHigh => 'مرتفعة جداً';

  @override
  String get labOmNeedsTexture =>
      'نحتاج قوام التربة (الرمل والسلت والطين) لتقييمها.';

  @override
  String get labOmAction =>
      'السماد العضوي المتحلل وبقايا المحاصيل ترفعها وتحسّن حفظ الماء في التربة الرملية.';

  @override
  String get labPLabel => 'الفوسفور';

  @override
  String get labKLabel => 'البوتاسيوم';

  @override
  String get labClassVeryLow => 'منخفض جداً';

  @override
  String get labClassLow => 'منخفض';

  @override
  String get labClassMedium => 'متوسط';

  @override
  String get labClassHigh => 'مرتفع';

  @override
  String get labClassVeryHigh => 'مرتفع جداً';

  @override
  String get labNutrientEffect =>
      'جدول التسميد يأخذ هذه القيمة تلقائياً ويعدّل الكمية.';

  @override
  String get labOpenFert => 'افتح جدول التسميد';

  @override
  String get labSources =>
      'المصادر: جامعة ولاية نيومكسيكو، النشرة CR-676 (2015) للحموضة والجير والملوحة والمادة العضوية؛ FAO النشرة 16 الجدول 13 للفوسفور والبوتاسيوم؛ FAO 29 لتحمّل المحاصيل للملوحة. قيم أولية تنتظر مراجعة المهندس.';

  @override
  String get labCompare => 'مقارنة السنوات';

  @override
  String get labGuide => 'كيف تأخذ عينة التربة';

  @override
  String get labGuide1 =>
      'قسّم المزرعة إلى أجزاء متشابهة (نوع التربة، المحصول، الميل) وخذ عينة مركّبة من كل جزء: واحدة لكل نصف هكتار تقريباً، ولا تزيد عن واحدة لكل 4 هكتارات.';

  @override
  String get labGuide2 =>
      'امشِ في الجزء على شكل متعرّج وخذ 10 إلى 20 عينة صغيرة متساوية الحجم، بعد إزالة ما على السطح من بقايا.';

  @override
  String get labGuide3Field =>
      'العمق للخضار والمحاصيل الحقلية: من 0 إلى 15 سم.';

  @override
  String get labGuide3Tree =>
      'العمق للنخيل والأشجار: ثلاث عينات منفصلة من 0–30 و30–60 و60–90 سم.';

  @override
  String get labGuide4 =>
      'تجنب أطراف الحقل والممرات وأماكن السماد الحديث والمواضع الرطبة أو الحجرية.';

  @override
  String get labGuide5 =>
      'اخلط العينات الصغيرة في دلو بلاستيك نظيف، وجففها في الظل لا في الشمس، ثم ضعها في كيس بلاستيك مزدوج.';

  @override
  String get labGuide6 =>
      'اكتب على الكيس: اسم المزرعة والموقع، التاريخ، العمق، المحصول السابق والقادم، والأسمدة المضافة.';

  @override
  String get labGuide7 =>
      'اطلب من المختبر: الملوحة بطريقة العجينة المشبعة (ECe)، والحموضة، والجير، والمادة العضوية، والفوسفور (أولسن)، والبوتاسيوم، والقوام. واسأل المديرية الزراعية في ولايتك عن أقرب مختبر.';

  @override
  String get labGuideSource =>
      'المصدر: إرشادات أخذ عينات التربة، شبكة مختبرات تحليل التربة في المحيط الهادئ (CSIRO/ACIAR، 2021).';

  @override
  String get labUnitDsm => 'ديسيسيمنز/م';

  @override
  String get labUnitMgKg => 'ملغم/كغم';

  @override
  String get labFarmsHint =>
      'اختر المزرعة لترى نتائج تحاليلها أو تضيف نتيجة جديدة.';

  @override
  String get pmTitle => 'خريطة الإصابات';

  @override
  String get pmEntrySub =>
      'آفات أكدها مهندس في ولايات عُمان، وتنبيه إذا ظهرت في ولايتك';

  @override
  String get pmPeriod7 => 'أسبوع';

  @override
  String get pmPeriod30 => 'شهر';

  @override
  String get pmPeriod90 => '3 أشهر';

  @override
  String get pmMine => 'ولايتك';

  @override
  String get pmMineNone => 'لا إصابات مؤكدة في ولايتك خلال هذه الفترة.';

  @override
  String get pmMineNoFarm => 'أضف مزرعتك لنخبرك بالإصابات المؤكدة في ولايتك.';

  @override
  String pmCases(int n, String date) {
    return 'حالات مؤكدة: $n · آخرها $date';
  }

  @override
  String pmAlert(String pest) {
    return 'ظهور $pest في ولايتك هذا الأسبوع';
  }

  @override
  String get pmAlertMore => 'افحص مزرعتك، واسأل مهندساً إذا رأيت أعراضاً.';

  @override
  String get pmEmpty => 'لا إصابات مؤكدة في هذه الفترة.';

  @override
  String pmOffline(String date) {
    return 'دون إنترنت: آخر تحديث $date';
  }

  @override
  String get pmAbout =>
      'تظهر هنا فقط التشخيصات التي أكدها مهندس، مجمّعة حسب الولاية، دون اسم المزارع أو موقع مزرعته. الآفات الحجرية تعلن عنها الوزارة رسمياً ولا تظهر في هذه الخريطة.';

  @override
  String get pmApprox =>
      'تُحدَّد الولاية بأقرب مركز ولاية لموقع المزرعة، فقد تختلف قرب الحدود.';

  @override
  String get pmLegend => 'حجم الدائرة يزيد مع عدد الحالات المؤكدة';

  @override
  String get pmOpenPest => 'عن الآفة';

  @override
  String get pmAsk => 'اسأل مهندساً';

  @override
  String get pmAllWilayats => 'كل الولايات';

  @override
  String get authMethodEmail => 'البريد الإلكتروني';

  @override
  String get authMethodPhone => 'رقم الهاتف';

  @override
  String get authPhone => 'رقم الهاتف العُماني';

  @override
  String get authPhoneHint => 'مثل 9123 4567';

  @override
  String get authSendCode => 'أرسل رمز التحقق';

  @override
  String authCodeSent(String phone) {
    return 'أرسلنا رمزاً من 6 أرقام برسالة نصية إلى $phone.';
  }

  @override
  String get authCode => 'رمز التحقق';

  @override
  String get authVerify => 'تأكيد الدخول';

  @override
  String get authResend => 'أعد إرسال الرمز';

  @override
  String get authChangeNumber => 'غيّر الرقم';

  @override
  String get authInvalidPhone =>
      'اكتب رقم هاتف عُماني صحيحاً: 8 أرقام تبدأ بـ 9 أو 7.';

  @override
  String get authBadCode => 'الرمز 6 أرقام.';

  @override
  String get authWrongCode =>
      'الرمز غير صحيح أو انتهت صلاحيته. اطلب رمزاً جديداً.';

  @override
  String get authTooMany => 'طلبات كثيرة. انتظر دقيقة ثم حاول مرة أخرى.';

  @override
  String get authSmsUnavailable =>
      'إرسال الرسائل غير متاح الآن. استعمل البريد الإلكتروني.';

  @override
  String get authPhoneNote =>
      'رقمك يُستعمل للدخول فقط، ولا يظهر لأي مهندس أو محل.';

  @override
  String get accountDelete => 'حذف حسابي';

  @override
  String get accountDeleteTitle => 'حذف الحساب نهائياً؟';

  @override
  String get accountDeleteBody =>
      'سنحذف من الخادم حسابك ومزارعك المحفوظة واستشاراتك وصورها وتنبيهاتك. لا يمكن التراجع. التشخيصات التي أكدها مهندس تبقى في خريطة الإصابات دون اسمك. ما حُفظ على هذا الهاتف يبقى حتى تحذفه أو تحذف التطبيق.';

  @override
  String get accountDeleteCancel => 'تراجع';

  @override
  String get accountDeleteConfirm => 'احذف نهائياً';

  @override
  String get accountDeleted => 'حُذف حسابك وبياناتك من الخادم.';

  @override
  String get privacyTitle => 'الخصوصية وشروط الاستخدام';

  @override
  String get privacyEntry => 'الخصوصية وشروط الاستخدام';

  @override
  String get privacyUpdated => 'آخر تحديث: 16 ديسمبر 2026';

  @override
  String get privacyCollectH => 'ما نجمعه';

  @override
  String get privacyCollect =>
      '• دون حساب: لا يُرسل شيء عنك؛ مزارعك وجداولك محفوظة على هاتفك فقط.\n• مع حساب: بريدك أو رقم هاتفك، ومزارعك (الاسم والموقع والمحاصيل)، واستشاراتك وصورها، ونتائج تحاليلك إن حفظتها.\n• الموقع: يُستخدم فقط حين تحدد مزرعتك على الخريطة، ولا يُتتبَّع في الخلفية.\n• الإشعارات: رمز الجهاز لإرسال تذكيرات الري وردود المهندس.';

  @override
  String get privacyUseH => 'كيف نستخدمه';

  @override
  String get privacyUse =>
      '• لحساب جداول الري والتسميد لمزرعتك، ولعرض ملاءمة المحاصيل لموقعك.\n• لإيصال استشارتك وصورها إلى مهندس زراعي، وإرسال رده إليك.\n• خريطة الإصابات تعرض عدد الحالات المؤكدة لكل ولاية فقط، دون اسمك أو موقع مزرعتك.\n• لا نبيع بياناتك ولا نعرض إعلانات.';

  @override
  String get privacyShareH => 'مع من نشاركه';

  @override
  String get privacyShare =>
      '• المهندس الذي يتولى استشارتك يرى سؤالك وصورك ومحصولك وولايتك.\n• مزودو الخدمة الذين يشغّلون التطبيق: Supabase (قاعدة البيانات والتخزين)، وخدمات الإشعارات (Firebase وHuawei)، ومزود الرسائل النصية لرمز الدخول، وAnthropic لإجابات المرشد الذكي (تُرسل أسئلتك إليه دون اسمك).\n• الجهات الرسمية إذا طلبها القانون العُماني، أو للإبلاغ عن آفة حجرية بلا بياناتك الشخصية.';

  @override
  String get privacyKeepH => 'الحفظ والحذف';

  @override
  String get privacyKeep =>
      'تبقى بياناتك ما دام حسابك قائماً. تستطيع حذف حسابك وكل بياناتك من الخادم في أي وقت من «الحساب» ← «حذف حسابي».';

  @override
  String get privacyTermsH => 'شروط الاستخدام';

  @override
  String get privacyTerms =>
      '• التطبيق إرشادي؛ الأرقام تقديرات من مصادر علمية مذكورة، والقرار النهائي لك أو لمهندس يعاين مزرعتك.\n• المبيدات: اتبع ملصق العبوة وفترة الأمان قبل الحصاد، ولا تستخدم مبيداً محظوراً في عُمان.\n• لا تُرسل صوراً أو نصوصاً لا تخصك أو تسيء لغيرك.';

  @override
  String get privacyContactH => 'التواصل';

  @override
  String privacyContact(String email) {
    return 'للأسئلة عن خصوصيتك: $email';
  }

  @override
  String get plantingWindowTitle => 'مواعيد الزراعة في التجارب العُمانية';

  @override
  String get plantingWindowAllOman => 'كل عُمان';

  @override
  String plantingWindowRange(String start, String end) {
    return 'من $start إلى $end';
  }

  @override
  String growthDiagramSemantics(int days) {
    return 'مخطط مرسوم لنمو النبات من الزراعة إلى الحصاد خلال $days يوماً';
  }

  @override
  String get partRoot => 'الجذر';

  @override
  String get partStem => 'الساق';

  @override
  String get partLeaf => 'الورقة';

  @override
  String get partFlower => 'الزهرة';

  @override
  String get partFruit => 'الثمرة';

  @override
  String get partTrunk => 'الجذع';

  @override
  String get partCanopy => 'التاج';

  @override
  String growthDay(int day) {
    return 'يوم $day';
  }

  @override
  String growthYouAreHere(int day) {
    return 'مزرعتك: يوم $day';
  }

  @override
  String get statLitres => 'لتر';

  @override
  String get statWaterToday => 'ري اليوم';

  @override
  String get statToday => 'اليوم';

  @override
  String get statDays => 'يوم';

  @override
  String get statNextSpray => 'الرش القادم';

  @override
  String get storeSponsored => 'ممول';

  @override
  String get storeSponsoredNote =>
      '«ممول» يعني أن المحل دفع ليظهر أولاً في قائمة المحلات فقط. توصيات التطبيق (المنتج والجرعة وأرخص محل) لا تتأثر بالدفع.';

  @override
  String get spBuyTitle => 'أين تشتري هذا المبيد';

  @override
  String get spBuyNone =>
      'لا يبيع أي محل في المتجر منتجاً بهذه المادة الفعالة بعد.';

  @override
  String spBuyLine(
    String shop,
    String packs,
    String pack,
    String unit,
    String cost,
  ) {
    return '$shop: $packs × عبوة $pack $unit = $cost ر.ع';
  }

  @override
  String get spBuyNote =>
      'الكمية حُسبت من ملصق هذا المنتج نفسه؛ اقرأ الملصق قبل الرش.';

  @override
  String spOrderMessage(String items) {
    return 'السلام عليكم، أرغب في طلب:\n$items\nمن تطبيق مزارع عُمان.';
  }

  @override
  String get ipTitle => 'حلول مبتكرة';

  @override
  String get ipEntrySub =>
      'الزراعة البينية، الزراعة تحت النخيل، الدورة الزراعية، الزراعة بدون تربة';

  @override
  String get ipIntro =>
      'طرق زراعة تحسّن استعمال الأرض والماء وتقلل الآفات. لكل طريقة فوائدها وما يجب الانتباه له، ومصدرها العلمي.';

  @override
  String get ipEmpty =>
      'لا توجد حلول منشورة بعد. يراجعها المهندس الزراعي قبل نشرها.';

  @override
  String get ipBenefits => 'الفائدة';

  @override
  String get ipCautions => 'انتبه';
}
