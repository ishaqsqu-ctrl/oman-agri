import 'dart:convert';

import 'package:calc_engine/calc_engine.dart' show PlannedIrrigation;
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' show DateFormat, NumberFormat;
import 'package:oman_agri/core/locale_controller.dart';
import 'package:oman_agri/features/farm/farm_screen.dart' show todayProvider;
import 'package:oman_agri/features/farm/journey/farm_record.dart';
import 'package:oman_agri/features/crops/data/knowledge_repository.dart';
import 'package:oman_agri/features/farm/fertilizer/fertilizer_screen.dart';
import 'package:oman_agri/features/farm/journey/irrigation_schedule.dart';
import 'package:oman_agri/features/farm/spray/spray_record.dart';
import 'package:oman_agri/l10n/app_localizations.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// The farmer's reminder settings (SPEC: daily irrigation notifications with
/// quiet hours). Times are minutes after midnight, Asia/Muscat.
@immutable
class ReminderPrefs {
  const ReminderPrefs({this.enabled = true, this.at = 6 * 60, this.quietFrom = 22 * 60, this.quietTo = 5 * 60});
  final bool enabled;
  final int at, quietFrom, quietTo;

  ReminderPrefs copyWith({bool? enabled, int? at, int? quietFrom, int? quietTo}) => ReminderPrefs(
    enabled: enabled ?? this.enabled,
    at: at ?? this.at,
    quietFrom: quietFrom ?? this.quietFrom,
    quietTo: quietTo ?? this.quietTo,
  );

  Map<String, dynamic> toJson() => {'on': enabled, 'at': at, 'qf': quietFrom, 'qt': quietTo};

  static ReminderPrefs fromJson(Object? j) {
    if (j is! Map) return const ReminderPrefs();
    int m(Object? v, int d) => v is int && v >= 0 && v < 1440 ? v : d;
    return ReminderPrefs(
      enabled: j['on'] is bool ? j['on'] as bool : true,
      at: m(j['at'], 360),
      quietFrom: m(j['qf'], 1320),
      quietTo: m(j['qt'], 300),
    );
  }
}

/// True when [minute] (after midnight) falls in the quiet window, which may
/// wrap past midnight (22:00 to 05:00).
bool inQuiet(int minute, int from, int to) {
  if (from == to) return false;
  return from < to ? minute >= from && minute < to : minute >= from || minute < to;
}

/// The reminder time, moved to the end of the quiet window if it falls in it.
int reminderMinute(ReminderPrefs p) => inQuiet(p.at, p.quietFrom, p.quietTo) ? p.quietTo : p.at;

@immutable
class Reminder {
  const Reminder({required this.id, required this.at, required this.title, required this.body});
  final int id;
  final DateTime at; // local wall time in Muscat
  final String title, body;
}

final _n = NumberFormat.decimalPattern('en');

/// One reminder per day that has irrigation on any farm, for the next [days]
/// days, at the farmer's time (outside quiet hours). Each line names the farm
/// and its litres from the engine's plan.
List<Reminder> buildReminders({
  required Map<FarmRecord, List<PlannedIrrigation>> plans,
  required ReminderPrefs prefs,
  required DateTime now,
  required String title,
  required String Function(String farm, String litres) line,
  int days = 7,
}) {
  if (!prefs.enabled) return const [];
  final minute = reminderMinute(prefs);
  final out = <Reminder>[];
  for (var i = 0; i < days; i++) {
    final day = DateTime(now.year, now.month, now.day + i);
    final at = DateTime(day.year, day.month, day.day, minute ~/ 60, minute % 60);
    if (!at.isAfter(now)) continue;
    final lines = <String>[
      for (final e in plans.entries)
        for (final p in e.value)
          if (p.date.year == day.year && p.date.month == day.month && p.date.day == day.day)
            line(e.key.name, _n.format(p.litres.round())),
    ];
    if (lines.isEmpty) continue;
    out.add(Reminder(id: 1000 + i, at: at, title: title, body: lines.join('\n')));
  }
  return out;
}

/// Fertilizer reminders (SPEC §7): 3 days before each dose, to buy the
/// fertilizer, and on the day, to apply it; for doses in the next [days]
/// days, at the farmer's time outside quiet hours. [doses] maps each farm to
/// its dated doses and what they need ("يوريا 12 كغم").
List<Reminder> buildFertReminders({
  required Map<FarmRecord, List<({DateTime date, String what})>> doses,
  required ReminderPrefs prefs,
  required DateTime now,
  required String title,
  required String Function(String date, String what) buy,
  required String Function(String what) apply,
  required String Function(DateTime d) dateText,
  int days = 14,
}) {
  if (!prefs.enabled) return const [];
  final minute = reminderMinute(prefs);
  final today = DateTime(now.year, now.month, now.day);
  final out = <Reminder>[];
  var id = 2000;
  for (final e in doses.entries) {
    for (final d in e.value) {
      final day = DateTime(d.date.year, d.date.month, d.date.day);
      if (day.difference(today).inDays > days) continue;
      for (final (offset, body) in [(-3, buy(dateText(day), d.what)), (0, apply(d.what))]) {
        final on = DateTime(day.year, day.month, day.day + offset, minute ~/ 60, minute % 60);
        if (!on.isAfter(now)) continue;
        out.add(Reminder(id: id++, at: on, title: '$title · ${e.key.name}', body: body));
      }
    }
  }
  return out;
}

/// A reminder on the day of each planned spray not yet done (SPEC §8).
List<Reminder> buildSprayReminders({
  required List<SprayRecord> sprays,
  required Map<String, String> farmNames,
  required ReminderPrefs prefs,
  required DateTime now,
  required String title,
  required String Function(String farm, String product, String pest) text,
  int days = 14,
}) {
  if (!prefs.enabled) return const [];
  final minute = reminderMinute(prefs);
  final out = <Reminder>[];
  var id = 4000;
  for (final s in sprays) {
    if (s.doneAt != null || !farmNames.containsKey(s.farmId)) continue;
    final at = DateTime(s.plannedOn.year, s.plannedOn.month, s.plannedOn.day, minute ~/ 60, minute % 60);
    if (!at.isAfter(now) || at.difference(now).inDays > days) continue;
    out.add(Reminder(id: id++, at: at, title: title, body: text(farmNames[s.farmId]!, s.productName, s.pest)));
  }
  return out;
}

/// Where reminders go. The phone's local notifications now; Firebase and
/// Huawei push join behind the same interface once their project files exist.
abstract class ReminderSink {
  Future<void> replaceAll(List<Reminder> reminders);
  Future<bool> requestPermission();
}

class LocalReminderSink implements ReminderSink {
  final _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;
  late tz.Location _muscat;

  Future<void> _init() async {
    if (_ready) return;
    tzdata.initializeTimeZones();
    _muscat = tz.getLocation('Asia/Muscat');
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(requestAlertPermission: false),
      ),
    );
    _ready = true;
  }

  @override
  Future<bool> requestPermission() async {
    if (kIsWeb) return false;
    await _init();
    final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    final ios = _plugin.resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>();
    return await android?.requestNotificationsPermission() ??
        await ios?.requestPermissions(alert: true, sound: true) ??
        false;
  }

  @override
  Future<void> replaceAll(List<Reminder> reminders) async {
    if (kIsWeb) return; // the web build has no scheduled notifications
    await _init();
    await _plugin.cancelAll();
    for (final r in reminders) {
      await _plugin.zonedSchedule(
        id: r.id,
        scheduledDate: tz.TZDateTime(_muscat, r.at.year, r.at.month, r.at.day, r.at.hour, r.at.minute),
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails('irrigation', r.title,
              importance: Importance.high, styleInformation: BigTextStyleInformation(r.body)),
          iOS: const DarwinNotificationDetails(),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        title: r.title,
        body: r.body,
      );
    }
  }
}

final reminderSinkProvider = Provider<ReminderSink>((ref) => LocalReminderSink());

const reminderPrefsKey = 'reminders.v1';

final reminderPrefsProvider = NotifierProvider<ReminderPrefsController, ReminderPrefs>(ReminderPrefsController.new);

class ReminderPrefsController extends Notifier<ReminderPrefs> {
  @override
  ReminderPrefs build() {
    final raw = ref.read(sharedPreferencesProvider).getString(reminderPrefsKey);
    try {
      return ReminderPrefs.fromJson(raw == null ? null : jsonDecode(raw));
    } catch (_) {
      return const ReminderPrefs();
    }
  }

  Future<void> set(ReminderPrefs p) async {
    state = p;
    await ref.read(sharedPreferencesProvider).setString(reminderPrefsKey, jsonEncode(p.toJson()));
  }
}

/// Keeps the scheduled reminders in step with the farms, their plans and the
/// settings. Watched by the app shell, so it runs at start and on changes.
final reminderSyncProvider = FutureProvider<List<Reminder>>((ref) async {
  final prefs = ref.watch(reminderPrefsProvider);
  final farms = ref.watch(farmRecordsProvider);
  final l = lookupAppLocalizations(ref.watch(localeControllerProvider));
  final plans = <FarmRecord, List<PlannedIrrigation>>{};
  for (final f in farms) {
    final s = await ref.watch(farmScheduleProvider(f.id).future);
    if (s is Planned) plans[f] = s.items;
  }
  final t = ref.watch(todayProvider);
  final now = DateTime.now();
  final reminders = <Reminder>[...buildReminders(
    plans: plans,
    prefs: prefs,
    now: DateTime(t.year, t.month, t.day, now.hour, now.minute),
    title: l.rTitle,
    line: l.rLine,
  )];
  // Fertilizer doses for every farm with a plan.
  final locale = ref.watch(localeControllerProvider);
  final info = (await ref.watch(knowledgeProvider.future)).fertilizerProducts;
  final fert = <FarmRecord, List<({DateTime date, String what})>>{};
  final done = ref.watch(fertDoneProvider);
  for (final f in farms) {
    final r = await ref.watch(fertilizerPlanProvider(f.id).future);
    final plan = r.plan;
    if (plan == null) continue;
    fert[f] = [
      for (final d in plan.doses)
        if (!(done[f.id]?.contains(d.date.toIso8601String().substring(0, 10)) ?? false))
          (date: d.date, what: productsLine(l, locale, info, d.products)),
    ];
  }
  reminders.addAll(buildFertReminders(
    doses: fert,
    prefs: prefs,
    now: DateTime(t.year, t.month, t.day, now.hour, now.minute),
    title: l.rFertTitle,
    buy: l.rFertBuy,
    apply: l.rFertToday,
    dateText: (d) => DateFormat.MMMEd(locale.languageCode).format(d),
  ));
  reminders.addAll(buildSprayReminders(
    sprays: ref.watch(spraysProvider),
    farmNames: {for (final f in farms) f.id: f.name},
    prefs: prefs,
    now: DateTime(t.year, t.month, t.day, now.hour, now.minute),
    title: l.spReminderTitle,
    text: l.spReminder,
  ));
  try {
    await ref.read(reminderSinkProvider).replaceAll(reminders);
  } catch (_) {
    // A device without notifications must not break the app.
  }
  return reminders;
});
