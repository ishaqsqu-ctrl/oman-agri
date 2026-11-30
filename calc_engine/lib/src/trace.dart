/// How much the inputs behind a number can be trusted (SPEC §2): from the
/// map and defaults only, from a description or forecast, or from
/// measurements.
enum Confidence {
  estimate,
  medium,
  precise;

  /// A result is only as good as its weakest input.
  static Confidence weakest(Iterable<Confidence> all) =>
      all.fold(Confidence.precise, (a, b) => a.index <= b.index ? a : b);
}

/// One line of "How was this calculated?": what was computed, from which
/// formula and source, with the value it gave.
class CalcStep {
  const CalcStep({
    required this.id,
    required this.formula,
    required this.value,
    required this.unit,
    required this.source,
  });

  /// Stable key; the app translates it into the farmer's language.
  final String id;
  final String formula;
  final double value;
  final String unit;

  /// Publication and equation or table, e.g. "FAO-56 eq. 6".
  final String source;

  @override
  String toString() => '$id = ${value.toStringAsFixed(3)} $unit  [$formula; $source]';
}

/// A value together with the steps that produced it.
class Traced {
  const Traced(this.value, this.steps, this.confidence);
  final double value;
  final List<CalcStep> steps;
  final Confidence confidence;
}
