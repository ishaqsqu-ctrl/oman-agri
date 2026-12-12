import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:oman_agri/core/locale_controller.dart';
import 'package:oman_agri/core/theme.dart';
import 'package:oman_agri/features/farm/farm_location.dart';
import 'package:oman_agri/features/farm/farm_screen.dart' show todayProvider;
import 'package:oman_agri/features/weather/weather.dart';
import 'package:oman_agri/features/weather/weather_card.dart';
import 'package:oman_agri/l10n/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

// A real Open-Meteo answer for Sohar, 2–8 Dec 2026 (test/fixtures).
final _raw = File('test/fixtures/open_meteo_sohar.json').readAsStringSync();
final _json = jsonDecode(_raw) as Map<String, dynamic>;

class _MemStore implements WeatherStore {
  final m = <String, Object>{};
  @override
  Object? read(String key) => m[key];
  @override
  Future<void> write(String key, Object value) async => m[key] = jsonDecode(jsonEncode(value)) as Object;
}

class _Fixed implements WeatherSource {
  _Fixed(this.origin, this.result);
  double? askedLat, askedLon;
  @override
  final WeatherOrigin origin;
  final WeatherReport? result;
  int calls = 0;
  @override
  Future<WeatherReport> forecast({required double lat, required double lon}) async {
    calls++;
    askedLat = lat;
    askedLon = lon;
    if (result == null) throw const WeatherUnavailable('down');
    return result!;
  }
}

WeatherReport _report({DateTime? at}) => OpenMeteoSource.parse(_json, fetchedAt: at ?? DateTime(2026, 12, 2, 8));

void main() {
  group('Open-Meteo backup', () {
    test('reads the seven days with units checked', () {
      final r = _report();
      expect(r.days, hasLength(7));
      expect(r.elevationM, 16);
      final d = r.on(DateTime(2026, 12, 2))!;
      expect((d.tmax, d.tmin, d.rhMax, d.rhMin, d.wind, d.solar), (28.8, 21.3, 81.0, 53.0, 2.26, 15.05));
      expect(d.windHeightM, 10);
      expect(r.origin, WeatherOrigin.openMeteo);
    });

    test('our Penman-Monteith ET0 agrees with Open-Meteo\'s own within 15 % every day', () {
      final r = _report();
      final theirs = (_json['daily']['et0_fao_evapotranspiration'] as List).cast<num>();
      for (var i = 0; i < r.days.length; i++) {
        final ours = r.et0On(r.days[i].date, latitudeDeg: 24.35)!.value;
        expect(ours, closeTo(theirs[i], theirs[i] * 0.15), reason: '${r.days[i].date}');
      }
    });

    test('a change of units on their side is refused, not used', () {
      final bad = jsonDecode(_raw) as Map<String, dynamic>;
      (bad['daily_units'] as Map)['wind_speed_10m_mean'] = 'km/h';
      expect(() => OpenMeteoSource.parse(bad, fetchedAt: DateTime(2026)), throwsA(isA<WeatherUnavailable>()));
      expect(() => OpenMeteoSource.parse({'oops': 1}, fetchedAt: DateTime(2026)), throwsA(isA<WeatherUnavailable>()));
    });

    test('asks for Muscat time, m/s wind and the fields the engine needs', () async {
      Uri? asked;
      final s = OpenMeteoSource(get: (u) async {
        asked = u;
        return http.Response.bytes(utf8.encode(_raw), 200);
      });
      final r = await s.forecast(lat: 24.35, lon: 56.7);
      expect(r.days, hasLength(7));
      expect(asked!.queryParameters['timezone'], 'Asia/Muscat');
      expect(asked!.queryParameters['wind_speed_unit'], 'ms');
      expect(asked!.queryParameters['daily'], contains('shortwave_radiation_sum'));
      final down = OpenMeteoSource(get: (u) async => http.Response('no', 503));
      expect(() => down.forecast(lat: 1, lon: 1), throwsA(isA<WeatherUnavailable>()));
    });
  });

  test('hourly forecast for the spray window is read when present', () {
    final j = jsonDecode(File('test/fixtures/open_meteo_sohar_hourly.json').readAsStringSync());
    final r = OpenMeteoSource.parse(j, fetchedAt: DateTime(2026, 12, 12));
    expect(r.hours, hasLength(168));
    expect(r.hours.first.time, DateTime(2026, 12, 12));
    expect(WeatherReport.tryParse(jsonDecode(jsonEncode(r.toJson())))!.hours, hasLength(168));
    expect(_report().hours, isEmpty); // older answer without hourly data
  });

  group('the unified service', () {
    test('Oman Met first; until its link is granted the backup answers', () async {
      expect(() => const OmanMetSource().forecast(lat: 1, lon: 1), throwsA(isA<WeatherUnavailable>()));
      final open = _Fixed(WeatherOrigin.openMeteo, _report());
      final s = WeatherService(sources: [const OmanMetSource(), open], store: _MemStore(), now: () => DateTime(2026, 12, 2, 9));
      final r = await s.forecast(lat: 24.35, lon: 56.7);
      expect(r!.origin, WeatherOrigin.openMeteo);
      expect(open.calls, 1);
      final exact = _Fixed(WeatherOrigin.openMeteo, _report());
      await WeatherService(sources: [exact], store: _MemStore()).forecast(lat: 24.3712, lon: 56.7268);
      expect((exact.askedLat, exact.askedLon), (24.35, 56.75)); // only the 5 km cell leaves the phone
    });

    test('a fresh forecast is reused; offline, the last one serves for up to 7 days', () async {
      final store = _MemStore();
      var now = DateTime(2026, 12, 2, 9);
      final open = _Fixed(WeatherOrigin.openMeteo, _report());
      final s = WeatherService(sources: [open], store: store, now: () => now);
      await s.forecast(lat: 24.35, lon: 56.7);
      now = DateTime(2026, 12, 2, 10);
      expect((await s.forecast(lat: 24.351, lon: 56.701))!.fromCache, isFalse);
      expect(open.calls, 1); // within 3 hours, same 0.05° cell

      final offline = WeatherService(sources: [_Fixed(WeatherOrigin.openMeteo, null)], store: store, now: () => now);
      now = DateTime(2026, 12, 4);
      final stale = await offline.forecast(lat: 24.35, lon: 56.7);
      expect(stale!.fromCache, isTrue);
      now = DateTime(2026, 12, 12);
      expect(await offline.forecast(lat: 24.35, lon: 56.7), isNull);
    });
  });

  testWidgets('the home card shows today, the week, the source, and where official warnings live', (tester) async {
    SharedPreferences.setMockInitialValues({localePrefKey: 'ar'});
    final sp = await SharedPreferences.getInstance();
    await sp.setString(farmLocationPrefKey, jsonEncode({'lat': 24.35, 'lon': 56.7}));
    await tester.pumpWidget(ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(sp),
        todayProvider.overrideWithValue(DateTime(2026, 12, 2)),
        farmWeatherProvider.overrideWith((ref) async => _report().cached()),
      ],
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
        home: const Scaffold(body: SingleChildScrollView(child: TodayWeatherCard())),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.text('العظمى 29° · الصغرى 21°'), findsOneWidget);
    expect(find.text('الرطوبة 69% · الرياح 8 كم/س · لا مطر'), findsOneWidget);
    expect(find.text('المصدر: Open-Meteo (مصدر احتياطي مفتوح)'), findsOneWidget);
    expect(find.byKey(const ValueKey('weather-stale')), findsOneWidget);
    expect(find.text('التنبيهات الرسمية من الأرصاد العُمانية فقط'), findsOneWidget);
  });
}
