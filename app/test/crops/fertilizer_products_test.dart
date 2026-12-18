import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:oman_agri/features/crops/data/models.dart';

/// Fertilizer grades merged from the research package (step 5): each value
/// comes from FAO Bulletin 16 with its page, and stays a draft until review.
void main() {
  final s = KnowledgeSnapshot.fromJson(
      jsonDecode(File('assets/seed/knowledge.json').readAsStringSync()) as Map<String, dynamic>);
  FertilizerProductInfo p(String id) => s.fertilizerProducts.singleWhere((f) => f.id == id);

  test('soluble fertigation grades carry their N-P-K', () {
    expect([p('map_12_61').n, p('map_12_61').p2o5, p('map_12_61').k2o], [12, 61, 0]);
    expect([p('mkp').n, p('mkp').p2o5, p('mkp').k2o], [0, 52, 34]);
  });

  test('secondary nutrients and iron are read', () {
    expect([p('magnesium_sulphate').mg, p('magnesium_sulphate').s], [10, 13]);
    expect([p('gypsum').ca, p('gypsum').s], [23, 13]);
    expect(p('elemental_sulphur').s, 85);
    expect(p('fe_eddha').fe, 6);
    expect([p('ssp').ca, p('ssp').s], [18, 12]);
  });

  test('the plan\'s default products are unchanged', () {
    for (final id in ['urea', 'map', 'dap', 'potassium_nitrate', 'sop']) {
      expect(s.fertilizerProducts.where((f) => f.id == id), hasLength(1));
    }
  });
}
