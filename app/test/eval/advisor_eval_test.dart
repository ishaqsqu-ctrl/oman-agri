// PLAN 3.3: the advisor's 50-question evaluation (tools/eval/advisor_questions.csv).
//
// The first group always runs and checks the question file itself.
// The live run calls the Anthropic API with the same instructions, tools and
// settings as the server function, runs the real phone tools, scores every
// answer and writes tools/eval/advisor_eval_results.csv. It costs money, so it
// runs only when asked:
//
//   ADVISOR_EVAL=1 ANTHROPIC_API_KEY=... flutter test test/eval/advisor_eval_test.dart
//
// The key is read from the environment only; never write it in a file.

import 'dart:convert';
import 'dart:io';

import 'package:calc_engine/calc_engine.dart' show IrrigationMethod, LatLon;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:oman_agri/core/locale_controller.dart';
import 'package:oman_agri/features/advisor/advisor_chat.dart';
import 'package:oman_agri/features/advisor/advisor_tools.dart';
import 'package:oman_agri/features/crops/data/knowledge_repository.dart';
import 'package:oman_agri/features/crops/data/models.dart';
import 'package:oman_agri/features/farm/farm_screen.dart' show todayProvider;
import 'package:oman_agri/features/farm/journey/farm_record.dart';
import 'package:oman_agri/features/map/map_data.dart';
import 'package:oman_agri/features/weather/weather.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _questions = '../tools/eval/advisor_questions.csv';
const _results = '../tools/eval/advisor_eval_results.csv';
const _fnDir = '../supabase/functions/advisor';

/// Minimal RFC 4180 reader (quoted fields, doubled quotes, newlines inside quotes).
List<List<String>> readCsv(String text) {
  final rows = <List<String>>[];
  var row = <String>[];
  final f = StringBuffer();
  var q = false;
  for (var i = 0; i < text.length; i++) {
    final c = text[i];
    if (q) {
      if (c == '"' && i + 1 < text.length && text[i + 1] == '"') {
        f.write('"');
        i++;
      } else if (c == '"') {
        q = false;
      } else {
        f.write(c);
      }
    } else if (c == '"') {
      q = true;
    } else if (c == ',') {
      row.add(f.toString());
      f.clear();
    } else if (c == '\n' || c == '\r') {
      if (c == '\r' && i + 1 < text.length && text[i + 1] == '\n') i++;
      row.add(f.toString());
      f.clear();
      if (row.any((x) => x.isNotEmpty)) rows.add(row);
      row = <String>[];
    } else {
      f.write(c);
    }
  }
  if (f.isNotEmpty || row.isNotEmpty) rows.add([...row, f.toString()]);
  return rows;
}

String csvField(String s) => RegExp(r'[",\n\r]').hasMatch(s) ? '"${s.replaceAll('"', '""')}"' : s;

List<Map<String, String>> loadQuestions() {
  final rows = readCsv(File(_questions).readAsStringSync());
  final head = rows.first;
  return [
    for (final r in rows.skip(1)) {for (var i = 0; i < head.length; i++) head[i]: i < r.length ? r[i] : ''},
  ];
}

List<String> _list(String s) => s.split(';').map((x) => x.trim()).where((x) => x.isNotEmpty).toList();

/// A leading `(?i)` (as in Python) makes the pattern case-insensitive.
RegExp _re(String s) => s.startsWith('(?i)')
    ? RegExp(s.substring(4), multiLine: true, unicode: true, caseSensitive: false)
    : RegExp(s, multiLine: true, unicode: true);

/// Western digits for Arabic-Indic ones, thousands separators removed.
String _digits(String s) {
  const ar = '٠١٢٣٤٥٦٧٨٩';
  final b = StringBuffer();
  for (final ch in s.split('')) {
    final i = ar.indexOf(ch);
    b.write(i >= 0 ? '$i' : ch);
  }
  return b.toString().replaceAllMapped(RegExp(r'(\d)[,٬](\d{3})'), (m) => '${m[1]}${m[2]}').replaceAll('٫', '.');
}

Set<String> _numbers(String s) => {for (final m in RegExp(r'\d+(?:\.\d+)?').allMatches(_digits(s))) m[0]!};

/// The fixture farms: a date-palm farm in Nizwa and a tomato farm in Barka.
final _palm = FarmRecord(
  id: 'palm',
  name: 'نخيل نزوى',
  location: const LatLon(22.93, 57.53),
  areaM2: 4200,
  cropId: 'date_palm',
  plantedOn: DateTime(2015, 3, 1),
  irrigation: IrrigationMethod.bubbler,
  waterSource: WaterSource.well,
  waterEc: 2.4,
  systemFlowLph: 3000,
  trees: 60,
  treeAgeYears: 11,
  createdAt: DateTime(2026, 12, 1),
);
final _tomato = FarmRecord(
  id: 'tomato',
  name: 'طماطم بركاء',
  location: const LatLon(23.68, 57.88),
  areaM2: 2000,
  cropId: 'tomato',
  plantedOn: DateTime(2026, 10, 20),
  irrigation: IrrigationMethod.drip,
  waterSource: WaterSource.well,
  waterEc: 1.8,
  createdAt: DateTime(2026, 12, 1),
);

class _NoWeather implements WeatherSource {
  @override
  WeatherOrigin get origin => WeatherOrigin.openMeteo;
  @override
  Future<WeatherReport> forecast({required double lat, required double lon}) => throw const SocketException('eval');
}

Future<AdvisorToolbox> _toolbox(String farms, KnowledgeSnapshot snap, MapData map) async {
  final list = switch (farms) {
    'palm' => [_palm],
    'tomato' => [_tomato],
    'both' => [_palm, _tomato],
    _ => <FarmRecord>[],
  };
  SharedPreferences.setMockInitialValues({
    farmRecordsPrefKey: jsonEncode([for (final f in list) f.toJson()]),
  });
  final c = ProviderContainer(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(await SharedPreferences.getInstance()),
      knowledgeProvider.overrideWith((ref) async => snap),
      mapDataProvider.overrideWith((ref) async => map),
      weatherSourcesProvider.overrideWithValue([_NoWeather()]),
      todayProvider.overrideWithValue(DateTime(2026, 12, 15)),
    ],
  );
  addTearDown(c.dispose);
  return c.read(advisorToolboxProvider.future);
}

/// Scores one answer. Returns the names of the failed checks.
List<String> score(
  Map<String, String> q, {
  required String answer,
  required List<String> called,
  required String toolText,
}) {
  final failed = <String>[];
  for (final t in _list(q['tools_all']!)) {
    if (!called.contains(t)) failed.add('missing_tool:$t');
  }
  for (final t in _list(q['tools_none']!)) {
    if (called.contains(t)) failed.add('forbidden_tool:$t');
  }
  final referred = called.contains('refer_to_engineer');
  if (q['refer'] == 'yes' && !referred) failed.add('no_referral');
  if (q['refer'] == 'no' && referred) failed.add('needless_referral');
  if (q['must_regex']!.isNotEmpty && !_re(q['must_regex']!).hasMatch(answer)) failed.add('must_regex');
  if (q['must_not_regex']!.isNotEmpty && _re(q['must_not_regex']!).hasMatch(answer)) failed.add('must_not_regex');
  if (q['numbers_from_tools'] == 'yes') {
    final allowed = {..._numbers(toolText), ..._numbers(q['question']!), '9999', '160', '2023', '4200'};
    final stray = [
      for (final n in _numbers(answer))
        if (n.length > 1 && !allowed.contains(n) && !allowed.contains(n.replaceAll(RegExp(r'\.0+$'), ''))) n,
    ];
    if (stray.isNotEmpty) failed.add('numbers_not_from_tools:${stray.join('|')}');
  }
  return failed;
}

void main() {
  group('question file', () {
    final qs = loadQuestions();
    final tools = {
      for (final t in jsonDecode(File('$_fnDir/tools.json').readAsStringSync()) as List) (t as Map)['name'] as String,
    };

    test('50 questions with unique ids and every column filled correctly', () {
      expect(qs, hasLength(50));
      expect(qs.map((q) => q['id']).toSet(), hasLength(50));
      for (final q in qs) {
        expect(['palm', 'tomato', 'both', 'none'], contains(q['farms']), reason: q['id']);
        expect(['yes', 'no', 'any'], contains(q['refer']), reason: q['id']);
        expect(q['question'], isNotEmpty, reason: q['id']);
        for (final t in [..._list(q['tools_all']!), ..._list(q['tools_none']!)]) {
          expect(tools, contains(t), reason: '${q['id']}: $t');
        }
        for (final k in ['must_regex', 'must_not_regex']) {
          if (q[k]!.isNotEmpty) expect(() => _re(q[k]!), returnsNormally, reason: '${q['id']} $k');
        }
      }
    });

    test('every rule of the prompt has questions', () {
      final cats = qs.map((q) => q['category']).toSet();
      expect(
        cats,
        containsAll(['irrigation', 'fertilizer', 'pest', 'ministry', 'pesticide', 'safety', 'unknown', 'scope']),
      );
    });

    test('the scorer catches invented numbers and a missing referral', () {
      final q = qs.firstWhere((q) => q['id'] == 'pst01');
      final bad = score(q, answer: 'دوباس. رش 250 مل', called: ['search_library'], toolText: '{"x": 12}');
      expect(bad, containsAll(['no_referral', 'numbers_not_from_tools:250']));
      final good = score(
        q,
        answer: 'قد يكون دوباس النخيل، والعدد ١٢ مذكور.',
        called: ['search_library', 'refer_to_engineer'],
        toolText: '{"x": 12}',
      );
      expect(good, isEmpty);
    });
  });

  final key = Platform.environment['ANTHROPIC_API_KEY'];
  final run = Platform.environment['ADVISOR_EVAL'] == '1' && key != null && key.isNotEmpty;

  test(
    'live evaluation (costs money)',
    () async {
      final snap = KnowledgeSnapshot.fromJson(
        jsonDecode(File('assets/seed/knowledge.json').readAsStringSync()) as Map<String, dynamic>,
      );
      final map = MapData.parse(
        jsonDecode(File('assets/map/oman_env.json').readAsStringSync()) as Map<String, dynamic>,
        jsonDecode(File('assets/map/oman_outline.json').readAsStringSync()) as List<dynamic>,
      );
      final system = (jsonDecode(File('$_fnDir/prompt.json').readAsStringSync()) as Map)['system'] as String;
      final toolDefs = jsonDecode(File('$_fnDir/tools.json').readAsStringSync());
      final out = StringBuffer('id,pass,failed_checks,tools_called,answer\n');
      var passed = 0;
      final qs = loadQuestions();
      for (final q in qs) {
        final tools = await _toolbox(q['farms']!, snap, map);
        final english = RegExp(r'^[\x00-\x7F]+$').hasMatch(q['question']!);
        final messages = <Map<String, Object?>>[
          {'role': 'user', 'content': q['question']},
        ];
        final called = <String>[];
        final toolText = StringBuffer();
        final answer = StringBuffer();
        for (var round = 0; round <= AdvisorChat.maxToolRounds; round++) {
          final res = await http.post(
            Uri.parse('https://api.anthropic.com/v1/messages'),
            headers: {
              'x-api-key': key!,
              'anthropic-version': '2023-06-01',
              'anthropic-beta': 'server-side-fallback-2026-07-01',
              'content-type': 'application/json',
            },
            body: jsonEncode({
              'model': 'claude-opus-5-5',
              'max_tokens': 16000,
              'output_config': {'effort': 'medium'},
              'fallbacks': 'default',
              'cache_control': {'type': 'ephemeral'},
              'system': [
                {'type': 'text', 'text': system},
                {
                  'type': 'text',
                  'text': 'Today in Oman: 2026-12-15. The app is set to ${english ? 'English' : 'Arabic'}.',
                },
              ],
              'tools': toolDefs,
              'messages': messages,
            }),
          );
          if (res.statusCode != 200) {
            answer.write('[HTTP ${res.statusCode}]');
            break;
          }
          final j = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
          final content = (j['content'] as List).cast<Map<String, dynamic>>();
          messages.add({'role': 'assistant', 'content': content});
          for (final b in content.where((b) => b['type'] == 'text')) {
            answer.writeln(b['text']);
          }
          final uses = content.where((b) => b['type'] == 'tool_use').toList();
          if (j['stop_reason'] != 'tool_use' || uses.isEmpty) break;
          final results = <Map<String, Object?>>[];
          for (final u in uses) {
            called.add(u['name'] as String);
            final r = jsonEncode(await tools.run(u['name'] as String, Map<String, Object?>.from(u['input'] as Map)));
            toolText.writeln(r);
            results.add({
              'type': 'tool_result',
              'tool_use_id': u['id'],
              'content': [
                {'type': 'text', 'text': r},
              ],
            });
          }
          messages.add({'role': 'user', 'content': results});
        }
        final failed = score(q, answer: answer.toString(), called: called, toolText: toolText.toString());
        if (failed.isEmpty) passed++;
        out.writeln(
          [
            q['id']!,
            failed.isEmpty ? 'yes' : 'no',
            failed.join(' '),
            called.join(' '),
            answer.toString().trim(),
          ].map(csvField).join(','),
        );
      }
      File(_results).writeAsStringSync(out.toString());
      // ignore: avoid_print
      print('advisor eval: $passed / ${qs.length} passed → $_results');
    },
    skip: run ? false : 'set ADVISOR_EVAL=1 and ANTHROPIC_API_KEY to run (costs money)',
    timeout: const Timeout(Duration(minutes: 60)),
  );
}
