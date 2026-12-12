import 'dart:convert';

import 'package:http/http.dart' as http;

import '../data/destinations.dart';
import '../utils/format.dart';

class GeoPointResult {
  const GeoPointResult({
    required this.lat,
    required this.lng,
    required this.name,
  });

  final double lat;
  final double lng;
  final String name;
}

class DailyWeather {
  const DailyWeather({
    required this.date,
    required this.code,
    required this.minTemp,
    required this.maxTemp,
    required this.rainChance,
  });

  final DateTime date;
  final int code;
  final double minTemp;
  final double maxTemp;
  final int rainChance;

  String get emoji => weatherVisual(code).$1;
  String get label => weatherVisual(code).$2;
}

class WeatherForecastResult {
  const WeatherForecastResult({
    required this.locationName,
    required this.days,
    required this.isExactTripDates,
  });

  final String locationName;
  final List<DailyWeather> days;

  /// True jika tanggal trip masuk jangkauan prakiraan 16 hari ke depan.
  final bool isExactTripDates;
}

(String, String) weatherVisual(int code) {
  if (code == 0) return ('☀️', 'Cerah');
  if (code <= 2) return ('🌤️', 'Cerah berawan');
  if (code == 3) return ('☁️', 'Berawan');
  if (code == 45 || code == 48) return ('🌫️', 'Berkabut');
  if (code >= 51 && code <= 57) return ('🌦️', 'Gerimis');
  if (code >= 61 && code <= 67) return ('🌧️', 'Hujan');
  if (code >= 71 && code <= 77) return ('❄️', 'Bersalju');
  if (code >= 80 && code <= 82) return ('🌦️', 'Hujan lokal');
  if (code >= 95) return ('⛈️', 'Badai petir');
  return ('⛅', 'Berawan');
}

class WeatherService {
  static String _iso(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  /// Mencari koordinat tempat dengan Open-Meteo Geocoding API (gratis, tanpa key).
  static Future<GeoPointResult?> geocodePlace(String query) async {
    final clean = query.split(',').first.trim();
    if (clean.isEmpty) return null;

    final known = findDestinationByText(query);
    if (known != null && clean.toLowerCase() == known.name.toLowerCase()) {
      return GeoPointResult(
          lat: known.lat, lng: known.lng, name: known.location);
    }

    final uri = Uri.https('geocoding-api.open-meteo.com', '/v1/search', {
      'name': clean,
      'count': '1',
      'language': 'id',
      'format': 'json',
    });
    final res = await http.get(uri).timeout(const Duration(seconds: 10));
    if (res.statusCode != 200) return null;
    final body = jsonDecode(res.body) as Map<String, dynamic>;
    final list = body['results'] as List?;
    if (list == null || list.isEmpty) {
      if (known != null) {
        return GeoPointResult(
            lat: known.lat, lng: known.lng, name: known.location);
      }
      return null;
    }
    final first = list.first as Map<String, dynamic>;
    final name = first['name'] as String? ?? clean;
    final country = first['country'] as String? ?? '';
    return GeoPointResult(
      lat: (first['latitude'] as num).toDouble(),
      lng: (first['longitude'] as num).toDouble(),
      name: country.isEmpty ? name : '$name, $country',
    );
  }

  /// Mengambil prakiraan cuaca untuk destinasi & rentang tanggal perjalanan.
  static Future<WeatherForecastResult?> fetchTripWeather({
    required String destination,
    required DateTime startDate,
    required DateTime endDate,
    double? lat,
    double? lng,
  }) async {
    double? targetLat = lat;
    double? targetLng = lng;
    String label = destination;

    if (targetLat == null || targetLng == null) {
      final known = findDestinationByText(destination);
      if (known != null) {
        targetLat = known.lat;
        targetLng = known.lng;
        label = known.name;
      } else {
        final geo = await geocodePlace(destination);
        if (geo == null) return null;
        targetLat = geo.lat;
        targetLng = geo.lng;
        label = geo.name;
      }
    }

    final today = dateOnly(DateTime.now());
    final maxForecast = today.add(const Duration(days: 15));
    final s = dateOnly(startDate);
    final e = dateOnly(endDate);

    final canUseExact = !e.isBefore(today) && !s.isAfter(maxForecast);
    final params = <String, String>{
      'latitude': targetLat.toString(),
      'longitude': targetLng.toString(),
      'daily':
          'weather_code,temperature_2m_max,temperature_2m_min,precipitation_probability_max',
      'timezone': 'auto',
    };

    if (canUseExact) {
      final clampStart = s.isBefore(today) ? today : s;
      final clampEnd = e.isAfter(maxForecast) ? maxForecast : e;
      params['start_date'] = _iso(clampStart);
      params['end_date'] = _iso(clampEnd);
    } else {
      params['forecast_days'] = '5';
    }

    final uri = Uri.https('api.open-meteo.com', '/v1/forecast', params);
    final res = await http.get(uri).timeout(const Duration(seconds: 10));
    if (res.statusCode != 200) return null;

    final data = jsonDecode(res.body) as Map<String, dynamic>;
    final daily = data['daily'] as Map<String, dynamic>?;
    if (daily == null) return null;

    final times = (daily['time'] as List?) ?? const [];
    final codes = (daily['weather_code'] as List?) ?? const [];
    final maxT = (daily['temperature_2m_max'] as List?) ?? const [];
    final minT = (daily['temperature_2m_min'] as List?) ?? const [];
    final rain =
        (daily['precipitation_probability_max'] as List?) ?? const [];

    final days = <DailyWeather>[];
    for (var i = 0; i < times.length; i++) {
      days.add(DailyWeather(
        date: DateTime.tryParse(times[i].toString()) ?? today,
        code: i < codes.length ? (codes[i] as num?)?.toInt() ?? 0 : 0,
        maxTemp: i < maxT.length ? (maxT[i] as num?)?.toDouble() ?? 0 : 0,
        minTemp: i < minT.length ? (minT[i] as num?)?.toDouble() ?? 0 : 0,
        rainChance: i < rain.length ? (rain[i] as num?)?.toInt() ?? 0 : 0,
      ));
    }

    return WeatherForecastResult(
      locationName: label,
      days: days,
      isExactTripDates: canUseExact,
    );
  }
}
