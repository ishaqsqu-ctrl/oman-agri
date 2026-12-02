import 'dart:convert';

import 'package:calc_engine/calc_engine.dart' show Confidence, IrrigationMethod, LatLon, PlannedIrrigation;
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oman_agri/core/locale_controller.dart';
import 'package:oman_agri/core/theme.dart';
import 'package:oman_agri/features/farm/journey/farm_record.dart';
import 'package:oman_agri/features/notifications/reminder_settings.dart';
import 'package:oman_agri/features/notifications/reminders.dart';
import 'package:oman_agri/l10n/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

FarmRecord _farm(String id, String name) => FarmRecord(
    id: id, name: name, location: const LatLon(24, 57), areaM2: 1000, irrigation: IrrigationMethod.drip, createdAt: DateTime(2026));

PlannedIrrigation _p(DateTime d, double litres) => PlannedIrrigation(
    date: d, coversDays: 1, litres: litres, minutes: null, splitInTwo: false, confidence: Confidence.estimate, steps: const []);

class _Sink implements ReminderSink {
  List<Reminder>? last;
  bool asked = false;
  @override
  Future<void> replaceAll(List<Reminder> reminders) async => last = reminders;
  @override
  Future<bool> requestPermission() async => asked = true;
}

void main() {
  group('quiet hours', () {
    test('a window that wraps past midnight', () {
      expect(inQuiet(23 * 60, 22 * 60, 5 * 60), isTrue);
      expect(inQuiet(4 * 60 + 59, 22 * 60, 5 * 60), isTrue);
      expect(inQuiet(5 * 60, 22 * 60, 5 * 60), isFalse);
      expect(inQuiet(13 * 60, 12 * 60, 15 * 60), isTrue); // afternoon rest
      expect(inQuiet(10, 10, 10), isFalse); // empty window
    });
    test('a reminder set inside quiet hours moves to their end', () {
      expect(reminderMinute(const ReminderPrefs(at: 4 * 60)), 5 * 60);
      expect(reminderMinute(const ReminderPrefs(at: 6 * 60)), 6 * 60);
    });
    test('settings survive storage; bad values fall back to defaults', () {
      const p = ReminderPrefs(enabled: false, at: 400, quietFrom: 1300, quietTo: 200);
      final back = ReminderPrefs.fromJson(jsonDecode(jsonEncode(p.toJson())));
      expect((back.enabled, back.at, back.quietFrom, back.quietTo), (false, 400, 1300, 200));
      expect(ReminderPrefs.fromJson({'at': 99999}).at, 360);
    });
  });

  test('one reminder per irrigation day, farms and litres from the plan, nothing in the past', () {
    final now = DateTime(2026, 12, 2, 7, 0); // after today's 06:00
    final r = buildReminders(
      plans: {
        _farm('a', 'الوادي'): [_p(DateTime(2026, 12, 2), 900), _p(DateTime(2026, 12, 3), 10448), _p(DateTime(2026, 12, 5), 800)],
        _farm('b', 'السيح'): [_p(DateTime(2026, 12, 3), 1200)],
      },
      prefs: const ReminderPrefs(),
      now: now,
      title: 'ري اليوم',
      line: (f, l) => '$f: $l لتر',
    );
    expect(r.map((x) => x.at), [DateTime(2026, 12, 3, 6), DateTime(2026, 12, 5, 6)]);
    expect(r.first.body, 'الوادي: 10,448 لتر\nالسيح: 1,200 لتر');
    expect(r.map((x) => x.id).toSet(), hasLength(2));
    expect(
        buildReminders(plans: const {}, prefs: const ReminderPrefs(enabled: false), now: now, title: '', line: (a, b) => ''),
        isEmpty);
  });

  testWidgets('settings: turning reminders on asks permission; a quiet-hours time is explained', (t) async {
    SharedPreferences.setMockInitialValues({
      localePrefKey: 'ar',
      reminderPrefsKey: jsonEncode(const ReminderPrefs(enabled: false, at: 4 * 60).toJson()),
    });
    final sp = await SharedPreferences.getInstance();
    final sink = _Sink();
    await t.pumpWidget(ProviderScope(
      overrides: [sharedPreferencesProvider.overrideWithValue(sp), reminderSinkProvider.overrideWithValue(sink)],
      child: MaterialApp(
        theme: buildTheme(),
        locale: const Locale('ar'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: const Scaffold(body: ReminderSettings()),
      ),
    ));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('r-moved')), findsNothing); // off
    await t.tap(find.byKey(const ValueKey('r-enabled')));
    await t.pumpAndSettle();
    expect(sink.asked, isTrue);
    expect(find.text('الوقت داخل أوقات الهدوء؛ سيصل التذكير الساعة 05:00.'), findsOneWidget);
    expect(find.text('أوقات الهدوء: من 22:00 إلى 05:00'), findsOneWidget);
    expect(ReminderPrefs.fromJson(jsonDecode(sp.getString(reminderPrefsKey)!)).enabled, isTrue);
  });
}
