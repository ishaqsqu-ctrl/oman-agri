// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Oman Farmer';

  @override
  String get tabHome => 'Home';

  @override
  String get tabMap => 'Map';

  @override
  String get tabCalendar => 'Calendar';

  @override
  String get tabFarm => 'My Farm';

  @override
  String get tabStore => 'Store';

  @override
  String get settings => 'Settings';

  @override
  String get language => 'Language';

  @override
  String get arabic => 'Arabic';

  @override
  String get english => 'English';

  @override
  String get comingSoon => 'Coming soon';

  @override
  String get draftBanner => 'Draft — under review';

  @override
  String get source => 'Source';

  @override
  String get emptyCrops => 'No published crops yet';

  @override
  String get searchCrops => 'Search crops';

  @override
  String get allCategories => 'All';

  @override
  String get categoryVegetable => 'Vegetables';

  @override
  String get categoryFruit => 'Fruits';

  @override
  String get categoryLegume => 'Legumes';

  @override
  String get categoryCereal => 'Cereals';

  @override
  String get categoryForage => 'Forage';

  @override
  String get categoryOrnamental => 'Ornamentals';

  @override
  String get categoryMedicinalAromatic => 'Medicinal & aromatic';

  @override
  String get categoryTree => 'Trees';

  @override
  String get loading => 'Loading…';

  @override
  String get loadError => 'Could not load data. Please try again.';

  @override
  String get noData => 'No data';

  @override
  String get noMatches => 'No matching crops';

  @override
  String get scientificName => 'Scientific name';

  @override
  String get categories => 'Categories';

  @override
  String get requirements => 'Crop requirements';

  @override
  String get tMin => 'Minimum temperature (°C)';

  @override
  String get tOptLow => 'Optimum temperature, low (°C)';

  @override
  String get tOptHigh => 'Optimum temperature, high (°C)';

  @override
  String get tMax => 'Maximum temperature (°C)';

  @override
  String get chillHours => 'Chill hours';

  @override
  String get eceThreshold => 'Salinity threshold (dS/m)';

  @override
  String get phRange => 'Soil pH';

  @override
  String get soilTexture => 'Soil texture';

  @override
  String get textureSand => 'Sandy';

  @override
  String get textureLoam => 'Loamy';

  @override
  String get textureClay => 'Clay';

  @override
  String get altitude => 'Altitude (m)';

  @override
  String get seasonLength => 'Season length (days)';

  @override
  String get growthStages => 'Growth stages';

  @override
  String get stageName => 'Stage';

  @override
  String get stageDays => 'Duration (days)';

  @override
  String get stageKc => 'Crop coefficient Kc';

  @override
  String get stageInitial => 'Initial';

  @override
  String get stageDevelopment => 'Development';

  @override
  String get stageMid => 'Mid-season';

  @override
  String get stageLate => 'Late season';

  @override
  String get sourcePublisher => 'Publisher';

  @override
  String get sourceYear => 'Year';

  @override
  String get sourcePage => 'Page';

  @override
  String get openLink => 'Open link';

  @override
  String get linkOpenFailed => 'Could not open the link';

  @override
  String get close => 'Close';

  @override
  String get admin => 'Admin';

  @override
  String get adminNeedsBackend =>
      'The admin panel requires a server connection';

  @override
  String get adminNotAuthorized =>
      'This account does not have admin permission';

  @override
  String get email => 'Email';

  @override
  String get password => 'Password';

  @override
  String get signIn => 'Sign in';

  @override
  String get signInFailed => 'Sign-in failed';

  @override
  String get signOut => 'Sign out';

  @override
  String get publishReviewed => 'Publish reviewed';

  @override
  String get publishConfirmTitle => 'Confirm publish';

  @override
  String publishConfirmBody(String table) {
    return 'All reviewed rows in \"$table\" will be published. Continue?';
  }

  @override
  String get cancel => 'Cancel';

  @override
  String get confirm => 'Confirm';

  @override
  String publishedRows(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Published $count rows',
      one: 'Published 1 row',
    );
    return '$_temp0';
  }

  @override
  String get operationFailed => 'Operation failed. Please try again.';

  @override
  String get statusDraft => 'Draft';

  @override
  String get statusReviewed => 'Reviewed';

  @override
  String get statusPublished => 'Published';

  @override
  String get tableGovernorates => 'Governorates';

  @override
  String get tableWilayats => 'Wilayats';

  @override
  String get tableCrops => 'Crops';

  @override
  String get tableCropRequirements => 'Crop requirements';

  @override
  String get tableCropStages => 'Growth stages';

  @override
  String get tableLabel => 'Table';

  @override
  String get monthlyKc => 'Monthly crop coefficient';

  @override
  String monthName(String month) {
    String _temp0 = intl.Intl.selectLogic(month, {
      'm1': 'January',
      'm2': 'February',
      'm3': 'March',
      'm4': 'April',
      'm5': 'May',
      'm6': 'June',
      'm7': 'July',
      'm8': 'August',
      'm9': 'September',
      'm10': 'October',
      'm11': 'November',
      'm12': 'December',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String get monthColumn => 'Month';

  @override
  String get kcMonthlyPartial => 'Values are available for some months only';

  @override
  String get tableCropKcMonthly => 'Monthly crop coefficient';

  @override
  String get homeTagline =>
      'A crop guide for Omani farmers, with a source for every fact';

  @override
  String get glanceOptTemp => 'Best temperature';

  @override
  String get glanceSeason => 'Season length';

  @override
  String get glanceSalinity => 'Soil salinity tolerance';

  @override
  String get unitDays => 'days';

  @override
  String get unitCelsius => '°C';

  @override
  String get unitSalinity => 'dS/m';

  @override
  String get waterNeedTitle => 'Water need through the season';

  @override
  String get waterNeedHelp =>
      'The crop coefficient Kc shows how much water the crop uses compared with a reference grass: 1 means the same, below 1 means less.';

  @override
  String seasonTotal(int days) {
    return 'Season of $days days';
  }

  @override
  String get groupTemperature => 'Temperature';

  @override
  String get groupSoil => 'Soil and water';

  @override
  String get groupPlace => 'Place and season';

  @override
  String get comingMap => 'Which crops suit your wilayat and your land.';

  @override
  String get comingCalendar =>
      'Planting and watering dates for each crop through the year.';

  @override
  String get comingFarm =>
      'Record your crops and get reminders when they need care.';

  @override
  String get comingStore => 'Seed, fertiliser and supply shops near you.';

  @override
  String get salinityShort => 'Salinity';

  @override
  String get greetingMorning => 'Good morning';

  @override
  String get greetingEvening => 'Good evening';

  @override
  String get homeHeadline => 'What will you grow today?';

  @override
  String get farmTitle => 'My farm';

  @override
  String get farmEmptyTitle => 'No crops yet';

  @override
  String get farmEmptyBody =>
      'Add what you planted and when, and the app tells you its stage, its water need and when to harvest.';

  @override
  String get farmAdd => 'Add a crop';

  @override
  String get farmPickCrop => 'What did you plant?';

  @override
  String get farmPickDate => 'When did you plant it?';

  @override
  String get farmSave => 'Add to my farm';

  @override
  String get farmRemove => 'Remove from my farm';

  @override
  String farmRemoveConfirm(String crop) {
    return 'Remove $crop from your farm?';
  }

  @override
  String farmRemoved(String crop) {
    return '$crop removed';
  }

  @override
  String farmPlantedOn(String date) {
    return 'Planted on $date';
  }

  @override
  String farmDayOf(int day, int total) {
    return 'Day $day of $total';
  }

  @override
  String farmNotStarted(String date) {
    return 'Season starts on $date';
  }

  @override
  String get farmFinished => 'Season over: time to harvest';

  @override
  String farmDaysToHarvest(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Harvest in $n days',
      one: 'Harvest in 1 day',
      zero: 'Harvest today',
    );
    return '$_temp0';
  }

  @override
  String get farmKcToday => 'Water need today';

  @override
  String get farmKcMonth => 'Water need this month';

  @override
  String farmDaysSince(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n days ago',
      one: '1 day ago',
      zero: 'Planted today',
    );
    return '$_temp0';
  }

  @override
  String get farmNoStageData => 'No growth-stage data for this crop yet';

  @override
  String get undo => 'Undo';

  @override
  String get calendarTitle => 'Calendar';

  @override
  String get calendarHijriNote =>
      'Umm al-Qura calendar; may differ by a day from moon sighting in Oman until the admin enters the officially announced month start.';

  @override
  String get calendarHijriSuffix => 'AH';

  @override
  String get calendarUpcoming => 'Coming up on my farm';

  @override
  String get calendarDayEvents => 'On this day';

  @override
  String get calendarNoEventsDay => 'Nothing on this day';

  @override
  String get calendarEmptyFarm =>
      'Add your crops in My farm to see their stage and harvest dates here.';

  @override
  String get calendarGoToFarm => 'Go to My farm';

  @override
  String get calendarPlantNowLater =>
      '\"What to plant this month in my area\" arrives once a documented source for planting dates by region is approved.';

  @override
  String eventPlanted(String crop) {
    return '$crop planted';
  }

  @override
  String eventStageStarts(String crop, String stage) {
    return '$crop: $stage begins';
  }

  @override
  String eventHarvest(String crop) {
    return '$crop: harvest';
  }

  @override
  String inDays(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'In $n days',
      one: 'Tomorrow',
      zero: 'Today',
    );
    return '$_temp0';
  }

  @override
  String get previousMonth => 'Previous month';

  @override
  String get nextMonth => 'Next month';

  @override
  String get calendarHijriOfficial =>
      'As officially announced in Oman for this month.';

  @override
  String get hijriAdminTitle => 'Hijri month start in Oman';

  @override
  String get hijriAdminHelp =>
      'Enter each month\'s start as officially announced in Oman, so the calendar shows the right Hijri date.';

  @override
  String get hijriAdminAdd => 'Enter a month start';

  @override
  String get hijriYear => 'Hijri year';

  @override
  String get hijriMonth => 'Hijri month';

  @override
  String get hijriStartsOn => 'First day (Gregorian)';

  @override
  String get hijriSource => 'Announcement source';

  @override
  String hijriSaved(String month, int year) {
    return 'Saved the start of $month $year';
  }

  @override
  String get save => 'Save';

  @override
  String get storeTitle => 'Store';

  @override
  String get storeNeedsInternet =>
      'The store needs an internet connection to show shops and prices.';

  @override
  String get storeEmpty => 'No approved shops yet';

  @override
  String get storeEmptyBody =>
      'Once shops register and the admin approves them, they appear here with their products and prices.';

  @override
  String get storeOwnerCta => 'Do you run a farm-supply shop?';

  @override
  String get storeRegisterButton => 'Register your shop';

  @override
  String get storeMyShopButton => 'My shop';

  @override
  String get shopCall => 'Call';

  @override
  String get shopWhatsapp => 'WhatsApp';

  @override
  String get shopNoProducts => 'This shop has not added products yet';

  @override
  String get productUnavailable => 'Not available now';

  @override
  String priceOmr(String price) {
    return 'OMR $price';
  }

  @override
  String get priceOnRequest => 'Price on request';

  @override
  String get catSeeds => 'Seeds';

  @override
  String get catSeedlings => 'Seedlings';

  @override
  String get catFertilizer => 'Fertiliser';

  @override
  String get catPesticide => 'Pesticides';

  @override
  String get catIrrigation => 'Irrigation';

  @override
  String get catTools => 'Tools';

  @override
  String get catOther => 'Other';

  @override
  String get myShopTitle => 'My shop';

  @override
  String get signInToRegister =>
      'Sign in or create an account to register your shop.';

  @override
  String get createAccount => 'Create account';

  @override
  String get haveAccount => 'I have an account';

  @override
  String get confirmEmailSent =>
      'We sent you an email. Open it to confirm your account, then sign in.';

  @override
  String get shopName => 'Shop name';

  @override
  String get shopWilayat => 'Wilayat';

  @override
  String get shopPhone => 'Phone number';

  @override
  String get shopWhatsappField => 'WhatsApp number (optional)';

  @override
  String get shopAddress => 'Address (optional)';

  @override
  String get registerShop => 'Send for approval';

  @override
  String get saveShop => 'Save changes';

  @override
  String get shopPendingNote =>
      'Your shop is waiting for the admin\'s approval. Add your products now; farmers see them once approved.';

  @override
  String get shopApprovedNote =>
      'Your shop is approved and visible to farmers.';

  @override
  String get shopSuspendedNote =>
      'The admin has hidden your shop. Contact them to find out why.';

  @override
  String get productsTitle => 'Products';

  @override
  String get addProduct => 'Add a product';

  @override
  String get productName => 'Product name';

  @override
  String get productCategory => 'Type';

  @override
  String get productPrice => 'Price (OMR)';

  @override
  String get productUnit => 'Unit, e.g. 50 kg bag';

  @override
  String get productAvailable => 'Available';

  @override
  String get delete => 'Delete';

  @override
  String get fieldRequired => 'This field is required';

  @override
  String get invalidPhone => 'Enter a valid number, e.g. 9123 4567';

  @override
  String get invalidPrice => 'Enter a valid price';

  @override
  String get pendingShops => 'Shops waiting for approval';

  @override
  String get approveShop => 'Approve';

  @override
  String get suspendShop => 'Suspend';

  @override
  String get noPendingShops => 'No shops waiting for approval';

  @override
  String get saved => 'Saved';

  @override
  String get mapTitle => 'Map';

  @override
  String get mapPickCrop => 'Pick a crop';

  @override
  String get mapPlantIn => 'Planting in';

  @override
  String get mapTapHint => 'Tap anywhere on the map to see details.';

  @override
  String get mapModelNote =>
      'Model estimate from monthly temperature and altitude only; soil, salinity and water are not included yet.';

  @override
  String get mapNoRequirements =>
      'This crop has no documented temperature requirements yet, so its suitability cannot be computed.';

  @override
  String get envElevation => 'Elevation';

  @override
  String get envTavg => 'Mean temperature';

  @override
  String get envTmin => 'Mean minimum';

  @override
  String get envTmax => 'Mean maximum';

  @override
  String get mapScore => 'Suitability';

  @override
  String get mapSources =>
      'Climate and elevation: WorldClim 2.1 (Fick & Hijmans 2017). Texture and pH: SoilGrids 2.0 (Poggio et al. 2021, ISRIC). Salinity: HWSD v2.0 (FAO & IIASA 2023, CC BY-NC-SA 3.0 IGO). Land suitability: General Soil Map of the Sultanate of Oman (Ministry of Agriculture and Fisheries and FAO, 1990), digitised from photos of the atlas. Oman outline: © OpenStreetMap contributors.';

  @override
  String get mapLoading => 'Loading the map…';

  @override
  String get mapLayerSuit => 'Suitability';

  @override
  String get mapLayerTexture => 'Texture';

  @override
  String get mapLayerPh => 'pH';

  @override
  String get soilUnknown => 'No data';

  @override
  String get phUpTo7 => '7.0 or less';

  @override
  String get ph7to75 => '7.0 – 7.5';

  @override
  String get ph75to8 => '7.5 – 8.0';

  @override
  String get phAbove8 => 'Above 8.0';

  @override
  String get soilTitle => 'Soil (top 30 cm)';

  @override
  String soilSandClay(String sand, String clay) {
    return 'Sand $sand% · Clay $clay%';
  }

  @override
  String get soilConditionsTitle => 'Soil conditions for this crop';

  @override
  String condTexture(String texture) {
    return 'The soil here ($texture) is not among the crop\'s suitable textures';
  }

  @override
  String condPhHigh(String value, String limit) {
    return 'Alkaline soil: pH $value is above the crop\'s limit of $limit';
  }

  @override
  String condPhLow(String value, String limit) {
    return 'Acid soil: pH $value is below the crop\'s limit of $limit';
  }

  @override
  String get soilNoConditions => 'No soil conditions for this crop here';

  @override
  String get soilNote =>
      'Texture and pH are from SoilGrids (a global estimate at 5 km); salinity is from HWSD v2.0 (older, coarser maps, and salinity changes with irrigation and well water). They may not match your farm; test your soil and water before planting.';

  @override
  String get mapLayerSalinity => 'Salinity';

  @override
  String get soilSalinity => 'Salinity';

  @override
  String get salNone => 'Non-saline (below 2)';

  @override
  String get salSlight => 'Slight (2–4)';

  @override
  String get salModerate => 'Moderate (4–8)';

  @override
  String get salStrong => 'Strong (8–16)';

  @override
  String get salVeryStrong => 'Very strong (above 16)';

  @override
  String condSalinity(String value, String limit) {
    return 'Soil salinity $value is above the crop\'s tolerance of $limit, so yield loss is expected';
  }

  @override
  String get waterTitle => 'Irrigation water';

  @override
  String get waterEmptyBody =>
      'Enter the lab result for your well or falaj water, and the app will tell you its quality and its effect on your crops.';

  @override
  String get waterAddTest => 'Enter a water test';

  @override
  String get waterNewTest => 'New test';

  @override
  String get waterSheetTitle => 'Water test result';

  @override
  String get waterSourceLabel => 'Water source';

  @override
  String get waterSourceWell => 'Well';

  @override
  String get waterSourceFalaj => 'Falaj';

  @override
  String get waterSourceDesal => 'Desalinated';

  @override
  String get waterSourceOther => 'Other';

  @override
  String get waterDate => 'Test date';

  @override
  String get waterEcLabel => 'Salinity (the key value)';

  @override
  String get waterEcField => 'EC or TDS as on the lab sheet';

  @override
  String get waterEcRequired =>
      'Enter the salinity in the unit on your lab sheet';

  @override
  String get waterOptional => 'More values, if the test has them';

  @override
  String get waterInvalid => 'Invalid value';

  @override
  String get waterSprinkler => 'I irrigate by sprinkler';

  @override
  String get waterSprinklerHint =>
      'Sprinklers wet the leaves, so chloride limits are lower';

  @override
  String get waterSave => 'Save test';

  @override
  String get waterVerdictNone => 'Fit for irrigation, no restriction';

  @override
  String get waterVerdictSlight => 'Fit for irrigation with care';

  @override
  String get waterVerdictSevere => 'Severe restriction for irrigation';

  @override
  String get paramSalinity => 'Salinity';

  @override
  String get paramInfiltration => 'Infiltration';

  @override
  String get paramSodium => 'Sodium';

  @override
  String get paramChloride => 'Chloride';

  @override
  String get paramBoron => 'Boron';

  @override
  String get sevNone => 'No restriction';

  @override
  String get sevSlight => 'Slight to moderate';

  @override
  String get sevSevere => 'Severe';

  @override
  String get adviceSalinity =>
      'Apply extra water to leach salts below the roots, and choose salt-tolerant crops.';

  @override
  String get adviceInfiltration =>
      'A crust may form and stop water soaking in; gypsum improves infiltration.';

  @override
  String get adviceSodium =>
      'Risk of sodium toxicity to roots, especially in trees.';

  @override
  String get adviceChloride =>
      'May burn leaf tips, especially in citrus and grapes.';

  @override
  String get adviceBoron =>
      'Excess boron harms sensitive crops such as citrus and legumes.';

  @override
  String get advicePh =>
      'Outside the normal range (6.5–8.4); ask the lab for bicarbonate.';

  @override
  String get waterOnCrops => 'Effect on your crops';

  @override
  String waterYield(String pct) {
    return 'Expected yield about $pct';
  }

  @override
  String get waterWithinTolerance => 'Within tolerance';

  @override
  String get waterAboveTolerance => 'Above tolerance: yield loss expected';

  @override
  String get waterNoThreshold => 'No documented salinity limit';

  @override
  String waterCropMax(String ec) {
    return 'Tolerates up to $ec in irrigation water';
  }

  @override
  String get waterAddCropsHint =>
      'Add your crops to see this water\'s effect on them.';

  @override
  String get waterHistory => 'Earlier tests';

  @override
  String get waterDelete => 'Delete test';

  @override
  String get waterDeleteConfirm => 'Delete this test?';

  @override
  String get waterNote =>
      'Guidelines: FAO Irrigation and Drainage Paper 29 (Ayers & Westcot 1985). Yield follows Maas & Hoffman, assuming soil salinity reaches 1.5 × water salinity (15–20% leaching). The test stays on your device only.';

  @override
  String get mapLayerLand => 'Land suitability';

  @override
  String get landS1 => 'Suitable (S1)';

  @override
  String get landS2 => 'Suitable with limits (S2)';

  @override
  String get landN => 'Not suitable for irrigation (N)';

  @override
  String get landNoSheet => 'Sheet not available';

  @override
  String get siteTitle => 'Site assessment';

  @override
  String get sitePotential => 'Potential';

  @override
  String get siteChallenges => 'Challenges';

  @override
  String get siteClimateTitle => 'Climate and elevation';

  @override
  String get siteLandS1 =>
      'Highly to moderately suitable for irrigated farming (1990 soil atlas)';

  @override
  String get siteLandS2 =>
      'Suitable for irrigated farming with limitations to treat (1990 soil atlas)';

  @override
  String get siteLandN =>
      'Not suitable for large-scale irrigated farming (1990 soil atlas); small plots may suit after a soil test';

  @override
  String get siteLandNoSheet =>
      'The soil atlas sheet for this area is not available yet';

  @override
  String siteNonSaline(String v) {
    return 'Non-saline soil ($v)';
  }

  @override
  String siteSalineSlight(String v) {
    return 'Slightly saline ($v): sensitive crops are affected';
  }

  @override
  String siteSalineModerate(String v) {
    return 'Moderately saline ($v): choose tolerant crops and leach with irrigation';
  }

  @override
  String siteSalineStrong(String v) {
    return 'Strongly saline ($v): only a few tolerant crops';
  }

  @override
  String get siteLoam => 'Loamy: holds water and nutrients well';

  @override
  String get siteSandy =>
      'Sandy: holds little water or fertiliser; drip irrigation suits it';

  @override
  String get siteClayey =>
      'Clayey: slow drainage; watch for standing water and salt';

  @override
  String siteAlkaline(String v) {
    return 'Alkaline soil (pH $v): iron, zinc and phosphorus uptake may fall';
  }

  @override
  String siteMountainous(String v) {
    return 'Mountainous ($v m of relief around): slopes and shallow soil';
  }

  @override
  String siteRolling(String v) {
    return 'Rolling land ($v m of relief around)';
  }

  @override
  String siteHighland(String v) {
    return 'Highland ($v m): cooler summers';
  }

  @override
  String siteSummerHeat(String v, String month) {
    return 'Severe summer heat: mean maximum $v° in $month';
  }

  @override
  String siteWinterCold(String v, String month) {
    return 'Cold winters: mean minimum $v° in $month, a risk to sensitive crops';
  }

  @override
  String siteMildWinter(String v, String month) {
    return 'Mild winter (mean minimum $v° in $month) suits the vegetable season';
  }

  @override
  String siteCropsNow(String month, String crops) {
    return 'Crops whose temperature suits planting in $month: $crops';
  }

  @override
  String get listSeparator => ', ';

  @override
  String get calendarSubtitle => 'Your farm dates in Hijri and Gregorian';

  @override
  String get farmSubtitle =>
      'Your crops and their irrigation water in one place';

  @override
  String get mapSubtitle =>
      'Pick a crop and a month to see where it suits Oman';

  @override
  String get storeSubtitle => 'Farm supply shops in your wilayat';

  @override
  String get storeOfflineTitle => 'The store needs an internet connection';

  @override
  String cropsHeading(int n) {
    return 'Crops ($n)';
  }

  @override
  String tempBand(String range) {
    return 'Best temperature $range°';
  }

  @override
  String get settingsSubtitle => 'Language and administration';

  @override
  String get settingsAbout => 'About';

  @override
  String get settingsAboutBody =>
      'Crop data from FAO and peer-reviewed sources, reviewed by the project owner before publishing.';

  @override
  String get retry => 'Try again';

  @override
  String get mapAboutData => 'About the data and sources';

  @override
  String get mapChangeCrop => 'Change';

  @override
  String mapSuitShare(String share, String month) {
    return 'Suitable or highly suitable on $share of Oman\'s land when planted in $month';
  }

  @override
  String get mapTapHintShort => 'Tap any place to assess it';

  @override
  String get farmOverviewCrops => 'crops on your farm';

  @override
  String get farmNextHarvest => 'Next harvest';

  @override
  String get farmWaterStatus => 'Irrigation water';

  @override
  String get farmWaterUntested => 'Not tested yet';

  @override
  String get farmNoHarvestSoon => 'No dates yet';

  @override
  String get waterSourcesTitle => 'Guidelines and source';

  @override
  String get mapLayerTerrain => 'Terrain';

  @override
  String get unitMeters => 'm';

  @override
  String get calendarJumpToday => 'Today';

  @override
  String get calendarGregorian => 'Gregorian';

  @override
  String get calendarHijri => 'Hijri';

  @override
  String calendarMoonAge(int n) {
    return 'Moon day $n';
  }

  @override
  String get storeWhatTitle => 'What you\'ll find in the store';

  @override
  String get storeFeatShops => 'Farm supply shops in your wilayat';

  @override
  String get storeFeatPrices => 'Their products and prices';

  @override
  String get storeFeatContact => 'Call the shop or message it on WhatsApp';

  @override
  String get mapZoomHint => 'Pinch to zoom in and see every wilayat\'s name.';

  @override
  String get homeSetLocationTitle => 'Where is your farm?';

  @override
  String get homeSetLocationBody =>
      'Pick your wilayat and the app suggests what suits planting now in your area, and when.';

  @override
  String get homePickWilayat => 'Pick your wilayat';

  @override
  String get homeOrMap => 'Or set the exact spot on the map';

  @override
  String homeFarmIn(String place) {
    return 'Your farm is in $place';
  }

  @override
  String get homeChange => 'Change';

  @override
  String get wilayatSearch => 'Search wilayats';

  @override
  String homePlantNow(String month) {
    return 'Suits planting in $month in your area';
  }

  @override
  String get homePlantNowNote =>
      'By your area\'s temperature only; test soil and water before planting.';

  @override
  String get homePlantNone =>
      'No documented crop suits your area\'s temperature for planting this month.';

  @override
  String get homeTasks => 'Coming up on your farm';

  @override
  String get homeAllCrops => 'All crops';

  @override
  String cropMonthsTitle(String place) {
    return 'Best planting months in $place';
  }

  @override
  String get cropMonthsNoLocation =>
      'Set your farm\'s location to see the best months to plant this crop in your area.';

  @override
  String cropMonthsBest(String months) {
    return 'Best months to start: $months';
  }

  @override
  String get cropMonthsNone =>
      'By the model, your area\'s temperature does not suit this crop in any month.';

  @override
  String get mapSetFarm => 'Make this my farm\'s location';

  @override
  String get mapFarmSaved => 'Your farm\'s location is saved';

  @override
  String get dururLabel => 'Current darr';

  @override
  String dururNext(String name, String date) {
    return 'Next: $name starts $date';
  }

  @override
  String get dururBatinah => 'Muscat and Batinah count';

  @override
  String get dururInterior => 'Interior and Dhahirah count';

  @override
  String get dururOutside =>
      'The book documents two counts: Muscat and the Batinah, and the Interior and Dhahirah (with Rustaq, Awabi, Nakhal and Wadi Al Maawil). Your farm is outside both, so pick the nearer one.';

  @override
  String get dururSource =>
      'Source: Al-Muwaiti (2012), Al-Hisab al-Ma\'thur fi Mawasim al-Durur, National Records and Archives Authority.';

  @override
  String get map2d => 'Map';

  @override
  String get map3d => '3D relief';

  @override
  String get map3dHint => 'Drag to turn the model';

  @override
  String get map3dReset => 'Reset view';

  @override
  String get photoCredits => 'Photo credits';

  @override
  String photoCreditLine(String author, String license) {
    return 'Photo: $author — $license — Wikimedia Commons';
  }

  @override
  String get lifeCycleTitle => 'Life cycle';

  @override
  String get stageSeedling => 'Germination and seedling';

  @override
  String get stageYoungPlant => 'Young plant';

  @override
  String get stageVegetative => 'Vegetative growth';

  @override
  String get stageFlowering => 'Flowering and fruit set';

  @override
  String get stageHarvest => 'Maturity and harvest';

  @override
  String get stageInitialText =>
      'From planting until the crop covers about 10% of the ground. Roots are short and most water evaporates from the soil surface, so irrigate lightly and often.';

  @override
  String get stageDevelopmentText =>
      'From 10% cover until the crop covers the ground fully, often around the start of flowering. Water use rises quickly as the leaves spread.';

  @override
  String get stageMidText =>
      'From full cover to the start of maturity, including flowering and fruit set. The season\'s highest water use, and for many crops its longest stage.';

  @override
  String get stageLateText =>
      'From the start of maturity to harvest or full senescence. Water use falls; how much to irrigate now differs from crop to crop.';

  @override
  String lifeCycleTotal(int days) {
    return 'About $days days from planting to harvest';
  }

  @override
  String lifeCyclePlantedAgo(int days) {
    return 'Planted on your farm $days days ago';
  }

  @override
  String get lifeCycleNow => 'Now';

  @override
  String lifeCycleDays(int from, int to) {
    return 'Day $from – $to';
  }

  @override
  String get lifeCycleSource =>
      'Stage lengths and meaning: FAO Paper 56 (Allen et al., 1998), chapter 6. Photos: Wikimedia Commons.';

  @override
  String get photoMain => 'Main photo';

  @override
  String get tabDiagnose => 'Diagnose';

  @override
  String get tabAdvisor => 'Advisor';

  @override
  String get diagnoseTitle => 'Diagnose';

  @override
  String get diagnoseSubtitle =>
      'Photograph a plant to find what is wrong and how to treat it';

  @override
  String get diagnoseComingTitle => 'Pests and diseases from a photo';

  @override
  String get diagnosePoint1 =>
      'Take two or three photos of the plant; the app suggests the most likely cause with its confidence.';

  @override
  String get diagnosePoint2 =>
      'A treatment plan in order: immediate steps, growing practice, biological, then a pesticide registered in Oman.';

  @override
  String get diagnosePoint3 =>
      'Below 70% confidence, or for a quarantine pest, the case goes to an agricultural engineer.';

  @override
  String get advisorTitle => 'Advisor';

  @override
  String get advisorSubtitle => 'Ask about your farm, or ask for an engineer';

  @override
  String get advisorComingTitle => 'Farm advisor and consultations';

  @override
  String get advisorPoint1 =>
      'A smart advisor that knows your farm and answers from cited, approved sources.';

  @override
  String get advisorPoint2 =>
      'Chat with an agricultural engineer, or request a field visit.';

  @override
  String get advisorPoint3 =>
      'Soil, water and leaf tests explained, and the farming library.';

  @override
  String comingInPhase(int phase) {
    return 'Coming · phase $phase';
  }

  @override
  String get homeShortcutMap => 'Suitability map';

  @override
  String get homeShortcutCalendar => 'Calendar and durur';

  @override
  String get designTitle => 'Design system';

  @override
  String get designSubtitle =>
      'Every interface element on one page for review: colours, type, buttons and cards, in day and night mode.';

  @override
  String get designEntry => 'Design system (for review)';

  @override
  String get designDay => 'Day';

  @override
  String get designNight => 'Night';

  @override
  String get designColors => 'Colours';

  @override
  String get designType => 'Type';

  @override
  String get designButtons => 'Buttons';

  @override
  String get designControls => 'Selection controls';

  @override
  String get designInputs => 'Input fields';

  @override
  String get designCards => 'Cards';

  @override
  String designContrast(String ratio) {
    return 'contrast $ratio:1 on the page';
  }

  @override
  String get colorPalm => 'Palm green';

  @override
  String get colorPalmRole => 'Main colour: buttons and key headings';

  @override
  String get colorSand => 'Sand beige';

  @override
  String get colorSandRole => 'Page background';

  @override
  String get colorFalaj => 'Falaj turquoise';

  @override
  String get colorFalajRole => 'Everything about irrigation: text and links';

  @override
  String get colorFalajGraphic => 'Light falaj turquoise';

  @override
  String get colorFalajGraphicRole => 'Icons and charts only, never text';

  @override
  String get colorRed => 'Calm red';

  @override
  String get colorRedRole => 'Warnings and errors';

  @override
  String get colorSarooj => 'Sarooj';

  @override
  String get colorSaroojRole => 'Heat and seasonal notices';

  @override
  String get colorInk => 'Text';

  @override
  String get colorInkRole => 'Main text';

  @override
  String get colorMuted => 'Secondary text';

  @override
  String get colorMutedRole => 'Sources, dates and notes';

  @override
  String get designSampleScreenTitle => 'My farm';

  @override
  String get designSampleSection => 'Today\'s tasks';

  @override
  String get designSampleCardTitle => 'Watering the palms';

  @override
  String get designSampleBody =>
      'Example only: run the drip 45 minutes in the morning, then water again in two days.';

  @override
  String get designSampleButton => 'Watered';

  @override
  String get designSampleSecondary => 'Source: FAO Paper 56 · estimated';

  @override
  String get designDoneWatering => 'Watered';

  @override
  String get designSecondaryAction => 'Photograph the plant';

  @override
  String get designHowCalculated => 'How was this calculated?';

  @override
  String get designCancel => 'Cancel';

  @override
  String get designDisabled => 'Unavailable';

  @override
  String get designSaved => 'Saved';

  @override
  String get designChipVegetables => 'Vegetables';

  @override
  String get designChipFruit => 'Fruit';

  @override
  String get designChipForage => 'Forage';

  @override
  String get designDrip => 'Drip';

  @override
  String get designFlood => 'Flood';

  @override
  String get designQuietHours => 'Quiet hours for notifications';

  @override
  String get designDontKnow => 'I don\'t know';

  @override
  String get designAreaLabel => 'Plot area (m²)';

  @override
  String get designAreaHint => 'e.g. 2500';

  @override
  String get designAreaError => 'Enter a number above zero';

  @override
  String get designWaterTitle => 'Today\'s watering';

  @override
  String get designWaterBody => 'Example of a watering card.';

  @override
  String get designWarnTitle => 'Weather warning';

  @override
  String get designWarnBody =>
      'Example only: strong wind tomorrow, postpone spraying.';

  @override
  String get designHeatTitle => 'Heat wave';

  @override
  String get designHeatBody =>
      'Example only: higher heat raises the plant\'s water need.';

  @override
  String get accountTitle => 'My account';

  @override
  String get accountEntry => 'My account';

  @override
  String get accountEntrySignedOut =>
      'Not signed in: your data is kept on this device';

  @override
  String accountEntrySignedIn(String email) {
    return 'Signed in as $email';
  }

  @override
  String get accountOffline =>
      'The account needs the app\'s server, which is not enabled in this build. Everything you enter is kept on your device and works offline.';

  @override
  String get accountSignedInAs => 'You are signed in with';

  @override
  String get accountWhatIsSaved =>
      'When you add your farm it is saved to your account, so you find it on any device you sign in from. No one else can see your farm\'s data.';

  @override
  String get accountWhy =>
      'Sign in to keep your farm and its schedules in your account. The app also works without an account, keeping your data on this device.';

  @override
  String get accountCreate => 'New account';

  @override
  String get accountPhoneLater =>
      'Signing in with an Omani phone number and a code will be added later.';

  @override
  String get authWrongCredentials => 'The email or password is not correct.';

  @override
  String get authEmailTaken =>
      'This email is already registered. Choose “Sign in”.';

  @override
  String authWeakPassword(int min) {
    return 'The password must be at least $min characters.';
  }

  @override
  String get authInvalidEmail =>
      'Enter a valid email address, like name@example.com';

  @override
  String get authNotConfirmed =>
      'Confirm your email first, from the message we sent you.';

  @override
  String get authNetwork =>
      'Could not connect. Check the internet and try again.';

  @override
  String get authOther => 'Something unexpected went wrong. Try again.';

  @override
  String authCheckEmail(String email) {
    return 'We sent a confirmation message to $email. Open it, then sign in.';
  }

  @override
  String authResetSent(String email) {
    return 'We sent a password reset link to $email.';
  }

  @override
  String get authForgotPassword => 'Forgot your password?';

  @override
  String authPasswordHelp(int min) {
    return 'At least $min characters';
  }

  @override
  String get landS1Label => 'Highly suitable';

  @override
  String get landS2Label => 'Suitable';

  @override
  String get landS3Label => 'Suitable with conditions';

  @override
  String get landNLabel => 'Not suitable';

  @override
  String get suitYearTitle => 'Suitability through the year';

  @override
  String suitPeriodRange(String from, String to) {
    return 'from $from to $to';
  }

  @override
  String suitPeriodSingle(String month) {
    return 'in $month';
  }

  @override
  String get suitPeriodJoin => ' and ';

  @override
  String suitWhyAllYear(String crop) {
    return '$crop suits this place all year.';
  }

  @override
  String suitWhyAllYearBut(String crop, String reason) {
    return '$crop can be grown here all year, but $reason.';
  }

  @override
  String suitWhyMonths(String crop, String period, String reason) {
    return '$crop suits this place $period only, because $reason.';
  }

  @override
  String suitWhyConditional(String crop, String period, String reason) {
    return '$crop suits this place with conditions $period, because $reason.';
  }

  @override
  String suitWhyNever(String crop, String reason) {
    return '$crop does not suit this place at any time, because $reason.';
  }

  @override
  String reasonHeat(String month, String value, String limit) {
    return 'the heat of $month here ($value°) passes the crop\'s limit ($limit°)';
  }

  @override
  String reasonCold(String month, String value, String limit) {
    return 'the cold of $month here ($value°) is below what the crop tolerates ($limit°)';
  }

  @override
  String reasonAltitude(String value, String limit) {
    return 'the altitude here ($value m) is above the crop\'s limit ($limit m)';
  }

  @override
  String reasonSalinity(String value, String limit) {
    return 'soil or water salinity ($value) passes what the crop tolerates ($limit), so yield drops';
  }

  @override
  String reasonPhHigh(String value, String limit) {
    return 'the soil is too alkaline (pH $value, limit $limit)';
  }

  @override
  String reasonPhLow(String value, String limit) {
    return 'the soil is too acid (pH $value, limit $limit)';
  }

  @override
  String get reasonTexture =>
      'the soil texture here is not one the crop is listed for';

  @override
  String reasonChill(String value, String limit) {
    return 'winter chill here ($value hours) is below the crop\'s need ($limit)';
  }

  @override
  String get fieldTrialBadge => 'Needs a field trial';

  @override
  String get fieldTrialNote =>
      'No Omani trials proving this crop have been published yet; start small and ask an extension engineer.';

  @override
  String suitUnknownFactors(String factors) {
    return 'Not judged for lack of data: $factors';
  }

  @override
  String get factorChill => 'winter chill';

  @override
  String get factorSalinity => 'salinity';

  @override
  String get factorPh => 'soil pH';

  @override
  String get factorTexture => 'soil texture';

  @override
  String get factorAltitude => 'altitude';

  @override
  String get factorTemperature => 'temperature';

  @override
  String get suitPeriodAllYear => 'all year';

  @override
  String suitPlantingIn(String month) {
    return 'Planting in $month';
  }

  @override
  String get suitMonthNoLimit => 'Nothing limits planting in this month';

  @override
  String get jTitle => 'Add a farm';

  @override
  String jStep(String n, String total) {
    return 'Step $n of $total';
  }

  @override
  String get jNext => 'Next';

  @override
  String get jBack => 'Back';

  @override
  String get jSave => 'Save the farm';

  @override
  String get jLocTitle => 'Where is your farm?';

  @override
  String get jLocHint =>
      'Tap your farm on the map, or use your current location.';

  @override
  String get jMyLocation => 'My location';

  @override
  String get jLocFailed => 'Could not find your location. Tap the map instead.';

  @override
  String get jOutsideOman =>
      'This point is outside Oman. The app is for Omani farms.';

  @override
  String jPlaceNear(String place) {
    return 'Near $place';
  }

  @override
  String get jAreaTitle => 'How big is the plot?';

  @override
  String get jDraw => 'Draw the edges';

  @override
  String get jType => 'Type the area';

  @override
  String get jDrawHint =>
      'Tap the plot\'s corners one after another around it.';

  @override
  String get jUndo => 'Undo';

  @override
  String get jClear => 'Clear';

  @override
  String get jAreaM2 => 'Area in square metres';

  @override
  String jAreaIs(String area) {
    return 'Area: $area';
  }

  @override
  String get jCornersNeeded => 'Add at least three corners.';

  @override
  String get jBoundaryCrosses =>
      'The edges cross; tap the corners in order around the plot.';

  @override
  String get jBoundaryTooBig =>
      'The plot is too large; draw one plot at a time.';

  @override
  String get jAreaInvalid => 'Type an area above zero.';

  @override
  String get jCropTitle => 'What do you grow?';

  @override
  String get jSuggest => 'Suggest for me';

  @override
  String get jSuggestNote =>
      'Ranked by how well they suit planting at your farm this month.';

  @override
  String get jNoSuggest => 'No crop suits planting here this month.';

  @override
  String get jAllCrops => 'All crops';

  @override
  String get jSearchCrop => 'Search crops';

  @override
  String jPlantedOn(String date) {
    return 'Planted on: $date';
  }

  @override
  String get jChangeDate => 'Change date';

  @override
  String get jIrrTitle => 'How do you irrigate?';

  @override
  String get irrDrip => 'Drip';

  @override
  String get irrBubbler => 'Bubblers';

  @override
  String get irrSprinkler => 'Sprinklers';

  @override
  String get irrFlood => 'Flood or basins';

  @override
  String get irrFalaj => 'Falaj';

  @override
  String get jSoilTitle => 'Soil and water';

  @override
  String get jSoilOptional =>
      'Optional: each answer makes the schedules more accurate.';

  @override
  String get jSoilDontKnow => 'I don\'t know';

  @override
  String get jSoilDontKnowNote =>
      'We read your soil from the map; results are estimates.';

  @override
  String get jSoilSimple => 'Simple description';

  @override
  String get jSoilLab => 'Lab analysis';

  @override
  String get jHandTitle =>
      'Wet a handful of soil and rub it between your fingers:';

  @override
  String get jHandSandy => 'Gritty, falls apart (sandy)';

  @override
  String get jHandLoamy => 'Smooth, holds a little (loamy)';

  @override
  String get jHandClayey => 'Sticky, moulds like dough (clayey)';

  @override
  String get jGravel => 'Has gravel';

  @override
  String get jSaltCrust => 'White salt crust on top';

  @override
  String get jInfilTitle =>
      'Pour a bucket of water: how long does it take to soak in?';

  @override
  String get jInfilFast => 'A minute or less';

  @override
  String get jInfilMedium => 'A few minutes';

  @override
  String get jInfilSlow => 'It stays a long time';

  @override
  String get jLabSand => 'Sand %';

  @override
  String get jLabSilt => 'Silt %';

  @override
  String get jLabClay => 'Clay %';

  @override
  String get jLabEc => 'Soil salinity EC (dS/m)';

  @override
  String get jLabPh => 'Soil pH';

  @override
  String get jLabOm => 'Organic matter %';

  @override
  String get jLabSum => 'Sand, silt and clay should add up to about 100.';

  @override
  String get jLabRange => 'Implausible value; check the report.';

  @override
  String get jWaterTitle => 'Irrigation water source';

  @override
  String get srcWell => 'Well';

  @override
  String get srcFalaj => 'Falaj';

  @override
  String get srcMunicipal => 'Municipal';

  @override
  String get srcDesalinated => 'Desalinated';

  @override
  String get srcOther => 'Other';

  @override
  String get jWaterEc => 'Water salinity EC (dS/m) from a meter';

  @override
  String get jWaterEcNote =>
      'Leave empty if unknown, but measuring it matters, especially on the Batinah.';

  @override
  String get jDoneTitle => 'Your farm is ready';

  @override
  String get jName => 'Farm name';

  @override
  String get jDefaultName => 'My farm';

  @override
  String get jTodayWater => 'Today\'s water for the whole plot';

  @override
  String jLitres(String n) {
    return '$n litres';
  }

  @override
  String jEveryDays(String n, String litres) {
    return 'Irrigate every $n days, $litres litres each time';
  }

  @override
  String get jEveryDay => 'Irrigate every day';

  @override
  String get jSplit =>
      'Sandy soil: give each irrigation in two halves, morning and evening.';

  @override
  String get jNoKc =>
      'This crop has no water-need data yet, so we will not guess a number.';

  @override
  String get jHow => 'How was this calculated?';

  @override
  String jConfidence(String level) {
    return 'Confidence: $level';
  }

  @override
  String get confEstimate => 'estimate';

  @override
  String get confMedium => 'medium';

  @override
  String get confPrecise => 'precise';

  @override
  String get jEstimateNote =>
      'Computed from your place\'s monthly mean temperatures; it gets more accurate once daily weather is connected.';

  @override
  String get jSavedLocal => 'The farm is saved on your phone.';

  @override
  String get jSavedSynced =>
      'The farm is saved on your phone and in your account.';

  @override
  String get farmAddJourney => 'Add your farm';

  @override
  String get farmAddJourneyNote =>
      'Under two minutes: place, area, crop, irrigation.';

  @override
  String get farmMyFarms => 'My farms';

  @override
  String farmArea(String area, String feddan) {
    return '$area m² ($feddan feddan)';
  }

  @override
  String get wTitle => 'Weather at your farm today';

  @override
  String wMaxMin(String max, String min) {
    return 'High $max° · Low $min°';
  }

  @override
  String wHumidity(String n) {
    return 'Humidity $n%';
  }

  @override
  String wWind(String n) {
    return 'Wind $n km/h';
  }

  @override
  String wRain(String n) {
    return 'Rain $n mm';
  }

  @override
  String get wNoRain => 'No rain';

  @override
  String get wSourceOpen => 'Source: Open-Meteo (open backup source)';

  @override
  String get wSourceOman => 'Source: Omani Meteorology';

  @override
  String wStale(String when) {
    return 'Offline: last updated $when';
  }

  @override
  String get wOfficial =>
      'Official warnings come only from the Omani Meteorology';

  @override
  String get wOfficialOpen => 'Open Omani Meteorology warnings';

  @override
  String get wNoLocation => 'Set your farm\'s location to see its weather.';

  @override
  String get wUnavailable =>
      'Could not get the weather now. We will try again.';

  @override
  String get wRetry => 'Try again';

  @override
  String get waterNeedPlain =>
      'The crop\'s water need changes with its growth stages. Your farm\'s schedule shows the irrigation in litres.';

  @override
  String get sTitle => 'Irrigation schedule';

  @override
  String sTodayWater(String litres) {
    return 'Irrigate $litres litres today';
  }

  @override
  String sTodayMinutes(String minutes) {
    return 'Run the pump $minutes minutes';
  }

  @override
  String get sNoFlow => 'Enter your system\'s flow to see the minutes';

  @override
  String sNoToday(String date, String litres) {
    return 'No irrigation today. Next on $date: $litres litres';
  }

  @override
  String get sDone => 'Done';

  @override
  String get sDoneToday => 'Recorded: irrigated today';

  @override
  String get sUndo => 'Undo';

  @override
  String sCovers(String n) {
    return 'Covers $n days';
  }

  @override
  String get sEveryDay => 'Daily';

  @override
  String get sNoPlan =>
      'No schedule yet for this crop: its water-need data is missing.';

  @override
  String get sNoCrop => 'Add a crop to this farm to see its schedule.';

  @override
  String get sFlow => 'System flow (litres per hour)';

  @override
  String get sFlowHelp =>
      'Total flow of all emitters in the plot. Example: 500 drippers × 4 L/h = 2000.';

  @override
  String get sSave => 'Save';

  @override
  String get sForecastNote =>
      'The first seven days use the forecast; later days use the place\'s monthly averages.';

  @override
  String get sOpen => 'Open the schedule';

  @override
  String get sSplitShort => 'In two halves';

  @override
  String get rTitle => 'Today\'s irrigation';

  @override
  String rLine(String farm, String litres) {
    return '$farm: $litres litres';
  }

  @override
  String get rSection => 'Irrigation reminder';

  @override
  String get rEnabled => 'Remind me on irrigation days';

  @override
  String get rAt => 'Reminder time';

  @override
  String rQuiet(String from, String to) {
    return 'Quiet hours: $from to $to';
  }

  @override
  String get rQuietFrom => 'Quiet from';

  @override
  String get rQuietTo => 'Quiet until';

  @override
  String rMoved(String time) {
    return 'That time is in quiet hours; the reminder will arrive at $time.';
  }

  @override
  String get rWebNote => 'Reminders work in the phone app, not in the browser.';

  @override
  String get rDenied =>
      'Notifications are not allowed. Turn them on in the phone settings.';

  @override
  String get unitM2 => 'm²';

  @override
  String get listSep => ', ';

  @override
  String get jForecastNote => 'Computed from today\'s forecast at your farm.';

  @override
  String get jTexture => 'Soil texture';

  @override
  String get jTextureFromLab => 'Worked out from the sand, silt and clay';

  @override
  String get jTextureHelp =>
      'Pick it from the lab report, or enter sand, silt and clay and it is worked out.';

  @override
  String get tex_sand => 'Sand';

  @override
  String get tex_loamySand => 'Loamy sand';

  @override
  String get tex_sandyLoam => 'Sandy loam';

  @override
  String get tex_loam => 'Loam';

  @override
  String get tex_siltLoam => 'Silt loam';

  @override
  String get tex_silt => 'Silt';

  @override
  String get tex_sandyClayLoam => 'Sandy clay loam';

  @override
  String get tex_clayLoam => 'Clay loam';

  @override
  String get tex_siltyClayLoam => 'Silty clay loam';

  @override
  String get tex_sandyClay => 'Sandy clay';

  @override
  String get tex_siltyClay => 'Silty clay';

  @override
  String get tex_clay => 'Clay';

  @override
  String get fTitle => 'Fertilizer schedule';

  @override
  String get fOpen => 'Fertilizer schedule';

  @override
  String get fMethodFertigation => 'Fertigation (with the irrigation water)';

  @override
  String get fMethodBroadcast => 'Broadcast on the soil';

  @override
  String get fYield => 'Expected harvest (t/ha)';

  @override
  String fYieldOman(String value) {
    return 'Oman average $value t/ha (statistical yearbook). Change it if your harvest differs.';
  }

  @override
  String fYieldMine(String value) {
    return 'Your expected harvest: $value t/ha';
  }

  @override
  String get fTrees => 'Number of trees or palms';

  @override
  String get fTreeAge => 'Their age in years';

  @override
  String get fNoCrop =>
      'Add a crop to this farm to see its fertilizer schedule.';

  @override
  String get fNoData =>
      'There is no sourced fertilizer data for this crop yet, so we will not guess.';

  @override
  String get fNeedsYield =>
      'Enter the expected harvest to work out the schedule.';

  @override
  String get fNeedsTrees =>
      'Enter the number of trees and their age to work out the schedule.';

  @override
  String get fSoilTest => 'Soil and water tests';

  @override
  String get fSoilNone =>
      'No test: amounts are estimates. A test usually lowers the fertilizer.';

  @override
  String fSoilHas(String p, String k) {
    return 'Phosphorus $p · Potassium $k mg/kg';
  }

  @override
  String get fSoilP => 'Available phosphorus (Olsen) mg/kg';

  @override
  String get fSoilK => 'Exchangeable potassium mg/kg';

  @override
  String get fWaterNo3 => 'Nitrate-nitrogen in the irrigation water mg/L';

  @override
  String get fEnterTests => 'Enter the tests';

  @override
  String get fSeason => 'The whole season';

  @override
  String fKg(String kg) {
    return '$kg kg';
  }

  @override
  String fDose(String date) {
    return 'Dose on $date';
  }

  @override
  String get fDone => 'Fertilized';

  @override
  String get fDoneRecorded => 'Recorded: fertilized';

  @override
  String get fWarnCaP =>
      'Do not mix calcium nitrate with phosphate in one tank: it precipitates and blocks drippers.';

  @override
  String get fWarnCaS =>
      'Do not mix calcium nitrate with sulphates in one tank.';

  @override
  String get fCalcareous =>
      'Your soil is calcareous: use chelated iron and zinc, or foliar sprays.';

  @override
  String get fLeafTest =>
      'Palms and trees: a yearly leaf test is advised to correct the schedule.';

  @override
  String get fReview => 'Some values are still under review by the agronomist.';

  @override
  String fNext(String date, String what) {
    return 'Next fertilizer $date: $what';
  }

  @override
  String get fPostponed => 'Postponed for forecast rain';

  @override
  String get fPast => 'Past';

  @override
  String rFertBuy(String date, String what) {
    return 'Buy for the dose on $date: $what';
  }

  @override
  String rFertToday(String what) {
    return 'Fertilize today: $what';
  }

  @override
  String get rFertTitle => 'Fertilizer';

  @override
  String get productGeneric => 'Fertilizer type';

  @override
  String get productGenericHelp =>
      'So farmers see your product in their fertilizer schedules.';

  @override
  String get productPackKg => 'Pack weight (kg)';

  @override
  String get invalidPack => 'Invalid weight';

  @override
  String get fBuyTitle => 'Where to buy the season\'s fertilizer';

  @override
  String get fBuyNone => 'No shop has listed this fertilizer in the store yet.';

  @override
  String get fBuyOffline => 'The store needs an internet connection.';

  @override
  String fBuyLine(String shop, String packs, String pack, String cost) {
    return '$shop: $packs × $pack kg pack = $cost OMR';
  }

  @override
  String fSeasonCost(String cost) {
    return 'Season cost at the cheapest shops: $cost OMR';
  }

  @override
  String get fSeasonCostPartial => '(some fertilizers have no store price)';

  @override
  String fOrderWhatsApp(String shop) {
    return 'Order from $shop on WhatsApp';
  }

  @override
  String fOrderMessage(String items) {
    return 'Hello, I would like to order the season\'s fertilizer:\n$items\nFrom the Mazari Oman app.';
  }

  @override
  String get pAi => 'Active ingredient (as on the label)';

  @override
  String get pBanned =>
      'This pesticide is prohibited in Oman (Ministerial Decision 160/2023) and cannot be listed.';

  @override
  String get pDose => 'Dose from the label';

  @override
  String get pPerLitre => 'Per litre of water (ml or g)';

  @override
  String get pPerHa => 'Per hectare (ml or g)';

  @override
  String get pPhi => 'Pre-harvest interval (days)';

  @override
  String get pRei => 'No entry after spraying (hours)';

  @override
  String get pRainFree => 'Rain-free hours after spraying';

  @override
  String get pMoa => 'IRAC or FRAC group';

  @override
  String get pPackSize => 'Pack size';

  @override
  String get pLabelNote =>
      'Enter as on the pack label; the app never changes the dose.';

  @override
  String get spTitle => 'Spraying and protection';

  @override
  String get spOpen => 'Spraying';

  @override
  String get spAdd => 'Add a spray';

  @override
  String get spNone =>
      'No sprays yet. Integrated pest management: watch the pest first, spray only when needed.';

  @override
  String get spPest => 'Pest or disease';

  @override
  String get spProduct => 'Pesticide';

  @override
  String get spFromStore => 'From the store';

  @override
  String get spManual => 'Enter the label myself';

  @override
  String get spProductName => 'Trade name';

  @override
  String get spTank => 'Sprayer tank (litres)';

  @override
  String get spPerTree => 'Litres of spray per tree';

  @override
  String get spPerHa => 'Litres of spray per hectare';

  @override
  String spDate(String date) {
    return 'Spray date: $date';
  }

  @override
  String get spHarvest => 'Planned harvest (optional)';

  @override
  String spResult(String litres, String tanks, String perTank, String unit) {
    return '$litres L of spray = $tanks tanks, $perTank $unit of product per tank';
  }

  @override
  String spPacks(String n) {
    return 'Packs needed: $n';
  }

  @override
  String spFirstHarvest(String date) {
    return 'First day harvest is allowed: $date';
  }

  @override
  String get spPhiConflict =>
      'Warning: the planned harvest is inside the pre-harvest interval. Delay the harvest or choose a product with a shorter interval.';

  @override
  String spRei(String date) {
    return 'No entry to the field before $date';
  }

  @override
  String spRotation(String group) {
    return 'Same group as the last spray ($group): change the group to avoid resistance.';
  }

  @override
  String get spBees =>
      'The crop may be in flower: spray at dusk or dawn to protect bees.';

  @override
  String spWindow(String from, String to, String wind, String temp) {
    return 'Best time: $from–$to (wind $wind km/h, $temp°, no rain)';
  }

  @override
  String get spNoWindow => 'No suitable spray window in the next two days.';

  @override
  String get spDone => 'Sprayed';

  @override
  String spDoneAt(String date) {
    return 'Sprayed on $date';
  }

  @override
  String get spSave => 'Save';

  @override
  String get spBanned =>
      'This pesticide is prohibited in Oman (Ministerial Decision 160/2023).';

  @override
  String spReminder(String farm, String product, String pest) {
    return 'Spray today at $farm: $product for $pest';
  }

  @override
  String get spReminderTitle => 'Spraying';

  @override
  String get spHow => 'How was this calculated?';

  @override
  String get catGreenhouse => 'Greenhouses and shading';

  @override
  String get catServices => 'Services';

  @override
  String get shopCr => 'Commercial registration number';

  @override
  String get shopLicense =>
      'Ministry licence to sell fertilizers or pesticides (if any)';

  @override
  String get shopCrRequired =>
      'The commercial registration is needed to approve the shop.';

  @override
  String adminDocs(String cr, String lic) {
    return 'CR: $cr · Licence: $lic';
  }

  @override
  String get seedVariety => 'Variety';

  @override
  String get seedPropagation => 'Propagation';

  @override
  String get seedHealth => 'Has a health certificate';

  @override
  String get prop_offshoot => 'Offshoot';

  @override
  String get prop_tissue_culture => 'Tissue culture';

  @override
  String get prop_seed => 'Seed';

  @override
  String get prop_grafted => 'Grafted';

  @override
  String get prop_cutting => 'Cutting';

  @override
  String get storeSearch => 'Search by name or active ingredient';

  @override
  String get storeNoResults => 'No results.';

  @override
  String get needsTitle => 'My needs now';

  @override
  String get needsNone =>
      'No fertilizer or spraying planned in the next two weeks.';

  @override
  String needsFert(String farm, String date, String what) {
    return '$farm: dose on $date — $what';
  }

  @override
  String needsSpray(String farm, String date, String product, String ai) {
    return '$farm: spray on $date — $product ($ai)';
  }

  @override
  String get needsCompare => 'Compare prices';

  @override
  String get plTitle => 'Pest and disease library';

  @override
  String get plOpen => 'Pests';

  @override
  String get plIntro =>
      'Pests and diseases of each crop from reviewed scientific sources, with their signs and how to prevent them. Pests active this month come first.';

  @override
  String get plEmpty =>
      'No pests are published yet. The library is under review.';

  @override
  String get plActiveOnly => 'Active this month only';

  @override
  String get plNoneActive =>
      'No pest of this crop is recorded as active this month.';

  @override
  String get plActiveNow => 'Active this month';

  @override
  String get plReferMinistryShort => 'Report to Ministry';

  @override
  String get plReferEngineerShort => 'Needs an engineer';

  @override
  String get plReferMinistry =>
      'Report to the Ministry of Agriculture at once; do not spray before it is confirmed';

  @override
  String get plReferEngineer =>
      'Show it to an agricultural engineer or a lab to confirm before any pesticide';

  @override
  String get plSymptoms => 'Signs';

  @override
  String get plPrevention => 'Prevention (no pesticides)';

  @override
  String plOnCrop(String crop) {
    return 'On $crop';
  }

  @override
  String plParts(String parts) {
    return 'Part attacked: $parts';
  }

  @override
  String get plMonthsUnknown =>
      'Months of activity in Oman are not yet documented in the source.';

  @override
  String get plNoPesticideNote =>
      'The app names no pesticide before the diagnosis is confirmed. After that: use a pesticide not banned in Oman, with the dose and pre-harvest interval from the label only.';

  @override
  String get plLibraryCard =>
      'Browse the pests and diseases of your crops and their signs';

  @override
  String get pkInsect => 'Insect';

  @override
  String get pkMite => 'Mite';

  @override
  String get pkFungus => 'Fungal disease';

  @override
  String get pkOomycete => 'Fungal-like disease (oomycete)';

  @override
  String get pkBacterium => 'Bacterial disease';

  @override
  String get pkPhytoplasma => 'Phytoplasma';

  @override
  String get pkVirus => 'Viral disease';

  @override
  String get pkNematode => 'Nematode';

  @override
  String get csTopicDiagnosis => 'Pest or disease';

  @override
  String get csTopicIrrigation => 'Irrigation';

  @override
  String get csTopicFertilizer => 'Fertilizer';

  @override
  String get csTopicSpray => 'Spraying and protection';

  @override
  String get csTopicOther => 'Other question';

  @override
  String get csStatusOpen => 'Waiting for an engineer';

  @override
  String get csStatusClaimed => 'With the engineer';

  @override
  String get csStatusAnswered => 'Answered';

  @override
  String get csStatusClosed => 'Closed';

  @override
  String get csOutcomeConfirmedPest => 'Pest or disease in the library';

  @override
  String get csOutcomeUnlistedPest => 'Pest or disease not in the library';

  @override
  String get csOutcomeNutrient => 'Nutrient deficiency or excess';

  @override
  String get csOutcomeWater => 'Thirst, waterlogging or salinity';

  @override
  String get csOutcomeOther => 'Other cause (heat, wind, herbicide...)';

  @override
  String get csOutcomeUnsure => 'Not sure: needs a visit';

  @override
  String get csNeedAccount =>
      'A consultation needs an account so the engineer knows whom to answer. Sign in or create an account.';

  @override
  String get csAskTitle => 'Ask an engineer';

  @override
  String get csAskIntro =>
      'Your question, photos and farm details go to a verified agricultural engineer, who answers you here.';

  @override
  String get csTopic => 'Topic';

  @override
  String csSuspected(String pest) {
    return 'You suspect: $pest';
  }

  @override
  String get csMinistryNote =>
      'This pest must be reported to the Ministry of Agriculture. Do not move infected plant parts or treat it yourself. The engineer will follow up; you can also report it to the plant protection section of your wilayat directorate.';

  @override
  String get csMinistryEngineer =>
      'Suspected quarantine pest: confirm the diagnosis and report it to the Ministry, then record that when confirming.';

  @override
  String get csFarm => 'Farm';

  @override
  String get csFarmHelp =>
      'We send the engineer the farm details (area, irrigation, soil, water salinity) so they don\'t have to ask.';

  @override
  String get csNoFarm => 'No farm';

  @override
  String get csQuestion => 'Your question';

  @override
  String get csQuestionHint =>
      'Describe what you see: since when? Which part of the plant? Is it spreading?';

  @override
  String get csQuestionTooShort => 'Write your question first.';

  @override
  String get csPhotos => 'Photos (up to 3)';

  @override
  String get csPhotosHint =>
      'The whole plant, a close-up of the affected part, and the underside of a leaf, in daylight.';

  @override
  String get csCamera => 'Take photo';

  @override
  String get csGallery => 'From gallery';

  @override
  String get csRemovePhoto => 'Remove photo';

  @override
  String get csConsent => 'Allow my photos to be used to improve diagnosis';

  @override
  String get csConsentHelp =>
      'After the engineer confirms the diagnosis, the photos are used without your name to test photo diagnosis on Omani pests.';

  @override
  String get csSendFailed => 'Not sent. Check the connection and try again.';

  @override
  String get csSubmit => 'Send to the engineer';

  @override
  String get csEmergency =>
      'In case of pesticide poisoning call emergency at once: 9999.';

  @override
  String get csMineTitle => 'My consultations';

  @override
  String get csMineEmpty =>
      'No consultations yet. Ask an engineer about any problem on your farm.';

  @override
  String get csLoadFailed => 'Could not load. Check the connection.';

  @override
  String get csCaseTitle => 'Consultation';

  @override
  String get csRateTitle => 'How was the answer?';

  @override
  String get csRateSkip => 'Close without rating';

  @override
  String get csConfirmed => 'Confirmed diagnosis saved.';

  @override
  String get csWaiting =>
      'Your question is in the engineers\' queue. The answer will arrive here.';

  @override
  String get csNoMessages => 'No messages yet.';

  @override
  String get csReplyHint => 'Write a message';

  @override
  String get csSend => 'Send';

  @override
  String get csClaim => 'Take this case';

  @override
  String get csRelease => 'Return to queue';

  @override
  String get csConfirm => 'Record confirmed diagnosis';

  @override
  String get csClose => 'Close consultation';

  @override
  String get csFarmContext => 'Farm details';

  @override
  String get csCtxArea => 'Area';

  @override
  String get csCtxPlanted => 'Planted on';

  @override
  String get csCtxIrrigation => 'Irrigation';

  @override
  String get csCtxWater => 'Water';

  @override
  String get csCtxSoil => 'Soil';

  @override
  String get csCtxTrees => 'Trees';

  @override
  String get csCtxLocation => 'Location';

  @override
  String get csConfirmTitle => 'Confirmed diagnosis';

  @override
  String get csOutcome => 'Outcome';

  @override
  String get csPest => 'Pest or disease';

  @override
  String get csOtherName => 'Name or description';

  @override
  String get csMinistryReported => 'Reported to the Ministry';

  @override
  String get csNote => 'Note for the team (not shown to the farmer)';

  @override
  String get csSave => 'Save';

  @override
  String get csEngineerTitle => 'Engineer dashboard';

  @override
  String csQueue(int n) {
    return 'Waiting ($n)';
  }

  @override
  String csAssigned(int n) {
    return 'My cases ($n)';
  }

  @override
  String get csQueueEmpty => 'No new consultations.';

  @override
  String get csAssignedEmpty => 'You have not taken any case yet.';

  @override
  String csPending(String name) {
    return 'Your application as $name is under review. The dashboard opens once the admin verifies you.';
  }

  @override
  String get csApplyIntro =>
      'For agricultural engineers and extension officers: register your details; the admin reviews them before you receive consultations.';

  @override
  String get csFullName => 'Full name';

  @override
  String get csBio => 'Experience and employer';

  @override
  String get csApply => 'Send application';

  @override
  String get csSpecProtection => 'Plant protection';

  @override
  String get csSpecIrrigation => 'Irrigation';

  @override
  String get csSpecSoil => 'Soil and fertility';

  @override
  String get csSpecPalm => 'Date palm';

  @override
  String get csSpecVegetables => 'Vegetables';

  @override
  String get csSpecFruit => 'Fruit trees';

  @override
  String get csAdminEngineers => 'Engineers';

  @override
  String get csAdminNone => 'No applications.';

  @override
  String get csEntryAsk => 'Ask an engineer';

  @override
  String get csEntryAskSub =>
      'Send your question and photos to a verified agricultural engineer.';

  @override
  String get csEntryMine => 'My consultations';

  @override
  String get csEntryEngineer => 'Engineer dashboard';

  @override
  String get csEntryEngineerSub =>
      'For engineers: receive and answer consultations.';

  @override
  String get csDiagnoseCard =>
      'Photograph the plant and send it to an engineer';

  @override
  String get csDiagnoseCardSub =>
      'Automatic photo diagnosis opens once its accuracy is proven on Omani photos. Until then an agricultural engineer diagnoses.';

  @override
  String get advChatTitle => 'Smart advisor';

  @override
  String get advChatEntrySub =>
      'Ask about your farm: irrigation, fertilizer, pests';

  @override
  String get advChatDisclaimer =>
      'Automatic answers from the app\'s library. Amounts come from the tested calculation engine; any disease is confirmed by an engineer.';

  @override
  String get advChatHint => 'Type your question…';

  @override
  String get advChatSend => 'Send';

  @override
  String get advChatNew => 'New conversation';

  @override
  String get advChatThinking => 'The advisor is searching the library…';

  @override
  String get advChatEx1 => 'How much water does my farm need this week?';

  @override
  String get advChatEx2 => 'My tomato leaves are yellow. What could cause it?';

  @override
  String get advChatEx3 => 'When is my next fertilizer dose?';

  @override
  String get advChatReferTitle =>
      'An agricultural engineer should look at this';

  @override
  String get advChatReferButton => 'Write to an engineer';

  @override
  String get advNoticeRefused =>
      'The advisor can\'t answer this question. Try rewording it or ask an engineer.';

  @override
  String get advNoticeUnfinished =>
      'The advisor didn\'t finish. Ask again more briefly.';

  @override
  String get advNoticeCutShort =>
      'The answer was too long and stopped. Type “continue” for the rest.';

  @override
  String get advFailNotConfigured =>
      'The smart advisor isn\'t switched on yet.';

  @override
  String get advFailSignIn => 'Sign in to use the advisor.';

  @override
  String get advFailDailyLimit =>
      'You\'ve reached today\'s question limit. Try again tomorrow.';

  @override
  String get advFailBusy => 'The advisor is busy. Try again shortly.';

  @override
  String get advFailTooLong =>
      'This conversation is too long. Start a new one.';

  @override
  String get advFailNetwork =>
      'Couldn\'t connect. Check the internet and try again.';

  @override
  String get advChatFull =>
      'This conversation is long. Start a new one to keep asking.';

  @override
  String get advNeedAccount =>
      'The smart advisor needs an account, as each account has a daily number of questions. Sign in or create an account.';

  @override
  String get csNew => 'New';

  @override
  String get labTitle => 'Lab tests';

  @override
  String get labEntrySub =>
      'Soil, water and leaves: enter results and see what they mean';

  @override
  String get labOpen => 'Lab tests';

  @override
  String get labPickFarm => 'Choose the farm';

  @override
  String get labNoFarm => 'Add your farm first to link tests to it.';

  @override
  String get labSoil => 'Soil test';

  @override
  String get labWater => 'Water test';

  @override
  String get labLeaf => 'Leaf test';

  @override
  String get labLeafBody =>
      'Reading a leaf test needs crop-specific sufficiency ranges we have not approved yet. Send the report to an engineer to read it for you.';

  @override
  String get labLeafAsk => 'Ask an engineer about a leaf test';

  @override
  String get labAddSoil => 'Add a soil test result';

  @override
  String get labNoSoil => 'No soil test saved for this farm yet.';

  @override
  String labLatest(String date) {
    return 'Latest test: $date';
  }

  @override
  String get labHistory => 'Earlier tests';

  @override
  String get labDelete => 'Delete this test';

  @override
  String get labDate => 'Sampling date';

  @override
  String get labName => 'Laboratory (optional)';

  @override
  String get labEc => 'Soil salinity EC (dS/m)';

  @override
  String get labEcBasis => 'How salinity was measured, as on the report';

  @override
  String get labBasisPaste => 'Saturated paste (ECe)';

  @override
  String get labBasis11 => '1:1 extract';

  @override
  String get labBasis15 => '1:5 extract';

  @override
  String get labBasisUnknown => 'Not stated';

  @override
  String get labPh => 'Soil pH';

  @override
  String get labOm => 'Organic matter %';

  @override
  String get labLime => 'Lime (calcium carbonate) %';

  @override
  String get labP => 'Available phosphorus (Olsen) mg/kg';

  @override
  String get labK => 'Exchangeable potassium mg/kg';

  @override
  String get labSand => 'Sand %';

  @override
  String get labSilt => 'Silt %';

  @override
  String get labClay => 'Clay %';

  @override
  String get labSave => 'Save result';

  @override
  String get labEmpty => 'Enter at least one value from the report.';

  @override
  String get labBadValue => 'Implausible value; check it on the report.';

  @override
  String get labSumBad => 'Sand, silt and clay should add up to about 100.';

  @override
  String get labSaved => 'Test saved and the farm\'s soil updated.';

  @override
  String get labToneGood => 'Fine';

  @override
  String get labToneWatch => 'Watch';

  @override
  String get labToneProblem => 'Problem';

  @override
  String get labSalinity => 'Salinity';

  @override
  String get labSalNeedsPaste =>
      'This reading is not from a saturated paste, so it cannot be compared with crop tolerance. Ask the lab for ECe.';

  @override
  String get labSalClassVeryLow => 'Very low: suits even sensitive plants.';

  @override
  String get labSalClassLow => 'Low: suits moderately sensitive plants.';

  @override
  String get labSalClassModerate =>
      'Moderate: suits moderately tolerant plants.';

  @override
  String get labSalClassHigh => 'High: suits tolerant plants only.';

  @override
  String get labSalClassVeryHigh =>
      'Very high: suits very tolerant plants only.';

  @override
  String labSalYield(String crop, int pct) {
    return 'At this salinity $crop is expected to give about $pct% of its full yield.';
  }

  @override
  String labSalFull(String crop) {
    return 'Below $crop\'s tolerance: no yield loss from salinity is expected.';
  }

  @override
  String get labSalAction =>
      'Wash salts down with extra irrigation of less salty water if the soil drains well, and enter an irrigation-water test so the schedule adds leaching water.';

  @override
  String get labPhLabel => 'pH';

  @override
  String get labPhStronglyAcid => 'Strongly acid';

  @override
  String get labPhModeratelyAcid => 'Moderately acid';

  @override
  String get labPhSlightlyAcid => 'Slightly acid';

  @override
  String get labPhNeutral => 'Neutral';

  @override
  String get labPhSlightlyAlkaline => 'Slightly alkaline';

  @override
  String get labPhModeratelyAlkaline => 'Moderately alkaline';

  @override
  String get labPhStronglyAlkaline => 'Strongly alkaline';

  @override
  String labPhAbove(String crop) {
    return 'Above the range that suits $crop.';
  }

  @override
  String labPhBelow(String crop) {
    return 'Below the range that suits $crop.';
  }

  @override
  String labPhWithin(String crop) {
    return 'Within the range that suits $crop.';
  }

  @override
  String get labPhIronZinc =>
      'Above 7.5, iron and zinc deficiency (yellowing between the veins of young leaves) can show in sensitive crops.';

  @override
  String get labLimeLabel => 'Lime';

  @override
  String get labLimeLow => 'Low';

  @override
  String get labLimeMedium => 'Medium';

  @override
  String get labLimeHigh =>
      'High: this soil\'s pH is hard to change, and sensitive plants may yellow.';

  @override
  String get labOmLabel => 'Organic matter';

  @override
  String get labOmVeryLow => 'Very low';

  @override
  String get labOmLow => 'Low';

  @override
  String get labOmMedium => 'Medium';

  @override
  String get labOmHigh => 'High';

  @override
  String get labOmVeryHigh => 'Very high';

  @override
  String get labOmNeedsTexture =>
      'We need the soil texture (sand, silt, clay) to rate it.';

  @override
  String get labOmAction =>
      'Well-rotted manure and crop residues raise it and help sandy soil hold water.';

  @override
  String get labPLabel => 'Phosphorus';

  @override
  String get labKLabel => 'Potassium';

  @override
  String get labClassVeryLow => 'Very low';

  @override
  String get labClassLow => 'Low';

  @override
  String get labClassMedium => 'Medium';

  @override
  String get labClassHigh => 'High';

  @override
  String get labClassVeryHigh => 'Very high';

  @override
  String get labNutrientEffect =>
      'The fertilizer schedule takes this value automatically and adjusts the amount.';

  @override
  String get labOpenFert => 'Open the fertilizer schedule';

  @override
  String get labSources =>
      'Sources: New Mexico State University Circular CR-676 (2015) for pH, lime, salinity and organic matter; FAO Bulletin 16 Table 13 for phosphorus and potassium; FAO 29 for crop salt tolerance. Draft values awaiting engineer review.';

  @override
  String get labCompare => 'Compare years';

  @override
  String get labGuide => 'How to take a soil sample';

  @override
  String get labGuide1 =>
      'Split the farm into similar parts (soil type, crop, slope) and take one composite sample from each: about one per half hectare, and no more than 4 hectares per sample.';

  @override
  String get labGuide2 =>
      'Walk each part in a zigzag and take 10 to 20 small, equal-sized cores, after scraping away surface litter.';

  @override
  String get labGuide3Field =>
      'Depth for vegetables and field crops: 0 to 15 cm.';

  @override
  String get labGuide3Tree =>
      'Depth for palms and trees: three separate samples, 0–30, 30–60 and 60–90 cm.';

  @override
  String get labGuide4 =>
      'Avoid field edges, paths, freshly fertilized spots and wet or stony places.';

  @override
  String get labGuide5 =>
      'Mix the cores in a clean plastic bucket, dry in the shade, not the sun, then pack in a double plastic bag.';

  @override
  String get labGuide6 =>
      'Write on the bag: farm name and place, date, depth, previous and next crop, and fertilizers used.';

  @override
  String get labGuide7 =>
      'Ask the lab for: salinity by saturated paste (ECe), pH, lime, organic matter, phosphorus (Olsen), potassium and texture. Ask your wilayat\'s agriculture directorate for the nearest lab.';

  @override
  String get labGuideSource =>
      'Source: Soil Sampling Guidelines, Pacific soil analysis network (CSIRO/ACIAR, 2021).';

  @override
  String get labUnitDsm => 'dS/m';

  @override
  String get labUnitMgKg => 'mg/kg';

  @override
  String get labFarmsHint =>
      'Choose a farm to see its test results or add a new one.';

  @override
  String get pmTitle => 'Infestation map';

  @override
  String get pmEntrySub =>
      'Pests confirmed by engineers across Oman\'s wilayats, and an alert when one appears in yours';

  @override
  String get pmPeriod7 => 'Week';

  @override
  String get pmPeriod30 => 'Month';

  @override
  String get pmPeriod90 => '3 months';

  @override
  String get pmMine => 'Your wilayat';

  @override
  String get pmMineNone =>
      'No confirmed infestations in your wilayat in this period.';

  @override
  String get pmMineNoFarm =>
      'Add your farm and we will tell you about confirmed infestations in your wilayat.';

  @override
  String pmCases(int n, String date) {
    return 'Confirmed cases: $n · latest $date';
  }

  @override
  String pmAlert(String pest) {
    return '$pest appeared in your wilayat this week';
  }

  @override
  String get pmAlertMore =>
      'Check your farm, and ask an engineer if you see symptoms.';

  @override
  String get pmEmpty => 'No confirmed infestations in this period.';

  @override
  String pmOffline(String date) {
    return 'Offline: last updated $date';
  }

  @override
  String get pmAbout =>
      'Only diagnoses an engineer confirmed appear here, grouped by wilayat, with no farmer name or farm location. Quarantine pests are announced officially by the Ministry and are not on this map.';

  @override
  String get pmApprox =>
      'The wilayat is taken as the nearest wilayat centre to the farm, so it may differ near borders.';

  @override
  String get pmLegend => 'Bigger circles mean more confirmed cases';

  @override
  String get pmOpenPest => 'About the pest';

  @override
  String get pmAsk => 'Ask an engineer';

  @override
  String get pmAllWilayats => 'All wilayats';

  @override
  String get authMethodEmail => 'Email';

  @override
  String get authMethodPhone => 'Phone number';

  @override
  String get authPhone => 'Omani phone number';

  @override
  String get authPhoneHint => 'e.g. 9123 4567';

  @override
  String get authSendCode => 'Send verification code';

  @override
  String authCodeSent(String phone) {
    return 'We sent a 6-digit code by text message to $phone.';
  }

  @override
  String get authCode => 'Verification code';

  @override
  String get authVerify => 'Confirm sign-in';

  @override
  String get authResend => 'Resend the code';

  @override
  String get authChangeNumber => 'Change number';

  @override
  String get authInvalidPhone =>
      'Enter a valid Omani mobile number: 8 digits starting with 9 or 7.';

  @override
  String get authBadCode => 'The code is 6 digits.';

  @override
  String get authWrongCode =>
      'The code is wrong or has expired. Ask for a new one.';

  @override
  String get authTooMany => 'Too many requests. Wait a minute and try again.';

  @override
  String get authSmsUnavailable =>
      'Text messages are not available right now. Use email instead.';

  @override
  String get authPhoneNote =>
      'Your number is used to sign in only; no engineer or shop sees it.';

  @override
  String get accountDelete => 'Delete my account';

  @override
  String get accountDeleteTitle => 'Delete your account for good?';

  @override
  String get accountDeleteBody =>
      'We will delete from the server your account, saved farms, consultations and their photos, and your alerts. This cannot be undone. Diagnoses an engineer confirmed stay on the infestation map without your name. Data saved on this phone stays until you clear it or remove the app.';

  @override
  String get accountDeleteCancel => 'Cancel';

  @override
  String get accountDeleteConfirm => 'Delete for good';

  @override
  String get accountDeleted =>
      'Your account and data were deleted from the server.';

  @override
  String get privacyTitle => 'Privacy and terms of use';

  @override
  String get privacyEntry => 'Privacy and terms of use';

  @override
  String get privacyUpdated => 'Last updated: 16 December 2026';

  @override
  String get privacyCollectH => 'What we collect';

  @override
  String get privacyCollect =>
      '• Without an account: nothing about you is sent; your farms and schedules stay on your phone.\n• With an account: your email or phone number, your farms (name, location, crops), your consultations and their photos, and lab results if you save them.\n• Location: used only when you place your farm on the map; never tracked in the background.\n• Notifications: a device token to send irrigation reminders and engineer replies.';

  @override
  String get privacyUseH => 'How we use it';

  @override
  String get privacyUse =>
      '• To work out irrigation and fertilizer schedules for your farm, and crop suitability for your location.\n• To pass your consultation and photos to an agricultural engineer and send you the reply.\n• The infestation map shows only counts of confirmed cases per wilayat, without your name or farm location.\n• We do not sell your data and show no ads.';

  @override
  String get privacyShareH => 'Who we share it with';

  @override
  String get privacyShare =>
      '• The engineer who takes your consultation sees your question, photos, crop and wilayat.\n• Service providers that run the app: Supabase (database and storage), notification services (Firebase and Huawei), the SMS provider for sign-in codes, and Anthropic for the smart advisor\'s answers (your questions are sent without your name).\n• Official bodies when Omani law requires it, or to report a quarantine pest without your personal data.';

  @override
  String get privacyKeepH => 'Keeping and deleting';

  @override
  String get privacyKeep =>
      'Your data is kept while your account exists. You can delete your account and all its server data at any time from Account → Delete my account.';

  @override
  String get privacyTermsH => 'Terms of use';

  @override
  String get privacyTerms =>
      '• The app gives guidance; its figures are estimates from cited scientific sources, and the final decision is yours or an engineer\'s who sees your farm.\n• Pesticides: follow the product label and the pre-harvest interval, and never use a pesticide banned in Oman.\n• Do not send photos or text that are not yours or that harm others.';

  @override
  String get privacyContactH => 'Contact';

  @override
  String privacyContact(String email) {
    return 'Questions about your privacy: $email';
  }

  @override
  String get plantingWindowTitle => 'Planting dates from Omani trials';

  @override
  String get plantingWindowAllOman => 'All of Oman';

  @override
  String plantingWindowRange(String start, String end) {
    return 'From $start to $end';
  }

  @override
  String growthDiagramSemantics(int days) {
    return 'Drawing of the plant growing from planting to harvest over $days days';
  }

  @override
  String get partRoot => 'Root';

  @override
  String get partStem => 'Stem';

  @override
  String get partLeaf => 'Leaf';

  @override
  String get partFlower => 'Flower';

  @override
  String get partFruit => 'Fruit';

  @override
  String get partTrunk => 'Trunk';

  @override
  String get partCanopy => 'Canopy';

  @override
  String growthDay(int day) {
    return 'Day $day';
  }

  @override
  String growthYouAreHere(int day) {
    return 'Your farm: day $day';
  }

  @override
  String get statLitres => 'L';

  @override
  String get statWaterToday => 'Water today';

  @override
  String get statToday => 'Today';

  @override
  String get statDays => 'days';

  @override
  String get statNextSpray => 'Next spray';

  @override
  String get storeSponsored => 'Sponsored';

  @override
  String get storeSponsoredNote =>
      '«Sponsored» means the shop paid to appear first in this list only. The app\'s recommendations (product, dose, cheapest shop) are never affected by payment.';

  @override
  String get spBuyTitle => 'Where to buy this pesticide';

  @override
  String get spBuyNone =>
      'No shop in the store sells a product with this active ingredient yet.';

  @override
  String spBuyLine(
    String shop,
    String packs,
    String pack,
    String unit,
    String cost,
  ) {
    return '$shop: $packs × $pack $unit pack = $cost OMR';
  }

  @override
  String get spBuyNote =>
      'The amount is from this product\'s own label; read the label before spraying.';

  @override
  String spOrderMessage(String items) {
    return 'Hello, I would like to order:\n$items\nfrom the Oman Farmer app.';
  }

  @override
  String get ipTitle => 'Innovative solutions';

  @override
  String get ipEntrySub =>
      'Intercropping, crops under palms, crop rotation, soilless culture';

  @override
  String get ipIntro =>
      'Ways of farming that make better use of land and water and reduce pests. Each comes with its benefits, what to watch for, and its scientific source.';

  @override
  String get ipEmpty =>
      'No solutions published yet. The agronomist reviews them before they are published.';

  @override
  String get ipBenefits => 'Why it helps';

  @override
  String get ipCautions => 'Watch for';
}
