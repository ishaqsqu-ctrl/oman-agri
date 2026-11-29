import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:oman_agri/features/calendar/durur.dart';

void main() {
  final all = [
    for (final p in (jsonDecode(File('assets/seed/durur.json').readAsStringSync()) as Map)['periods'] as List)
      Darr.fromJson(p as Map<String, dynamic>)
  ];

  test('the book has 36 darrs in each count', () {
    expect(all.where((d) => d.region == DururRegion.batinah).length, 36);
    expect(all.where((d) => d.region == DururRegion.interior).length, 36);
  });

  test('29 November: ninety of the sowing hundred on the coast, eighty inland', () {
    final b = darrOn(all, DururRegion.batinah, DateTime(2026, 11, 29))!;
    expect(b.current.nameAr, 'التسعين من مائة الزراعة');
    expect(b.start, DateTime(2026, 11, 22));
    expect(b.next.nameAr, 'المائة من مائة الزراعة');
    expect(b.nextStart, DateTime(2026, 12, 2));
    final i = darrOn(all, DururRegion.interior, DateTime(2026, 11, 29))!;
    expect(i.current.nameAr, 'الثمانين من مائة الزراعة');
    expect(i.start, DateTime(2026, 11, 25));
  });

  test('the count wraps across the new year and across the five days before Suhail', () {
    final jan = darrOn(all, DururRegion.batinah, DateTime(2027, 1, 1))!;
    expect(jan.current.nameAr, 'العشرين من مائة الصيف');
    expect(jan.start, DateTime(2026, 12, 22));
    final aug = darrOn(all, DururRegion.batinah, DateTime(2026, 8, 30))!;
    expect(aug.current.nameAr, 'الستين من ستين المساريح');
    expect(aug.nextStart, DateTime(2026, 9, 2));
  });

  test('regions follow the book', () {
    expect(dururRegionFor('ar_rustaq', 'batinah_south'), DururRegion.interior);
    expect(dururRegionFor('barka', 'batinah_south'), DururRegion.batinah);
    expect(dururRegionFor('nizwa', 'dakhiliyah'), DururRegion.interior);
    expect(dururRegionFor('salalah', 'dhofar'), isNull);
  });
}
