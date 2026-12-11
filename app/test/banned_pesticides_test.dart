import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:oman_agri/features/crops/data/models.dart';

// The snapshot as the app ships it: Ministerial Decision 160/2023, List A.
final _snap = KnowledgeSnapshot.fromJson(
    jsonDecode(File('assets/seed/knowledge.json').readAsStringSync()) as Map<String, dynamic>);

void main() {
  test('the shipped data carries all 288 prohibited pesticides', () {
    expect(_snap.bannedPesticides, hasLength(288));
  });

  test('a prohibited active ingredient is caught by name, spelling or CAS number', () {
    expect(_snap.bannedMatch('Acephate'), isNotNull);
    expect(_snap.bannedMatch('  acephate '), isNotNull);
    expect(_snap.bannedMatch('30560-19-1'), isNotNull); // acephate's CAS number
    expect(_snap.bannedMatch('Zineb')!.useAr, 'مبيد فطري');
    // A name given in brackets in the decision counts too.
    expect(_snap.bannedMatch('Acifluorfen-sodium'), isNotNull);
  });

  test('anything not on the list is allowed (owner decision, 11 Dec 2026)', () {
    expect(_snap.bannedMatch('Abamectin'), isNull);
    expect(_snap.bannedMatch(''), isNull);
  });
}
