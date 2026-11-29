import 'package:flutter/material.dart';

/// «المدرجات والفلج»: the palette of a Jabal Akhdar terrace farm.
/// Cool limestone ground, deep terrace green for structure, falaj turquoise
/// reserved for water, sarooj (the burnt-clay mortar of falaj walls) for heat,
/// pomegranate red for challenges. Each crop still brings its own tint.
abstract final class Palette {
  static const stone = Color(0xFFEDF0EA);
  static const stoneDeep = Color(0xFFE1E6DE);
  static const terrace = Color(0xFF0E3A2F);
  static const terraceMid = Color(0xFF2F6B4F);
  static const terraceSoft = Color(0xFFD6E5DA);
  static const falaj = Color(0xFF168A88);
  static const falajSoft = Color(0xFFD3ECEA);
  static const sarooj = Color(0xFFB8894A);
  static const saroojSoft = Color(0xFFF3E6D1);
  static const pomegranate = Color(0xFFA83240);
  static const ink = Color(0xFF12231C);
  static const line = Color(0xFFD3DAD1);

  static const darkBg = Color(0xFF0C1714);
  static const darkSurface = Color(0xFF13211C);
  static const darkRaised = Color(0xFF1A2B25);
  static const darkTerrace = Color(0xFF8FD1B0);
  static const darkFalaj = Color(0xFF5CC6C2);
  static const darkSarooj = Color(0xFFD9AE6E);
  static const darkPomegranate = Color(0xFFE07A82);
  static const darkLine = Color(0xFF2A3B34);

  // Kept names for older call sites.
  static const palm = terrace;
  static const palmSoft = terraceSoft;
  static const limestone = stone;
  static const dates = sarooj;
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

TextStyle _t(double size, double weight, {double height = 1.5, double spacing = 0}) => TextStyle(
    fontFamily: bodyFont, fontSize: size, height: height, fontWeight: _w(weight), letterSpacing: spacing);

ThemeData buildTheme({Brightness brightness = Brightness.light}) {
  final dark = brightness == Brightness.dark;
  final scheme = dark
      ? const ColorScheme.dark(
          primary: Palette.darkTerrace,
          onPrimary: Palette.darkBg,
          primaryContainer: Color(0xFF1F4537),
          onPrimaryContainer: Color(0xFFD5EEE0),
          secondary: Palette.darkFalaj,
          onSecondary: Palette.darkBg,
          secondaryContainer: Color(0xFF123D3B),
          onSecondaryContainer: Color(0xFFCDEDEB),
          tertiary: Palette.darkSarooj,
          tertiaryContainer: Color(0xFF45331A),
          onTertiaryContainer: Color(0xFFF3E1C4),
          error: Palette.darkPomegranate,
          surface: Palette.darkSurface,
          onSurface: Color(0xFFE3ECE6),
          surfaceContainerLowest: Palette.darkBg,
          surfaceContainerLow: Color(0xFF111D19),
          surfaceContainer: Palette.darkRaised,
          surfaceContainerHigh: Color(0xFF203330),
          surfaceContainerHighest: Color(0xFF253A33),
          outline: Color(0xFF6E8279),
          outlineVariant: Palette.darkLine,
        )
      : const ColorScheme.light(
          primary: Palette.terrace,
          onPrimary: Colors.white,
          primaryContainer: Palette.terraceSoft,
          onPrimaryContainer: Palette.ink,
          secondary: Palette.falaj,
          onSecondary: Colors.white,
          secondaryContainer: Palette.falajSoft,
          onSecondaryContainer: Color(0xFF07332F),
          tertiary: Palette.sarooj,
          tertiaryContainer: Palette.saroojSoft,
          onTertiaryContainer: Color(0xFF3B2809),
          error: Palette.pomegranate,
          surface: Colors.white,
          onSurface: Palette.ink,
          surfaceContainerLowest: Colors.white,
          surfaceContainerLow: Color(0xFFF5F7F3),
          surfaceContainer: Color(0xFFF0F3EE),
          surfaceContainerHigh: Palette.stoneDeep,
          surfaceContainerHighest: Color(0xFFDCE2D9),
          outline: Color(0xFF7D8C83),
          outlineVariant: Palette.line,
        );
  final ink = scheme.onSurface;
  final text = TextTheme(
    displayLarge: _d(40, 700, height: 1.15),
    displayMedium: _d(34, 700, height: 1.15),
    displaySmall: _d(30, 650, height: 1.2),
    headlineMedium: _d(26, 650),
    headlineSmall: _t(21, 700, height: 1.35),
    titleLarge: _t(18, 700, height: 1.4),
    titleMedium: _t(16, 600, height: 1.4),
    titleSmall: _t(14, 600, height: 1.4),
    labelLarge: _t(14, 600, height: 1.35),
    labelMedium: _t(12.5, 600, height: 1.35),
    labelSmall: _t(11.5, 500, height: 1.35),
    bodyLarge: _t(16.5, 400, height: 1.65),
    bodyMedium: _t(15, 400, height: 1.6),
    bodySmall: _t(13, 400, height: 1.55),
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
              alert: Palette.darkPomegranate)
          : const DataColors(water: Palette.falaj, waterSoft: Palette.falajSoft, heat: Palette.sarooj),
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
      labelStyle: _t(13.5, 600).copyWith(color: ink),
      secondaryLabelStyle: _t(13.5, 600).copyWith(color: scheme.onPrimary),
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
        minimumSize: const Size(64, 50),
        textStyle: _t(15, 600),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(64, 48),
        textStyle: _t(14.5, 600),
        side: hairline,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    ),
    textButtonTheme: TextButtonThemeData(style: TextButton.styleFrom(textStyle: _t(14.5, 600))),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: scheme.primary,
      foregroundColor: scheme.onPrimary,
      elevation: 2,
      highlightElevation: 4,
      extendedTextStyle: _t(15, 600),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: SegmentedButton.styleFrom(
        textStyle: _t(13.5, 600),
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
      hintStyle: _t(15, 400).copyWith(color: scheme.outline),
    ),
    listTileTheme: ListTileThemeData(
      titleTextStyle: _t(15.5, 600).copyWith(color: ink),
      subtitleTextStyle: _t(13, 400).copyWith(color: scheme.outline),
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
      contentTextStyle: _t(15, 400).copyWith(color: ink),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: dark ? Palette.darkRaised : Palette.terrace,
      contentTextStyle: _t(14.5, 500).copyWith(color: dark ? scheme.onSurface : Colors.white),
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
