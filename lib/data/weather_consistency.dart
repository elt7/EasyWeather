import 'package:easyweather_v2/data/mapping/weather_codes.dart';
import 'package:easyweather_v2/data/model/forecast_model.dart';
import 'package:easyweather_v2/data/model/weather_model.dart';

/// Wind from Open-Meteo / INMET / MET Norway is stored in m/s.
double windMsToKmh(double metersPerSecond) => metersPerSecond * 3.6;

String formatWindKmh(double metersPerSecond) {
  return '${windMsToKmh(metersPerSecond).round()} km/h';
}

String uvRiskLabel(num uvIndex) {
  if (uvIndex < 3) return 'Baixo';
  if (uvIndex < 6) return 'Moderado';
  if (uvIndex < 8) return 'Alto';
  if (uvIndex < 11) return 'Muito alto';
  return 'Extremo';
}

String europeanAqiLabel(int aqi) {
  if (aqi <= 20) return 'Boa';
  if (aqi <= 40) return 'Razoável';
  if (aqi <= 60) return 'Moderada';
  if (aqi <= 80) return 'Ruim';
  if (aqi <= 100) return 'Muito ruim';
  return 'Péssima';
}

/// Ensures today's displayed range always contains the current temperature.
Weather clampDailyRange(Weather weather) {
  var min = weather.tempMin;
  var max = weather.tempMax;
  if (max < weather.temperature) max = weather.temperature;
  if (min > weather.temperature) min = weather.temperature;
  if (min > max) {
    min = weather.temperature;
    max = weather.temperature;
  }
  if (min == weather.tempMin && max == weather.tempMax) return weather;
  return weather.copyWith(tempMin: min, tempMax: max);
}

Forecast clampForecastRange(Forecast forecast, {double? currentTemp}) {
  var min = forecast.tempMin;
  var max = forecast.tempMax;
  if (min == null && max == null && currentTemp == null) return forecast;
  min ??= currentTemp ?? forecast.temperature.toDouble();
  max ??= currentTemp ?? forecast.temperature.toDouble();
  if (currentTemp != null) {
    if (max < currentTemp) max = currentTemp;
    if (min > currentTemp) min = currentTemp;
  }
  if (min > max) {
    final swap = min;
    min = max;
    max = swap;
  }
  return forecast.copyWith(tempMin: min, tempMax: max);
}

/// Keeps the weather icon aligned with the official/enriched condition text.
Weather alignIconWithDescription(Weather weather) {
  final text = weather.description.trim().isNotEmpty
      ? weather.description
      : weather.condition;
  if (text.trim().isEmpty) return weather;
  final look = appearanceForOfficialText(text, isDay: weather.isDay);
  if (look.icon == weather.icon && look.condition == weather.condition) {
    return weather;
  }
  return weather.copyWith(
    icon: look.icon,
    condition: look.condition,
    id: look.code,
  );
}

Weather applyWeatherConsistency(Weather weather) {
  return alignIconWithDescription(clampDailyRange(weather));
}

List<Forecast> clampTodayDailyForecast({
  required List<Forecast> daily,
  required Weather weather,
}) {
  if (daily.isEmpty) return daily;
  final todayKey = daily.first.localDate;
  return [
    for (final item in daily)
      if (item.localDate == todayKey)
        clampForecastRange(item, currentTemp: weather.temperature)
      else
        item,
  ];
}
