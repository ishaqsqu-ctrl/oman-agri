import 'package:calc_engine/calc_engine.dart';
import 'package:test/test.dart';

void main() {
  test('one point inside each of the 12 USDA classes', () {
    expect(usdaTexture(92, 5, 3), UsdaTexture.sand);
    expect(usdaTexture(82, 12, 6), UsdaTexture.loamySand);
    expect(usdaTexture(65, 25, 10), UsdaTexture.sandyLoam);
    expect(usdaTexture(40, 40, 20), UsdaTexture.loam);
    expect(usdaTexture(20, 65, 15), UsdaTexture.siltLoam);
    expect(usdaTexture(5, 88, 7), UsdaTexture.silt);
    expect(usdaTexture(60, 15, 25), UsdaTexture.sandyClayLoam);
    expect(usdaTexture(32, 34, 34), UsdaTexture.clayLoam);
    expect(usdaTexture(10, 56, 34), UsdaTexture.siltyClayLoam);
    expect(usdaTexture(50, 8, 42), UsdaTexture.sandyClay);
    expect(usdaTexture(5, 47, 48), UsdaTexture.siltyClay);
    expect(usdaTexture(20, 20, 60), UsdaTexture.clay);
  });

  test('irrigation groups and the sandy flag', () {
    expect(waterGroup(UsdaTexture.silt), SoilTexture.siltLoam);
    expect(waterGroup(UsdaTexture.siltyClay), SoilTexture.clay);
    expect(isSandy(UsdaTexture.loamySand), isTrue);
    expect(isSandy(UsdaTexture.loam), isFalse);
  });

  test('percentages that do not add up to about 100 are refused', () {
    expect(() => usdaTexture(70, 20, 20), throwsA(isA<CalcInputError>()));
    expect(usdaTexture(70, 20, 11).name, isNotEmpty); // 101: lab rounding accepted
    expect(() => usdaTexture(-1, 51, 50), throwsA(isA<CalcInputError>()));
  });
}
