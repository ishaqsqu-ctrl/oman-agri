import 'dart:convert';

import 'package:calc_engine/calc_engine.dart' show DailyWeather, Traced, et0PenmanMonteith;
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:oman_agri/core/locale_controller.dart';
import 'package:oman_agri/features/farm/farm_location.dart';

/// One forecast day at the farm, in the units the engine expects (SPEC §5).
@immutable
class DayWeather {
  const DayWeather({
    required this.date,
    required this.tmax,
    required this.tmin,
    this.rhMax,
    this.rhMin,
    this.rhMean,
    this.wind,
    this.windHeightM = 10,
    this.solar,
    this.rainMm = 0,
  });
  final DateTime date;
  final double tmax, tmin;
  final double? rhMax, rhMin, rhMean;

  /// Mean wind speed (m/s) measured at [windHeightM].
  final double? wind;
  final double windHeightM;

  /// Solar radiation, MJ/m² per day.
  final double? solar;
  final double rainMm;

  DailyWeather toEngine({required double latitudeDeg, required double elevationM}) => DailyWeather(
        date: date,
        latitudeDeg: latitudeDeg,
        elevationM: elevationM,
        tmax: tmax,
        tmin: tmin,
        rhMax: rhMax,
        rhMin: rhMin,
        rhMean: rhMean,
        wind: wind,
        windHeightM: windHeightM,
        solar: solar,
      );

  Map<String, dynamic> toJson() => {
        'date': date.toIso8601String().substring(0, 10),
        'tmax': tmax,
        'tmin': tmin,
        'rh_max': ?rhMax,
        'rh_min': ?rhMin,
        'rh_mean': ?rhMean,
        'wind': ?wind,
        'wind_h': windHeightM,
        'solar': ?solar,
        'rain': rainMm,
      };

  static DayWeather fromJson(Map j) {
    double? d(Object? v) => v is num ? v.toDouble() : null;
    return DayWeather(
      date: DateTime.parse(j['date'] as String),
      tmax: d(j['tmax'])!,
      tmin: d(j['tmin'])!,
      rhMax: d(j['rh_max']),
      rhMin: d(j['rh_min']),
      rhMean: d(j['rh_mean']),
      wind: d(j['wind']),
      windHeightM: d(j['wind_h']) ?? 10,
      solar: d(j['solar']),
      rainMm: d(j['rain']) ?? 0,
    );
  }
}

/// One forecast hour (for the spray window, SPEC §8).
@immutable
class HourWeather {
  const HourWeather({required this.time, required this.tempC, required this.windMs, required this.rainMm});
  final DateTime time;
  final double tempC, windMs, rainMm;

  Map<String, dynamic> toJson() => {'t': time.toIso8601String(), 'c': tempC, 'w': windMs, 'r': rainMm};
  static HourWeather fromJson(Map j) => HourWeather(
        time: DateTime.parse(j['t'] as String),
        tempC: (j['c'] as num).toDouble(),
        windMs: (j['w'] as num).toDouble(),
        rainMm: (j['r'] as num).toDouble(),
      );
}

/// Where a forecast came from. Official warnings come only from the Omani
/// Meteorology (CLAUDE.md); the open model is a backup for the numbers.
enum WeatherOrigin { omanMet, openMeteo }

/// An official warning, passed on as issued, with its source.
@immutable
class OfficialWarning {
  const OfficialWarning({required this.titleAr, required this.titleEn, required this.issuedAt, this.url});
  final String titleAr, titleEn;
  final DateTime issuedAt;
  final String? url;
}

@immutable
class WeatherReport {
  const WeatherReport({
    required this.days,
    required this.origin,
    required this.elevationM,
    required this.fetchedAt,
    this.warnings = const [],
    this.fromCache = false,
    this.hours = const [],
  });
  final List<DayWeather> days;

  /// Hourly forecast, Asia/Muscat time (may be empty).
  final List<HourWeather> hours;
  final WeatherOrigin origin;
  final double elevationM;
  final DateTime fetchedAt;
  final List<OfficialWarning> warnings;

  /// Served from the phone because the network failed.
  final bool fromCache;

  DayWeather? on(DateTime day) => days
      .where((d) => d.date.year == day.year && d.date.month == day.month && d.date.day == day.day)
      .firstOrNull;

  /// Reference evapotranspiration for [day] by Penman-Monteith (FAO-56 eq. 6).
  Traced? et0On(DateTime day, {required double latitudeDeg}) {
    final d = on(day);
    if (d == null) return null;
    return et0PenmanMonteith(d.toEngine(latitudeDeg: latitudeDeg, elevationM: elevationM));
  }

  WeatherReport cached() => WeatherReport(
      days: days,
      origin: origin,
      elevationM: elevationM,
      fetchedAt: fetchedAt,
      warnings: warnings,
      fromCache: true,
      hours: hours);

  Map<String, dynamic> toJson() => {
        'origin': origin.name,
        'elevation': elevationM,
        'fetched_at': fetchedAt.toIso8601String(),
        'days': [for (final d in days) d.toJson()],
        'hours': [for (final h in hours) h.toJson()],
      };

  static WeatherReport? tryParse(Object? j) {
    try {
      if (j is! Map) return null;
      return WeatherReport(
        days: [for (final d in j['days'] as List) DayWeather.fromJson(d as Map)],
        origin: WeatherOrigin.values.byName(j['origin'] as String),
        elevationM: (j['elevation'] as num).toDouble(),
        fetchedAt: DateTime.parse(j['fetched_at'] as String),
        hours: [for (final h in (j['hours'] as List? ?? const [])) HourWeather.fromJson(h as Map)],
      );
    } catch (_) {
      return null;
    }
  }
}

class WeatherUnavailable implements Exception {
  const WeatherUnavailable(this.reason);
  final String reason;
  @override
  String toString() => 'WeatherUnavailable: $reason';
}

/// One provider of forecasts behind the unified interface.
abstract class WeatherSource {
  WeatherOrigin get origin;
  Future<WeatherReport> forecast({required double lat, required double lon});
}

/// The primary source: the Omani Meteorology portal (met.caa.gov.om), whose
/// interface `wp-json/oman/v1/meteo` serves station forecasts
/// (`stations/forecast`, `forecasts/daily/bar/{station}`,
/// `forecasts/hourly/meteogram/{station}`) and official CAP warnings
/// (`cap/alerts`). It answers 401 without access, and the portal's terms
/// (items 2 and 7) forbid commercial reuse without authorisation, so it stays
/// off until the CAA grants access (docs/requests/02_oman_met_api.md) and
/// OMAN_MET_API_URL is set; until then the backup answers.
class OmanMetSource implements WeatherSource {
  const OmanMetSource({this.baseUrl = const String.fromEnvironment('OMAN_MET_API_URL')});
  final String baseUrl;

  @override
  WeatherOrigin get origin => WeatherOrigin.omanMet;

  @override
  Future<WeatherReport> forecast({required double lat, required double lon}) async {
    if (baseUrl.isEmpty) throw const WeatherUnavailable('Oman Met API not configured yet');
    // The response format is unknown until access is granted; it is wired in
    // as soon as the documentation arrives.
    throw const WeatherUnavailable('Oman Met API format not documented yet');
  }
}

typedef HttpGet = Future<http.Response> Function(Uri url);

/// Backup: the Open-Meteo forecast API (owner decision 6), 7 days, local time
/// Asia/Muscat, wind in m/s at 10 m, radiation in MJ/m².
class OpenMeteoSource implements WeatherSource {
  OpenMeteoSource({HttpGet? get}) : _get = get ?? ((u) => http.get(u).timeout(const Duration(seconds: 15)));
  final HttpGet _get;

  static Uri url(double lat, double lon) => Uri.https('api.open-meteo.com', '/v1/forecast', {
        'latitude': lat.toStringAsFixed(4),
        'longitude': lon.toStringAsFixed(4),
        'daily': [
          'temperature_2m_max',
          'temperature_2m_min',
          'relative_humidity_2m_max',
          'relative_humidity_2m_min',
          'relative_humidity_2m_mean',
          'wind_speed_10m_mean',
          'shortwave_radiation_sum',
          'precipitation_sum',
        ].join(','),
        'hourly': 'temperature_2m,wind_speed_10m,precipitation',
        'wind_speed_unit': 'ms',
        'timezone': 'Asia/Muscat',
        'forecast_days': '7',
      });

  @override
  WeatherOrigin get origin => WeatherOrigin.openMeteo;

  @override
  Future<WeatherReport> forecast({required double lat, required double lon}) async {
    final http.Response r;
    try {
      r = await _get(url(lat, lon));
    } catch (e) {
      throw WeatherUnavailable('network: $e');
    }
    if (r.statusCode != 200) throw WeatherUnavailable('HTTP ${r.statusCode}');
    return parse(jsonDecode(utf8.decode(r.bodyBytes)), fetchedAt: DateTime.now());
  }

  /// Rejects a response whose units are not the ones asked for, so a change
  /// on their side cannot slip wrong numbers into the irrigation.
  static WeatherReport parse(Object? j, {required DateTime fetchedAt}) {
    if (j is! Map || j['daily'] is! Map || j['daily_units'] is! Map) throw const WeatherUnavailable('bad response');
    final u = j['daily_units'] as Map;
    if (u['wind_speed_10m_mean'] != 'm/s' || u['shortwave_radiation_sum'] != 'MJ/m²' || u['temperature_2m_max'] != '°C') {
      throw const WeatherUnavailable('unexpected units');
    }
    final d = j['daily'] as Map;
    List<double?> col(String k) => [for (final v in (d[k] as List? ?? const [])) v is num ? v.toDouble() : null];
    final times = (d['time'] as List).cast<String>();
    final tx = col('temperature_2m_max'), tn = col('temperature_2m_min');
    final rx = col('relative_humidity_2m_max'), rn = col('relative_humidity_2m_min'), rm = col('relative_humidity_2m_mean');
    final w = col('wind_speed_10m_mean'), s = col('shortwave_radiation_sum'), p = col('precipitation_sum');
    T? at<T>(List<T?> l, int i) => i < l.length ? l[i] : null;
    final days = <DayWeather>[
      for (var i = 0; i < times.length; i++)
        if (at(tx, i) != null && at(tn, i) != null)
          DayWeather(
            date: DateTime.parse(times[i]),
            tmax: at(tx, i)!,
            tmin: at(tn, i)!,
            rhMax: at(rx, i),
            rhMin: at(rn, i),
            rhMean: at(rm, i),
            wind: at(w, i),
            windHeightM: 10,
            solar: at(s, i),
            rainMm: at(p, i) ?? 0,
          ),
    ];
    if (days.isEmpty) throw const WeatherUnavailable('no days');
    final hours = <HourWeather>[];
    final hu = j['hourly_units'], h = j['hourly'];
    if (hu is Map && h is Map && hu['wind_speed_10m'] == 'm/s' && hu['temperature_2m'] == '°C') {
      List<double?> hc(String k) => [for (final v in (h[k] as List? ?? const [])) v is num ? v.toDouble() : null];
      final ht = (h['time'] as List).cast<String>();
      final tc = hc('temperature_2m'), ws = hc('wind_speed_10m'), pr = hc('precipitation');
      for (var i = 0; i < ht.length; i++) {
        if (at(tc, i) == null || at(ws, i) == null) continue;
        hours.add(HourWeather(time: DateTime.parse(ht[i]), tempC: at(tc, i)!, windMs: at(ws, i)!, rainMm: at(pr, i) ?? 0));
      }
    }
    return WeatherReport(
      days: days,
      origin: WeatherOrigin.openMeteo,
      elevationM: (j['elevation'] as num?)?.toDouble() ?? 0,
      fetchedAt: fetchedAt,
      hours: hours,
    );
  }
}

/// Primary first, then the backup; the last good forecast is kept on the
/// phone so schedules work offline (CLAUDE.md), for up to [maxAge].
class WeatherService {
  WeatherService({required this.sources, required this.store, DateTime Function()? now})
      : _now = now ?? DateTime.now;
  final List<WeatherSource> sources;
  final WeatherStore store;
  final DateTime Function() _now;

  static const fresh = Duration(hours: 3);
  static const maxAge = Duration(days: 7);

  static String key(double lat, double lon) =>
      'weather.v1.${(lat * 20).round() / 20}_${(lon * 20).round() / 20}';

  Future<WeatherReport?> forecast({required double lat, required double lon}) async {
    final k = key(lat, lon);
    final cached = WeatherReport.tryParse(store.read(k));
    final now = _now();
    if (cached != null && now.difference(cached.fetchedAt) < fresh) return cached;
    // Only the 0.05° cell (about 5 km) leaves the phone, not the farm's exact point.
    final (qLat, qLon) = ((lat * 20).round() / 20, (lon * 20).round() / 20);
    for (final s in sources) {
      try {
        final r = await s.forecast(lat: qLat, lon: qLon);
        await store.write(k, r.toJson());
        return r;
      } on WeatherUnavailable {
        continue;
      }
    }
    if (cached != null && now.difference(cached.fetchedAt) < maxAge) return cached.cached();
    return null;
  }
}

abstract class WeatherStore {
  Object? read(String key);
  Future<void> write(String key, Object value);
}

class PrefsWeatherStore implements WeatherStore {
  PrefsWeatherStore(this.ref);
  final Ref ref;
  @override
  Object? read(String key) {
    final s = ref.read(sharedPreferencesProvider).getString(key);
    if (s == null) return null;
    try {
      return jsonDecode(s);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> write(String key, Object value) =>
      ref.read(sharedPreferencesProvider).setString(key, jsonEncode(value));
}

final weatherSourcesProvider = Provider<List<WeatherSource>>((ref) => [const OmanMetSource(), OpenMeteoSource()]);

final weatherServiceProvider = Provider<WeatherService>(
    (ref) => WeatherService(sources: ref.watch(weatherSourcesProvider), store: PrefsWeatherStore(ref)));

/// The forecast at the farm; null without a farm location or any forecast.
final farmWeatherProvider = FutureProvider<WeatherReport?>((ref) async {
  final loc = ref.watch(farmLocationProvider);
  if (loc == null) return null;
  return ref.watch(weatherServiceProvider).forecast(lat: loc.lat, lon: loc.lon);
});

/// The forecast at any point (the add-farm journey, before the farm exists).
final pointWeatherProvider = FutureProvider.family<WeatherReport?, (double, double)>(
    (ref, p) => ref.watch(weatherServiceProvider).forecast(lat: p.$1, lon: p.$2));
