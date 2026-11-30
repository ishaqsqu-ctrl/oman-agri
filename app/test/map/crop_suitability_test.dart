import 'dart:convert';
import 'dart:io';

import 'package:calc_engine/calc_engine.dart' show SuitClass, SuitFactor;
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:oman_agri/features/crops/data/models.dart';
import 'package:oman_agri/features/map/crop_suitability.dart';
import 'package:oman_agri/features/map/suitability.dart' show EnvCell;
import 'package:oman_agri/l10n/app_localizations_ar.dart';
import 'package:oman_agri/l10n/app_localizations_en.dart';

// Crops exactly as the app ships them.
final _crops = {
  for (final c in (jsonDecode(File('assets/seed/knowledge.json').readAsStringSync())['crops'] as List))
    (c as Map<String, dynamic>)['id'] as String: Crop.fromJson(c)
};

// A coastal plain like the Batinah: mild winter, very hot summer.
const _tavg = [20.0, 21.0, 24.0, 28.0, 32.0, 34.0, 34.0, 33.0, 31.0, 28.0, 24.0, 21.0];
EnvCell coast({int elev = 20, double? ec, double? ph, double? sand, double? clay}) => EnvCell(
      col: 0, row: 0, elev: elev, tavg: _tavg,
      tmin: [for (final t in _tavg) t - 5], tmax: [for (final t in _tavg) t + 6],
      ec: ec, ph: ph, sand: sand, clay: clay,
    );

// A cool highland like the Jebel Akhdar plateau (~2000 m).
const _hAvg = [11.0, 12.0, 15.0, 19.0, 23.0, 25.0, 25.0, 24.0, 22.0, 19.0, 15.0, 12.0];
EnvCell highland() => EnvCell(
    col: 0, row: 0, elev: 1950, tavg: _hAvg, tmin: [for (final t in _hAvg) t - 5], tmax: [for (final t in _hAvg) t + 6]);

void main() {
  final ar = AppLocalizationsAr(), en = AppLocalizationsEn();
  setUpAll(() async {
    await initializeDateFormatting('ar');
    await initializeDateFormatting('en');
  });

  test('the seed flags strawberry and thyme for a field trial, not tomato', () {
    expect(_crops['strawberry']!.needsFieldTrial, isTrue);
    expect(_crops['thyme']!.needsFieldTrial, isTrue);
    expect(_crops['tomato']!.needsFieldTrial, isFalse);
    expect(assessCrop(_crops['strawberry']!, highland())!.needsFieldTrial, isTrue);
  });

  test('tomato on the coast: planting months and why the season ends, in Arabic', () {
    final r = assessCrop(_crops['tomato']!, coast())!;
    expect(r.klass, SuitClass.s1);
    expect(classLabel(ar, r.klass), 'ملائم جداً');
    expect(explainSuitability(ar, r, 'الطماطم', 'ar'),
        'زراعة الطماطم ملائمة من أكتوبر إلى فبراير فقط، لأن حرارة مايو هنا (38°) تتجاوز حد المحصول (35°).');
    expect(explainSuitability(en, r, 'Tomato', 'en'),
        "Tomato suits this place from October to February only, because the heat of May here (38°) passes the crop's limit (35°).");
  });

  test('strawberry needs six months under 28°: never on the hot coast', () {
    final r = assessCrop(_crops['strawberry']!, coast())!;
    expect(r.klass, SuitClass.n);
    expect(explainSuitability(ar, r, 'الفراولة', 'ar'), startsWith('زراعة الفراولة غير ملائمة هنا في أي موعد، لأن حرارة'));
  });

  test('salty soil turns a good season into conditional, and says so', () {
    final r = assessCrop(_crops['tomato']!, coast(ec: 6))!; // yield 65 %
    expect(r.klass, SuitClass.s3);
    expect(explainSuitability(ar, r, 'الطماطم', 'ar'), contains('ملائمة بشروط من أكتوبر إلى فبراير'));
    expect(explainSuitability(ar, r, 'الطماطم', 'ar'), contains('ملوحة التربة أو الماء'));
  });

  test('missing soil data is listed, not guessed', () {
    final r = assessCrop(_crops['tomato']!, coast())!;
    expect(r.unknown, containsAll([SuitFactor.salinity, SuitFactor.ph, SuitFactor.texture]));
    final soiled = assessCrop(_crops['tomato']!, coast(ec: 1, ph: 7.2, sand: 70, clay: 10))!;
    expect(soiled.unknown, isEmpty);
  });

  test('periods wrap the year and join several seasons', () {
    expect(periodText(ar, [11, 12, 1, 2, 3], 'ar'), 'من نوفمبر إلى مارس');
    expect(periodText(ar, [3, 9], 'ar'), 'في مارس وفي سبتمبر');
    expect(periodText(ar, [for (var m = 1; m <= 12; m++) m], 'ar'), 'طوال السنة');
  });
}
