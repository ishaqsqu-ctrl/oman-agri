import 'package:calc_engine/calc_engine.dart';
import 'package:test/test.dart';

IrrigationResult need(double grossMm, {int interval = 1, Confidence c = Confidence.medium, bool sandy = false}) =>
    IrrigationResult(
      etcMm: grossMm,
      effectiveRainMm: 0,
      leaching: 0,
      efficiency: 1,
      netMm: grossMm,
      grossMm: grossMm,
      intervalDays: interval,
      splitInTwo: sandy,
      steps: const [],
      confidence: c,
    );

List<DailyNeed> days(List<IrrigationResult> rs) =>
    [for (var i = 0; i < rs.length; i++) DailyNeed(DateTime(2026, 12, 1 + i), rs[i])];

void main() {
  test('drip: one irrigation a day, litres = mm × m²; minutes from the system flow', () {
    final p = planIrrigations(days([need(4), need(5), need(3)]), areaM2: 1000, systemFlowLph: 2000);
    expect(p.map((x) => x.litres), [4000, 5000, 3000]);
    expect(p.first.minutes, 120); // 4000 L at 2000 L/h
    expect(p.first.steps.last.id, 'plot_minutes');
  });

  test('basins every 3 days: each irrigation carries the next three days of use', () {
    final p = planIrrigations(
        days([need(4, interval: 3), need(5, interval: 3), need(6, interval: 3), need(4, interval: 3), need(4, interval: 3)]),
        areaM2: 100);
    expect(p.map((x) => x.date.day), [1, 4]);
    expect(p.map((x) => x.coversDays), [3, 2]); // the last one stops at the plan's end
    expect(p.map((x) => x.litres), [1500, 800]);
    expect(p.first.minutes, isNull);
  });

  test('the weakest day sets the confidence; sandy soil is carried through', () {
    final p = planIrrigations(days([need(4, interval: 2, sandy: true), need(4, interval: 2, c: Confidence.estimate)]),
        areaM2: 10);
    expect(p.single.confidence, Confidence.estimate);
    expect(p.single.splitInTwo, isTrue);
  });

  test('refuses impossible inputs', () {
    expect(() => planIrrigations(days([need(1)]), areaM2: 0), throwsA(isA<CalcInputError>()));
    expect(() => planIrrigations(days([need(1)]), areaM2: 10, systemFlowLph: -5), throwsA(isA<CalcInputError>()));
    final gap = [DailyNeed(DateTime(2026, 12, 1), need(1)), DailyNeed(DateTime(2026, 12, 3), need(1))];
    expect(() => planIrrigations(gap, areaM2: 10), throwsA(isA<CalcInputError>()));
    expect(planIrrigations(const [], areaM2: 10), isEmpty);
  });
}
