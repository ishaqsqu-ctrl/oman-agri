// Kc climate correction in the app (research merge step 3): FAO-56 Table 12
// stage values are corrected for the day's wind and humidity by the calc
// engine (FAO-56 eq. 62/65); locally measured monthly values are not.
import 'dart:convert';
import 'dart:io';

import 'package:calc_engine/calc_engine.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oman_agri/features/crops/data/models.dart';
import 'package:oman_agri/features/farm/journey/first_irrigation.dart';
import 'package:oman_agri/features/weather/weather.dart';

final _snap = KnowledgeSnapshot.fromJson(
  jsonDecode(File('assets/seed/knowledge.json').readAsStringSync()) as Map<String, dynamic>,
);
Crop _crop(String id) => _snap.crops.firstWhere((c) => c.id == id);

final _planted = DateTime(2026, 10, 1);
// Tomato stages: 30 initial, 40 development, 40 mid, 25 late (FAO-56 Table 11).
final _midDay = DateTime(2026, 10, 1).add(const Duration(days: 85));
final _initialDay = DateTime(2026, 10, 10);

DayWeather _dry(DateTime d) => DayWeather(date: d, tmax: 34, tmin: 22, rhMin: 25, wind: 4, windHeightM: 10);

void main() {
  test('tomato mid-season: a dry, windy day raises Kc mid above Table 12 (1.15)', () {
    final r = kcOn(_crop('tomato'), _planted, _midDay, weather: _dry(_midDay))!;
    final u2 = windAt2m(4, 10);
    final expected = kcForClimate(kcTable: 1.15, u2: u2, rhMin: 25, heightM: 0.6).value;
    expect(r.kc, closeTo(expected, 1e-9));
    expect(r.kc, greaterThan(1.15));
    expect(r.steps.where((s) => s.id == 'kc_mid_climate'), hasLength(1));
    expect(r.steps.single.source, contains('FAO-56 eq. 62'));
    expect(r.steps.single.source, contains('needs review')); // heights are drafts
  });

  test('no wind or humidity in the forecast: Table 12 value as it is', () {
    final d = DayWeather(date: _midDay, tmax: 34, tmin: 22);
    final r = kcOn(_crop('tomato'), _planted, _midDay, weather: d)!;
    expect(r.kc, 1.15);
    expect(r.steps, isEmpty);
    expect(kcOn(_crop('tomato'), _planted, _midDay)!.kc, 1.15);
  });

  test('initial stage is not corrected', () {
    final r = kcOn(_crop('tomato'), _planted, _initialDay, weather: _dry(_initialDay))!;
    expect(r.kc, 0.60);
    expect(r.steps, isEmpty);
  });

  test('crops with locally measured monthly Kc are not corrected', () {
    final mango = _crop('mango');
    final d = DateTime(2026, 6, 15);
    final r = kcOn(mango, null, d, weather: _dry(d))!;
    expect(r.kc, mango.kcMonthly.firstWhere((m) => m.month == 6).kc);
    expect(r.steps, isEmpty);
  });

  test('wheat Kc end 0.25 stays (FAO-56: only above 0.45)', () {
    final wheat = _crop('wheat_omani');
    final total = wheat.stages.fold<int>(0, (a, s) => a + s.durationDays);
    final last = _planted.add(Duration(days: total - 1));
    final r = kcOn(wheat, _planted, last, weather: _dry(last))!;
    final end = wheat.stages[3].kc;
    expect(end, lessThanOrEqualTo(0.45));
    expect(r.kc, end); // last day of the season: Kc end, uncorrected
    expect(r.steps.map((s) => s.formula), contains('Kc end ≤ 0.45: no climate correction'));
  });
}
