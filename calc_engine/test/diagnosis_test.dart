import 'package:calc_engine/calc_engine.dart';
import 'package:test/test.dart';

const lib = {'dubas_bug', 'red_palm_weevil', 'black_scorch', 'date_mite'};
const ref = {'red_palm_weevil': 'ministry', 'black_scorch': 'engineer', 'dubas_bug': null, 'date_mite': null};

DiagnosisDecision d(List<DiagnosisCandidate> c, {bool auto = true}) =>
    decideDiagnosis(candidates: c, cropPests: lib, referralOf: ref, autoEnabled: auto);

void main() {
  test('confident, clear, no referral, gate open -> library card', () {
    final r = d([const DiagnosisCandidate('dubas_bug', 0.86), const DiagnosisCandidate('date_mite', 0.08)]);
    expect(r.route, DiagnosisRoute.libraryCard);
    expect(r.pestId, 'dubas_bug');
    expect(r.reasons, isEmpty);
  });

  test('exactly 70% passes, 69.9% does not', () {
    expect(d([const DiagnosisCandidate('dubas_bug', 0.70)]).route, DiagnosisRoute.libraryCard);
    final r = d([const DiagnosisCandidate('dubas_bug', 0.699)]);
    expect(r.route, DiagnosisRoute.referEngineer);
    expect(r.reasons, contains(DiagnosisReason.lowConfidence));
  });

  test('gate closed -> engineer even when confident, with hint', () {
    final r = d([const DiagnosisCandidate('dubas_bug', 0.95)], auto: false);
    expect(r.route, DiagnosisRoute.referEngineer);
    expect(r.reasons, {DiagnosisReason.validationPending});
    expect(r.pestId, 'dubas_bug');
  });

  test('quarantine pest plausible at second place -> ministry', () {
    final r = d([const DiagnosisCandidate('dubas_bug', 0.60), const DiagnosisCandidate('red_palm_weevil', 0.35)]);
    expect(r.route, DiagnosisRoute.referMinistry);
    expect(r.pestId, 'red_palm_weevil');
  });

  test('quarantine below floor does not escalate', () {
    final r = d([const DiagnosisCandidate('dubas_bug', 0.80), const DiagnosisCandidate('red_palm_weevil', 0.29)]);
    expect(r.route, DiagnosisRoute.libraryCard);
  });

  test('engineer-referral pest is never shown directly', () {
    final r = d([const DiagnosisCandidate('black_scorch', 0.97)]);
    expect(r.route, DiagnosisRoute.referEngineer);
    expect(r.reasons, contains(DiagnosisReason.needsConfirmation));
  });

  test('close top two -> ambiguous', () {
    final r = d([const DiagnosisCandidate('dubas_bug', 0.78), const DiagnosisCandidate('date_mite', 0.70)]);
    expect(r.route, DiagnosisRoute.referEngineer);
    expect(r.reasons, contains(DiagnosisReason.ambiguous));
  });

  test('pests outside the crop library are ignored; none left -> engineer', () {
    final r = d([const DiagnosisCandidate('tuta_absoluta', 0.99)]);
    expect(r.route, DiagnosisRoute.referEngineer);
    expect(r.reasons, containsAll([DiagnosisReason.noMatch, DiagnosisReason.outOfLibrary]));
    expect(r.pestId, isNull);
  });

  test('out-of-library noise does not block a clear answer', () {
    final r = d([const DiagnosisCandidate('tuta_absoluta', 0.99), const DiagnosisCandidate('dubas_bug', 0.90)]);
    expect(r.route, DiagnosisRoute.libraryCard);
    expect(r.pestId, 'dubas_bug');
  });

  test('NaN confidence is dropped', () {
    final r = d([const DiagnosisCandidate('dubas_bug', double.nan)]);
    expect(r.route, DiagnosisRoute.referEngineer);
    expect(r.reasons, contains(DiagnosisReason.noMatch));
  });

  test('empty candidates -> engineer', () {
    expect(d(const []).route, DiagnosisRoute.referEngineer);
  });
}
