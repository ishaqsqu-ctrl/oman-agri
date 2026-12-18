import 'package:calc_engine/calc_engine.dart' show Confidence, PlannedIrrigation;
import 'package:flutter_test/flutter_test.dart';
import 'package:oman_agri/features/farm/journey/irrigation_schedule.dart';
import 'package:oman_agri/features/farm/spray/spray_record.dart';
import 'package:oman_agri/features/farm/today_stats.dart';
import 'package:oman_agri/features/store/store_repository.dart' show LabelInfo;

SprayRecord _spray(String id, DateTime on, {DateTime? done}) => SprayRecord(
  id: id,
  farmId: 'f1',
  pest: 'p',
  productName: 'x',
  label: LabelInfo(activeIngredient: 'a', dose: 1, perHectare: false, phiDays: 7, packSize: 1, packUnit: 'ml'),
  tankLitres: 16,
  plannedOn: on,
  doneAt: done,
);

PlannedIrrigation _irr(DateTime d, double l) => PlannedIrrigation(
  date: d,
  coversDays: 1,
  litres: l,
  minutes: null,
  splitInTwo: false,
  confidence: Confidence.values.first,
  steps: const [],
);

void main() {
  final today = DateTime(2026, 12, 18, 15, 30);

  group('daysToNextSpray', () {
    test('nothing pending gives null', () {
      expect(daysToNextSpray(const [], today), isNull);
      expect(daysToNextSpray([_spray('a', DateTime(2026, 12, 20), done: today)], today), isNull);
    });
    test('the nearest pending one, counted in calendar days', () {
      expect(daysToNextSpray([_spray('a', DateTime(2026, 12, 25)), _spray('b', DateTime(2026, 12, 21))], today), 3);
    });
    test('an overdue spray counts as today', () {
      expect(daysToNextSpray([_spray('a', DateTime(2026, 12, 10)), _spray('b', DateTime(2026, 12, 21))], today), 0);
    });
  });

  group('litresToday', () {
    test('no plans gives null', () {
      expect(litresToday(const [NoCrop(), NoWaterData()], today), isNull);
    });
    test('sums only today\'s irrigations over the farms', () {
      final a = Planned([_irr(DateTime(2026, 12, 18), 120.4), _irr(DateTime(2026, 12, 19), 99)]);
      final b = Planned([_irr(DateTime(2026, 12, 18), 30)]);
      expect(litresToday([a, b, const NoCrop()], today), closeTo(150.4, 1e-9));
    });
    test('a plan with nothing today gives zero, not null', () {
      expect(
        litresToday([
          Planned([_irr(DateTime(2026, 12, 20), 50)]),
        ], today),
        0,
      );
    });
  });
}
