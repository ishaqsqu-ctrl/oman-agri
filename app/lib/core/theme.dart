import 'package:flutter/material.dart';

/// The app's palette (SPEC §3): palm green for the main colour, sand beige
/// for backgrounds, falaj turquoise for irrigation, a calm red for warnings,
/// and sarooj (the burnt-clay mortar of falaj walls) for heat. Each crop still
/// brings its own tint.
///
/// Every colour used for text meets WCAG AA (4.5:1) on the surfaces it sits
/// on, in both themes; test/core/design_system_test.dart checks it. Measured
/// on sand: [palmGreen] 6.7, [textMuted] 5.2, [falajText] 5.0, [alert] 5.6,
/// [saroojText] 5.2.
abstract final class Palette {
  // Light theme.
  static const palmGreen = Color(0xFF1F5E3B);
  static const palmSoft = Color(0xFFD7E8DC);
  static const sand = Color(0xFFF5EFE3);
  static const sandDeep = Color(0xFFEBE3D3);
  static const falaj = Color(0xFF168A88); // charts and icons only, not text
  static const falajSoft = Color(0xFFD3ECEA);
  static const falajText = Color(0xFF0F7270);
  static const sarooj = Color(0xFFB8894A); // fills only
  static const saroojSoft = Color(0xFFF3E6D1);
  static const saroojText = Color(0xFF845B29);
  static const alert = Color(0xFFA8382F);
  static const alertSoft = Color(0xFFF6DEDA);
  static const ink = Color(0xFF14231B);
  static const textMuted = Color(0xFF5A665E);
  static const line = Color(0xFFE2D9C7);

  // Dark theme ("night mode").
  static const darkBg = Color(0xFF111712);
  static const darkSurface = Color(0xFF18211B);
  static const darkRaised = Color(0xFF1F2B23);
  static const darkPalm = Color(0xFF8FD1A8);
  static const darkInk = Color(0xFFE6EDE7);
  static const darkMuted = Color(0xFF9AA89F);
  static const darkFalaj = Color(0xFF5CC6C2);
  static const darkSarooj = Color(0xFFD9AE6E);
  static const darkAlert = Color(0xFFF08A80);
  static const darkLine = Color(0xFF2C3A31);

  // The drawn terraces keep their deeper greens.
  static const terrace = Color(0xFF0E3A2F);
  static const terraceMid = Color(0xFF2F6B4F);
  static const terraceSoft = palmSoft;
  static const darkTerrace = darkPalm;

  // Older names, kept so existing call sites read the new palette.
  static const stone = sand;
  static const stoneDeep = sandDeep;
  static const limestone = sand;
  static const palm = palmGreen;
  static const dates = sarooj;
  static const pomegranate = alert;
  static const darkPomegranate = darkAlert;
}

/// Display: Reem Kufi, geometric Kufi like the inscriptions on Omani forts.
/// Everything else: IBM Plex Sans Arabic, built for screens.
const headingFont = 'ReemKufi';
const bodyFont = 'IBMPlexSansArabic';

/// Kept for callers that name the app's Arabic family.
const arabicFontFamily = bodyFont;

/// Corner radii by role, so hierarchy shows in the shape too.
abstract final class Radii {
  static const section = 22.0;
  static const tile = 18.0;
  static const inner = 12.0;
}

/// Water, heat and alert accents, outside the Material scheme so they stay meaningful.
@immutable
class DataColors extends ThemeExtension<DataColors> {
  const DataColors({
    required this.water,
    required this.waterSoft,
    required this.heat,
    this.heatSoft = Palette.saroojSoft,
    this.alert = Palette.pomegranate,
  });

  final Color water;
  final Color waterSoft;
  final Color heat;
  final Color heatSoft;
  final Color alert;

  static DataColors of(BuildContext context) => Theme.of(context).extension<DataColors>()!;

  @override
  DataColors copyWith({Color? water, Color? waterSoft, Color? heat, Color? heatSoft, Color? alert}) => DataColors(
      water: water ?? this.water,
      waterSoft: waterSoft ?? this.waterSoft,
      heat: heat ?? this.heat,
      heatSoft: heatSoft ?? this.heatSoft,
      alert: alert ?? this.alert);

  @override
  DataColors lerp(DataColors? other, double t) => other == null
      ? this
      : DataColors(
          water: Color.lerp(water, other.water, t)!,
          waterSoft: Color.lerp(waterSoft, other.waterSoft, t)!,
          heat: Color.lerp(heat, other.heat, t)!,
          heatSoft: Color.lerp(heatSoft, other.heatSoft, t)!,
          alert: Color.lerp(alert, other.alert, t)!);
}

FontWeight _w(double weight) => FontWeight.values[((weight / 100).round() - 1).clamp(0, 8)];

/// Display type: only for screen titles and the few big numbers.
TextStyle _d(double size, double weight, {double height = 1.2}) => TextStyle(
    fontFamily: headingFont,
    fontSize: size,
    height: height,
    fontWeight: _w(weight),
    fontVariations: [FontVariation('wght', weight)]);

/// Body and interface type. Arabic is never letter-spaced (it breaks the
/// joins); figures are tabular so numbers line up in tables and counters.
TextStyle _t(double size, double weight, {double height = 1.5}) => TextStyle(
    fontFamily: bodyFont,
    fontSize: size,
    height: height,
    fontWeight: _w(weight),
    letterSpacing: 0,
    fontFeatures: const [FontFeature.tabularFigures()]);

ThemeData buildTheme({Brightness brightness = Brightness.light}) {
  final dark = brightness == Brightness.dark;
  final scheme = dark
      ? const ColorScheme.dark(
          primary: Palette.darkPalm,
          onPrimary: Palette.darkBg,
          primaryContainer: Color(0xFF1F4532),
          onPrimaryContainer: Color(0xFFD5EEDF),
          secondary: Palette.darkFalaj,
          onSecondary: Palette.darkBg,
          secondaryContainer: Color(0xFF123D3B),
          onSecondaryContainer: Color(0xFFCDEDEB),
          tertiary: Palette.darkSarooj,
          tertiaryContainer: Color(0xFF45331A),
          onTertiaryContainer: Color(0xFFF3E1C4),
          error: Palette.darkAlert,
          errorContainer: Color(0xFF4A1F1B),
          onErrorContainer: Color(0xFFFFDAD5),
          surface: Palette.darkSurface,
          onSurface: Palette.darkInk,
          surfaceContainerLowest: Palette.darkBg,
          surfaceContainerLow: Color(0xFF151D17),
          surfaceContainer: Palette.darkRaised,
          surfaceContainerHigh: Color(0xFF243128),
          surfaceContainerHighest: Color(0xFF2A382E),
          outline: Palette.darkMuted,
          outlineVariant: Palette.darkLine,
        )
      : const ColorScheme.light(
          primary: Palette.palmGreen,
          onPrimary: Colors.white,
          primaryContainer: Palette.palmSoft,
          onPrimaryContainer: Palette.ink,
          secondary: Palette.falajText,
          onSecondary: Colors.white,
          secondaryContainer: Palette.falajSoft,
          onSecondaryContainer: Color(0xFF07332F),
          tertiary: Palette.saroojText,
          tertiaryContainer: Palette.saroojSoft,
          onTertiaryContainer: Color(0xFF3B2809),
          error: Palette.alert,
          errorContainer: Palette.alertSoft,
          onErrorContainer: Color(0xFF5C1610),
          surface: Colors.white,
          onSurface: Palette.ink,
          surfaceContainerLowest: Colors.white,
          surfaceContainerLow: Color(0xFFFAF7F1),
          surfaceContainer: Color(0xFFF5F0E6),
          surfaceContainerHigh: Palette.sandDeep,
          surfaceContainerHighest: Color(0xFFE3DACA),
          outline: Palette.textMuted,
          outlineVariant: Palette.line,
        );
  final ink = scheme.onSurface;
  // SPEC §3: body text at least 16 px; secondary text (sources, dates,
  // captions) 13-14 px by the owner's decision. Arabic needs taller lines than
  // Latin for its ascenders, descenders and dots: body 1.7, titles 1.4.
  final text = TextTheme(
    displayLarge: _d(44, 700, height: 1.15),
    displayMedium: _d(36, 700, height: 1.15),
    displaySmall: _d(30, 650, height: 1.2),
    headlineMedium: _d(26, 650, height: 1.3),
    headlineSmall: _t(22, 700, height: 1.4),
    titleLarge: _t(20, 700, height: 1.4),
    titleMedium: _t(18, 600, height: 1.45),
    titleSmall: _t(16, 600, height: 1.45),
    labelLarge: _t(16, 600, height: 1.4), // buttons
    labelMedium: _t(14, 600, height: 1.4), // secondary
    labelSmall: _t(13, 500, height: 1.4), // secondary, smallest allowed
    bodyLarge: _t(17, 400, height: 1.7),
    bodyMedium: _t(16, 400, height: 1.7), // the base body size
    bodySmall: _t(14, 400, height: 1.6), // secondary
  ).apply(bodyColor: ink, displayColor: ink);
  final bg = dark ? Palette.darkBg : Palette.stone;
  final surface = dark ? Palette.darkSurface : Colors.white;
  final hairline = BorderSide(color: scheme.outlineVariant);
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    brightness: brightness,
    fontFamily: bodyFont,
    textTheme: text,
    scaffoldBackgroundColor: bg,
    splashFactory: InkRipple.splashFactory,
    visualDensity: VisualDensity.standard,
    extensions: [
      dark
          ? const DataColors(
              water: Palette.darkFalaj,
              waterSoft: Color(0xFF123D3B),
              heat: Palette.darkSarooj,
              heatSoft: Color(0xFF45331A),
              alert: Palette.darkAlert)
          : const DataColors(water: Palette.falaj, waterSoft: Palette.falajSoft, heat: Palette.saroojText),
    ],
    appBarTheme: AppBarTheme(
      backgroundColor: bg,
      foregroundColor: ink,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: _d(22, 650).copyWith(color: ink),
    ),
    cardTheme: CardThemeData(
      color: surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radii.section), side: hairline),
    ),
    chipTheme: ChipThemeData(
      labelStyle: _t(15, 600).copyWith(color: ink),
      secondaryLabelStyle: _t(15, 600).copyWith(color: scheme.onPrimary),
      side: hairline,
      shape: const StadiumBorder(),
      backgroundColor: surface,
      selectedColor: scheme.primary,
      checkmarkColor: scheme.onPrimary,
      showCheckmark: false,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(64, 52),
        textStyle: _t(16, 600),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(64, 48),
        textStyle: _t(16, 600),
        side: hairline,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(minimumSize: const Size(48, 48), textStyle: _t(16, 600)),
    ),
    // Every tappable thing is at least 48 × 48 (SPEC §3).
    iconButtonTheme: IconButtonThemeData(style: IconButton.styleFrom(minimumSize: const Size(48, 48))),
    materialTapTargetSize: MaterialTapTargetSize.padded,
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: scheme.primary,
      foregroundColor: scheme.onPrimary,
      elevation: 2,
      highlightElevation: 4,
      extendedTextStyle: _t(16, 600),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: SegmentedButton.styleFrom(
        minimumSize: const Size(48, 48),
        textStyle: _t(15, 600),
        side: hairline,
        selectedBackgroundColor: scheme.primary,
        selectedForegroundColor: scheme.onPrimary,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: surface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: hairline),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: hairline),
      focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: scheme.secondary, width: 2)),
      hintStyle: _t(16, 400).copyWith(color: scheme.outline),
    ),
    listTileTheme: ListTileThemeData(
      titleTextStyle: _t(17, 600).copyWith(color: ink),
      subtitleTextStyle: _t(14, 400).copyWith(color: scheme.outline),
      iconColor: scheme.primary,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radii.inner)),
    ),
    dividerTheme: DividerThemeData(color: scheme.outlineVariant, space: 1, thickness: 1),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: surface,
      dragHandleColor: scheme.outlineVariant,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radii.section)),
      titleTextStyle: _t(18, 700).copyWith(color: ink),
      contentTextStyle: _t(16, 400).copyWith(color: ink),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: dark ? Palette.darkRaised : Palette.palmGreen,
      contentTextStyle: _t(16, 500).copyWith(color: dark ? scheme.onSurface : Colors.white),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
  );
}

/// Sections sit on the stone ground with a hairline edge, not a floating shadow:
/// flat like a terrace wall. Kept as a function so every call site agrees.
List<BoxShadow> softShadow(BuildContext context) => const [];

/// The section surface: white (raised in dark mode) with a hairline border.
BoxDecoration sectionDecoration(BuildContext context, {double radius = Radii.section, Color? color}) {
  final theme = Theme.of(context);
  final s = theme.colorScheme;
  final dark = theme.brightness == Brightness.dark;
  // Cards are frosted panes over the page's photograph: nearly opaque so text
  // stays crisp, with a bright upper edge where light catches the glass.
  return BoxDecoration(
    color: color ?? s.surface.withValues(alpha: dark ? 0.88 : 0.90),
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(color: dark ? s.outlineVariant : Colors.white.withValues(alpha: 0.85)),
    boxShadow: [
      BoxShadow(
        color: Colors.black.withValues(alpha: dark ? 0.28 : 0.06),
        blurRadius: 18,
        offset: const Offset(0, 6),
      ),
    ],
  );
}
