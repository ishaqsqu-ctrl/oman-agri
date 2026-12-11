import 'package:calc_engine/calc_engine.dart';
import 'package:test/test.dart';

void main() {
  group('litresFromDepth', () {
    test('1 mm on 1 m² is 1 litre', () {
      expect(litresFromDepth(depthMm: 1, areaM2: 1), 1);
    });

    test('SPEC §6 example: 7.5 mm on a 64 m² palm is 480 litres', () {
      expect(litresFromDepth(depthMm: 7.5, areaM2: 64), closeTo(480, 1e-9));
    });

    test('rejects negative depth and zero area with the field named', () {
      expect(() => litresFromDepth(depthMm: -1, areaM2: 1),
          throwsA(isA<CalcInputError>().having((e) => e.field, 'field', 'depthMm')));
      expect(() => litresFromDepth(depthMm: 1, areaM2: 0),
          throwsA(isA<CalcInputError>().having((e) => e.field, 'field', 'areaM2')));
    });
  });

  group('toSquareMetres', () {
    test('hectare is 10 000 m²', () {
      expect(toSquareMetres(1.5, AreaUnit.hectare), 15000);
    });

    test('the Omani feddan is 4200 m² (Ministerial Decision 84/2020) both ways', () {
      expect(omaniFeddanM2, 4200);
      expect(toSquareMetres(2, AreaUnit.feddan), 8400);
      expect(fromSquareMetres(2100, AreaUnit.feddan), 0.5);
      expect(fromSquareMetres(25000, AreaUnit.hectare), 2.5);
      expect(() => toSquareMetres(1, AreaUnit.feddan, feddanM2: null),
          throwsA(isA<CalcInputError>().having((e) => e.field, 'field', 'feddanM2')));
      expect(() => fromSquareMetres(-1, AreaUnit.feddan), throwsA(isA<CalcInputError>()));
    });
  });
}
