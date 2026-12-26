import 'package:easyweather_v2/data/model/forecast_model.dart';
import 'package:easyweather_v2/data/model/place.dart';
import 'package:easyweather_v2/data/model/weather_model.dart';

class WeatherSnapshot {
  const WeatherSnapshot({
    required this.weather,
    required this.hourly,
    required this.daily,
    required this.place,
  });

  final Weather weather;
  final List<Forecast> hourly;
  final List<Forecast> daily;
  final Place place;

  WeatherSnapshot copyWith({
    Weather? weather,
    List<Forecast>? hourly,
    List<Forecast>? daily,
    Place? place,
  }) {
    return WeatherSnapshot(
      weather: weather ?? this.weather,
      hourly: hourly ?? this.hourly,
      daily: daily ?? this.daily,
      place: place ?? this.place,
    );
  }
}
