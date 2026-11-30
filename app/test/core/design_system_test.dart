import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oman_agri/core/theme.dart';

/// WCAG relative luminance and contrast ratio.
double _lum(Color c) {
  double ch(double v) => v <= 0.03928 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
  return 0.2126 * ch(c.r) + 0.7152 * ch(c.g) + 0.0722 * ch(c.b);
}

double contrast(Color a, Color b) {
  final la = _lum(a), lb = _lum(b);
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

void main() {
  for (final brightness in Brightness.values) {
    final theme = buildTheme(brightness: brightness);
    final s = theme.colorScheme;
    final t = theme.textTheme;
    final name = brightness.name;

    group('$name theme (SPEC §3)', () {
      test('body text is at least 16 px; secondary text 13-14 px', () {
        for (final style in [t.bodyMedium, t.bodyLarge, t.titleSmall, t.titleMedium, t.titleLarge, t.labelLarge]) {
          expect(style!.fontSize, greaterThanOrEqualTo(16));
        }
        for (final style in [t.bodySmall, t.labelMedium, t.labelSmall]) {
          expect(style!.fontSize, inInclusiveRange(13, 14));
        }
      });

      test('the body font is IBM Plex Sans Arabic and Arabic is never letter-spaced', () {
        expect(t.bodyMedium!.fontFamily, bodyFont);
        expect(bodyFont, 'IBMPlexSansArabic');
        expect(t.bodyMedium!.letterSpacing, 0);
      });

      test('every button and icon button is at least 48 px', () {
        Size? min(ButtonStyle? st) => st?.minimumSize?.resolve({});
        expect(min(theme.filledButtonTheme.style)!.height, greaterThanOrEqualTo(48));
        expect(min(theme.outlinedButtonTheme.style)!.height, greaterThanOrEqualTo(48));
        expect(min(theme.textButtonTheme.style)!.height, greaterThanOrEqualTo(48));
        expect(min(theme.iconButtonTheme.style)!.height, greaterThanOrEqualTo(48));
        expect(min(theme.segmentedButtonTheme.style)!.height, greaterThanOrEqualTo(48));
        expect(theme.materialTapTargetSize, MaterialTapTargetSize.padded);
      });

      test('every text colour reaches 4.5:1 on the page and on cards', () {
        final grounds = {'page': theme.scaffoldBackgroundColor, 'card': s.surface};
        final inks = {
          'text': s.onSurface,
          'secondary text': s.outline,
          'palm green': s.primary,
          'falaj turquoise': s.secondary,
          'sarooj': s.tertiary,
          'warning red': s.error,
          'heat': theme.extension<DataColors>()!.heat,
        };
        for (final g in grounds.entries) {
          for (final i in inks.entries) {
            expect(contrast(i.value, g.value), greaterThanOrEqualTo(4.5),
                reason: '${i.key} on ${g.key}: ${contrast(i.value, g.value).toStringAsFixed(2)}');
          }
        }
        expect(contrast(s.onPrimary, s.primary), greaterThanOrEqualTo(4.5), reason: 'button text');
      });
    });
  }

  test('palette roles match SPEC §3', () {
    final light = buildTheme().colorScheme;
    expect(light.primary, Palette.palmGreen);
    expect(buildTheme().scaffoldBackgroundColor, Palette.sand);
    expect(light.secondary, Palette.falajText);
    expect(light.error, Palette.alert);
  });
}

