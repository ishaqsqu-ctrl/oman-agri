/// Routing rule for photo diagnosis (CLAUDE.md rule 6, PLAN 3.2).
///
/// A vision model proposes candidates with confidences; this rule alone
/// decides what the farmer sees. It never names a pesticide: the best a
/// photo can do is open the library card of a confirmed-likely pest.
library;

enum DiagnosisRoute {
  /// Show the library card (signs, prevention). Still no pesticide.
  libraryCard,

  /// Send to an agricultural engineer before anything else.
  referEngineer,

  /// Report to the Ministry (quarantine or national-programme pest).
  referMinistry,
}

enum DiagnosisReason {
  /// No candidate belongs to this crop's closed library.
  noMatch,

  /// Some candidates were outside the crop's library and were ignored.
  outOfLibrary,

  /// Top confidence below the threshold (70%).
  lowConfidence,

  /// Top two candidates too close to tell apart.
  ambiguous,

  /// The likely pest needs a lab or an engineer (virus, bacterium...).
  needsConfirmation,

  /// A quarantine pest is plausible, even if it is not the top answer.
  quarantineSuspected,

  /// Automatic answers are switched off until accuracy is proven on
  /// engineer-confirmed Omani photos.
  validationPending,
}

class DiagnosisCandidate {
  const DiagnosisCandidate(this.pestId, this.confidence);
  final String pestId;

  /// 0..1 as reported by the model.
  final double confidence;
}

class DiagnosisDecision {
  const DiagnosisDecision(this.route, this.reasons, {this.pestId, this.confidence});
  final DiagnosisRoute route;
  final Set<DiagnosisReason> reasons;

  /// Most likely library pest, shown to the engineer as a hint.
  final String? pestId;
  final double? confidence;
}

/// Decides the route for a photo diagnosis.
///
/// [cropPests] is the closed library of the farm's crop. [referralOf] maps a
/// pest to 'engineer', 'ministry' or null. [autoEnabled] stays false until
/// the accuracy gate is passed (owner decision).
DiagnosisDecision decideDiagnosis({
  required List<DiagnosisCandidate> candidates,
  required Set<String> cropPests,
  required Map<String, String?> referralOf,
  bool autoEnabled = false,
  double threshold = 0.70,
  double minMargin = 0.15,
  double quarantineFloor = 0.30,
}) {
  final reasons = <DiagnosisReason>{};
  final inLib = [
    for (final c in candidates)
      if (cropPests.contains(c.pestId) && c.confidence.isFinite) c
  ]..sort((a, b) => b.confidence.compareTo(a.confidence));
  if (inLib.length < candidates.length) reasons.add(DiagnosisReason.outOfLibrary);
  if (inLib.isEmpty) {
    return DiagnosisDecision(DiagnosisRoute.referEngineer, reasons..add(DiagnosisReason.noMatch));
  }
  final top = inLib.first;

  // Quarantine first: a plausible quarantine pest outranks everything.
  final q = inLib.where((c) => referralOf[c.pestId] == 'ministry' && c.confidence >= quarantineFloor).firstOrNull;
  if (q != null) {
    return DiagnosisDecision(DiagnosisRoute.referMinistry, reasons..add(DiagnosisReason.quarantineSuspected),
        pestId: q.pestId, confidence: q.confidence);
  }

  if (top.confidence < threshold) reasons.add(DiagnosisReason.lowConfidence);
  if (inLib.length > 1 && top.confidence - inLib[1].confidence < minMargin) reasons.add(DiagnosisReason.ambiguous);
  if (referralOf[top.pestId] == 'engineer') reasons.add(DiagnosisReason.needsConfirmation);
  if (!autoEnabled) reasons.add(DiagnosisReason.validationPending);

  final blocking = reasons.difference({DiagnosisReason.outOfLibrary});
  return DiagnosisDecision(
      blocking.isEmpty ? DiagnosisRoute.libraryCard : DiagnosisRoute.referEngineer, reasons,
      pestId: top.pestId, confidence: top.confidence);
}
