/// Units the engine works in, and conversions to what a farmer reads.

/// Thrown when an input is outside what is physically sensible. The message
/// says which input and why, so the interface can show it as it is.
class CalcInputError implements Exception {
  CalcInputError(this.field, this.message);
  final String field;
  final String message;

  @override
  String toString() => 'CalcInputError($field): $message';
}

/// Litres of water for a depth over an area.
///
/// 1 mm of water spread over 1 m² is exactly 1 litre
/// (1 m² × 0.001 m = 0.001 m³ = 1 L); FAO Irrigation and Drainage Paper 56
/// expresses crop water use as a depth in mm, so this is the step that turns
/// it into litres (SPEC §6, step 7).
double litresFromDepth({required double depthMm, required double areaM2}) {
  if (depthMm.isNaN || depthMm < 0) {
    throw CalcInputError('depthMm', 'water depth must be zero or more, got $depthMm');
  }
  if (areaM2.isNaN || areaM2 <= 0) {
    throw CalcInputError('areaM2', 'area must be more than zero, got $areaM2');
  }
  return depthMm * areaM2;
}

/// Area units a farmer may type. The feddan's size in Oman is still to be
/// confirmed by the owner (CLAUDE.md, "values to confirm later"), so it is a
/// setting passed in, never a constant here.
enum AreaUnit { squareMetre, hectare, feddan }

/// Converts an area to square metres. [feddanM2] must be given for feddans.
double toSquareMetres(double value, AreaUnit unit, {double? feddanM2}) {
  if (value.isNaN || value < 0) {
    throw CalcInputError('area', 'area must be zero or more, got $value');
  }
  switch (unit) {
    case AreaUnit.squareMetre:
      return value;
    case AreaUnit.hectare:
      return value * 10000;
    case AreaUnit.feddan:
      if (feddanM2 == null || feddanM2 <= 0) {
        throw CalcInputError('feddanM2', 'the feddan area in m² is a setting that has not been set');
      }
      return value * feddanM2;
  }
}
