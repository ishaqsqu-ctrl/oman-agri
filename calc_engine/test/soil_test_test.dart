import 'package:calc_engine/calc_engine.dart';
import 'package:test/test.dart';

void main() {
  test('pH classes follow CR-676 Table 1', () {
    expect(phClass(5.0), PhClass.stronglyAcid);
    expect(phClass(6.0), PhClass.moderatelyAcid);
    expect(phClass(6.5), PhClass.slightlyAcid);
    expect(phClass(7.0), PhClass.neutral);
    expect(phClass(7.3), PhClass.neutral);
    expect(phClass(7.6), PhClass.slightlyAlkaline);
    expect(phClass(8.2), PhClass.moderatelyAlkaline);
    expect(phClass(8.5), PhClass.moderatelyAlkaline);
    expect(phClass(8.9), PhClass.stronglyAlkaline);
    expect(() => phClass(15), throwsArgumentError);
  });

  test('pH against the crop range', () {
    expect(phFit(8.2, min: 5.5, max: 7.5), CropFit.above);
    expect(phFit(5.0, min: 5.5, max: 7.5), CropFit.below);
    expect(phFit(7.0, min: 5.5, max: 7.5), CropFit.within);
    expect(phFit(7.0), isNull);
  });

  test('lime and salinity bands', () {
    expect(limeLevel(0.5), LimeLevel.low);
    expect(limeLevel(1.5), LimeLevel.medium);
    expect(limeLevel(2.0), LimeLevel.medium);
    expect(limeLevel(25), LimeLevel.high);
    expect(soilSalinityClass(1.2), SalinityClass.veryLow);
    expect(soilSalinityClass(2.0), SalinityClass.low);
    expect(soilSalinityClass(3.5), SalinityClass.moderate);
    expect(soilSalinityClass(6), SalinityClass.high);
    expect(soilSalinityClass(12), SalinityClass.veryHigh);
  });

  test('Maas–Hoffman yield: date palm a=4, b=3.6; tomato a=2.5, b=9.9', () {
    expect(salinityYieldPct(ece: 3, threshold: 4, slope: 3.6), 100);
    expect(salinityYieldPct(ece: 8, threshold: 4, slope: 3.6), closeTo(85.6, 1e-9));
    expect(salinityYieldPct(ece: 7.5, threshold: 2.5, slope: 9.9), closeTo(50.5, 1e-9));
    expect(salinityYieldPct(ece: 30, threshold: 2.5, slope: 9.9), 0);
    expect(salinityYieldPct(ece: 6, threshold: 4), isNull);
  });

  test('organic matter by texture follows CR-676 Table 5', () {
    expect(organicMatterClass(0.7, UsdaTexture.loamySand), OmClass.low);
    expect(organicMatterClass(0.7, UsdaTexture.sandyLoam), OmClass.veryLow);
    expect(organicMatterClass(1.2, UsdaTexture.sandyLoam), OmClass.low);
    expect(organicMatterClass(2.2, UsdaTexture.loam), OmClass.medium);
    expect(organicMatterClass(4.5, UsdaTexture.loam), OmClass.veryHigh);
    expect(organicMatterClass(2.2, UsdaTexture.siltLoam), OmClass.low);
    expect(organicMatterClass(4.5, UsdaTexture.siltLoam), OmClass.high);
    expect(organicMatterClass(1.0, UsdaTexture.clay), OmClass.veryLow);
    expect(organicMatterClass(2.0, UsdaTexture.clayLoam), OmClass.low);
    expect(organicMatterClass(3.5, UsdaTexture.siltyClay), OmClass.high);
    expect(organicMatterClass(0.5, UsdaTexture.sand), OmClass.low);
    expect(organicMatterClass(3.0, UsdaTexture.sand), OmClass.veryHigh);
    expect(organicMatterClass(3.5, UsdaTexture.silt), OmClass.high);
    expect(organicMatterClass(1.0, UsdaTexture.sandyClayLoam), isNull);
  });
}
