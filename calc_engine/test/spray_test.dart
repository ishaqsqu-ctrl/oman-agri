import 'package:calc_engine/calc_engine.dart';
import 'package:test/test.dart';

const label = PesticideLabel(dose: 1.5, basis: DoseBasis.perLitre, phiDays: 14, reiHours: 24, rainFreeHours: 4, moaGroup: '4A');

void main() {
  test('palms: 10 L per palm × 50 palms, 1.5 ml/L, 16 L knapsack, 100 ml bottles', () {
    final r = spray(const SprayRequest(label: label, tankLitres: 16, litresPerTree: 10, trees: 50, packSize: 100));
    expect(r.sprayLitres, 500);
    expect(r.productAmount, 750);
    expect(r.tanks, 32); // ⌈500 / 16⌉
    expect(r.productPerTank, closeTo(24, 1e-9)); // 16 L × 1.5 ml
    expect(r.packs, 8); // ⌈750 / 100⌉
  });

  test('field: 400 L/ha on 2500 m², dose per hectare 1 L/ha', () {
    final r = spray(const SprayRequest(
        label: PesticideLabel(dose: 1000, basis: DoseBasis.perHectare, phiDays: 7), tankLitres: 200, litresPerHa: 400, areaM2: 2500));
    expect(r.sprayLitres, 100);
    expect(r.productAmount, 250);
    expect(r.tanks, 1);
    expect(r.productPerTank, closeTo(250, 1e-9)); // the job is less than a tank
  });

  test('pre-harvest interval, re-entry and the IRAC/FRAC rotation warning', () {
    expect(firstHarvestDay(DateTime(2026, 12, 25), 14), DateTime(2027, 1, 8));
    expect(phiConflict(DateTime(2026, 12, 25), 14, DateTime(2027, 1, 5)), isTrue);
    expect(phiConflict(DateTime(2026, 12, 25), 14, DateTime(2027, 1, 8)), isFalse);
    expect(reEntryAt(DateTime(2026, 12, 25, 6), 24), DateTime(2026, 12, 26, 6));
    expect(sameModeAsLast('4A', ['3A', '4A']), isTrue);
    expect(sameModeAsLast('4A', ['4A', '3A']), isFalse);
    expect(sameModeAsLast(null, ['4A']), isFalse);
  });

  test('spray window: calm-not-still, cool, dry hours; label rain-free time respected', () {
    SprayHour h(int hour, double wind, double t, [double rain = 0]) =>
        SprayHour(time: DateTime(2026, 12, 13, hour), windKmh: wind, tempC: t, rainMm: rain);
    final hours = [
      h(4, 1, 20), // too still
      h(5, 8, 21), h(6, 8, 22), h(7, 10, 24), // good
      h(8, 18, 26), // too windy
      h(9, 9, 31), // too hot
      h(10, 9, 28), h(11, 9, 29), // good, but rain follows
      h(12, 9, 29, 2),
    ];
    final w = sprayWindows(hours, rainFreeHours: 1);
    expect(w, hasLength(1));
    expect(w.single.from, DateTime(2026, 12, 13, 5));
    expect(w.single.to, DateTime(2026, 12, 13, 8));
    expect(sprayWindows(hours), hasLength(2)); // without the label's rain-free time
  });

  test('refuses impossible inputs', () {
    expect(() => spray(const SprayRequest(label: label, tankLitres: 16)), throwsA(isA<CalcInputError>()));
    expect(() => spray(const SprayRequest(label: PesticideLabel(dose: 0, basis: DoseBasis.perLitre, phiDays: 1), tankLitres: 16, litresPerTree: 1, trees: 1)),
        throwsA(isA<CalcInputError>()));
  });
}
