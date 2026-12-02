/// The irrigation schedule for a plot: daily needs grouped into irrigations
/// (SPEC §6: "جدول الري للموسم").
library;

import 'trace.dart';
import 'units.dart';
import 'water.dart';

/// One day's computed need.
class DailyNeed {
  const DailyNeed(this.date, this.result);
  final DateTime date;
  final IrrigationResult result;
}

/// One irrigation the farmer will give.
class PlannedIrrigation {
  const PlannedIrrigation({
    required this.date,
    required this.coversDays,
    required this.litres,
    required this.minutes,
    required this.splitInTwo,
    required this.confidence,
    required this.steps,
  });
  final DateTime date;

  /// Days of crop water use this irrigation supplies (1 for drip).
  final int coversDays;

  /// Water for the whole plot, litres: Σ IRgross (mm) × area (m²).
  final double litres;

  /// Pump time at the system's flow; null until the flow is known.
  final double? minutes;
  final bool splitInTwo;
  final Confidence confidence;
  final List<CalcStep> steps;
}

/// Groups [days] (consecutive, oldest first) into irrigations: each one falls
/// on the first day not yet covered and supplies that day's interval of days
/// (RAW / ETc for surface methods, 1 for drip and bubblers). Minutes need the
/// system's total flow [systemFlowLph] (litres per hour).
List<PlannedIrrigation> planIrrigations(List<DailyNeed> days, {required double areaM2, double? systemFlowLph}) {
  if (areaM2 <= 0 || areaM2 > 50e6) throw CalcInputError('areaM2', 'area $areaM2 m² is not plausible');
  if (systemFlowLph != null && (systemFlowLph <= 0 || systemFlowLph > 5e6)) {
    throw CalcInputError('systemFlowLph', 'flow $systemFlowLph L/h is not plausible');
  }
  for (var i = 1; i < days.length; i++) {
    if (days[i].date.difference(days[i - 1].date).inHours.abs() > 25 || !days[i].date.isAfter(days[i - 1].date)) {
      throw CalcInputError('days', 'days must be consecutive and in order');
    }
  }
  final out = <PlannedIrrigation>[];
  var i = 0;
  while (i < days.length) {
    final first = days[i].result;
    final k = first.intervalDays.clamp(1, days.length - i);
    var mm = 0.0;
    final conf = <Confidence>[];
    for (var j = i; j < i + k; j++) {
      mm += days[j].result.grossMm;
      conf.add(days[j].result.confidence);
    }
    final litres = litresFromDepth(depthMm: mm, areaM2: areaM2);
    final minutes = systemFlowLph == null ? null : litres / systemFlowLph * 60;
    out.add(PlannedIrrigation(
      date: days[i].date,
      coversDays: k,
      litres: litres,
      minutes: minutes,
      splitInTwo: first.splitInTwo,
      confidence: Confidence.weakest(conf),
      steps: [
        ...first.steps,
        CalcStep(
            id: 'plot_litres',
            formula: 'V = Σ IRgross (${k == 1 ? '1 day' : '$k days'}) × A,  A = ${areaM2.toStringAsFixed(0)} m²',
            value: litres,
            unit: 'L',
            source: 'SPEC §6 step 7'),
        if (minutes != null)
          CalcStep(
              id: 'plot_minutes',
              formula: 't = V / Q,  Q = ${systemFlowLph!.toStringAsFixed(0)} L/h',
              value: minutes,
              unit: 'min',
              source: 'SPEC §6 step 7'),
      ],
    ));
    i += k;
  }
  return out;
}
