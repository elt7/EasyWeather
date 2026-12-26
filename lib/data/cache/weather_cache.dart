import 'dart:convert';

import 'package:easyweather_v2/data/cache/key_value_store.dart';
import 'package:easyweather_v2/data/model/forecast_model.dart';
import 'package:easyweather_v2/data/model/place.dart';
import 'package:easyweather_v2/data/model/weather_model.dart';
import 'package:easyweather_v2/data/model/weather_snapshot.dart';

class WeatherCache {
  WeatherCache(this._store);

  static const storageKey = 'easyweather.cache.v2';

  final KeyValueStore _store;

  Future<WeatherSnapshot?> read() async {
    final raw = await _store.getString(storageKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      return decodeSnapshot(raw);
    } catch (_) {
      return null;
    }
  }

  Future<void> write(WeatherSnapshot snapshot) async {
    await _store.setString(storageKey, encodeSnapshot(snapshot));
  }

  Future<void> clear() => _store.remove(storageKey);

  static String encodeSnapshot(WeatherSnapshot snapshot) {
    return json.encode({
      'savedAt': DateTime.now().toUtc().toIso8601String(),
      'weather': snapshot.weather.toMap(),
      'hourly': snapshot.hourly.map((item) => item.toMap()).toList(),
      'daily': snapshot.daily.map((item) => item.toMap()).toList(),
      'place': snapshot.place.toMap(),
    });
  }

  static WeatherSnapshot decodeSnapshot(String raw) {
    final map = json.decode(raw) as Map<String, dynamic>;
    return WeatherSnapshot(
      weather: Weather.fromMap(Map<String, dynamic>.from(map['weather'] as Map)),
      hourly: _forecastList(map['hourly']),
      daily: _forecastList(map['daily']),
      place: Place.fromMap(Map<String, dynamic>.from(map['place'] as Map)),
    );
  }

  static List<Forecast> _forecastList(dynamic value) {
    if (value is! List) return const [];
    return value
        .whereType<Map>()
        .map((item) => Forecast.fromMap(Map<String, dynamic>.from(item)))
        .toList();
  }
}
