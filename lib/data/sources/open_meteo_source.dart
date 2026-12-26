import 'package:easyweather_v2/data/forecast_grouper.dart';
import 'package:easyweather_v2/data/http/weather_http_client.dart';
import 'package:easyweather_v2/data/json_numbers.dart';
import 'package:easyweather_v2/data/mapping/weather_codes.dart';
import 'package:easyweather_v2/data/model/forecast_model.dart';
import 'package:easyweather_v2/data/model/place.dart';
import 'package:easyweather_v2/data/model/weather_model.dart';
import 'package:easyweather_v2/data/weather_consistency.dart';

class OpenMeteoSnapshot {
  const OpenMeteoSnapshot({
    required this.weather,
    required this.hourly,
    required this.daily,
  });

  final Weather weather;
  final List<Forecast> hourly;
  final List<Forecast> daily;
}

class OpenMeteoSource {
  OpenMeteoSource(this._http);

  final WeatherHttpClient _http;

  Future<OpenMeteoSnapshot> fetch(Place place) async {
    final uri = Uri.https('api.open-meteo.com', '/v1/forecast', {
      'latitude': place.latitude.toString(),
      'longitude': place.longitude.toString(),
      'current':
          'temperature_2m,relative_humidity_2m,apparent_temperature,weather_code,wind_speed_10m,is_day,precipitation,rain,uv_index,precipitation_probability',
      'hourly':
          'temperature_2m,weather_code,is_day,precipitation_probability,precipitation,uv_index',
      'daily':
          'weather_code,temperature_2m_max,temperature_2m_min,apparent_temperature_max,sunrise,sunset,wind_speed_10m_max,relative_humidity_2m_mean,uv_index_max,precipitation_sum,precipitation_probability_max',
      'timezone': 'auto',
      'forecast_days': '7',
      'wind_speed_unit': 'ms',
    });

    final json = await _http.getJson(uri, timeout: const Duration(seconds: 8));
    return parse(json, place);
  }

  OpenMeteoSnapshot parse(Map<String, dynamic> json, Place place) {
    final offset = asInt(json['utc_offset_seconds'], fallback: -3 * 3600);
    final timezone = json['timezone']?.toString() ?? place.timezone ?? 'auto';
    final current = json['current'] as Map<String, dynamic>? ?? const {};
    final daily = json['daily'] as Map<String, dynamic>? ?? const {};
    final hourly = json['hourly'] as Map<String, dynamic>? ?? const {};

    final isDay = asInt(current['is_day'], fallback: 1) == 1;
    final weatherCode = asInt(current['weather_code']);
    final appearance = appearanceForWmo(weatherCode, isDay: isDay);

    final dailyTimes = _stringList(daily['time']);
    final dailyCodes = _numList(daily['weather_code']);
    final dailyMax = _numList(daily['temperature_2m_max']);
    final dailyMin = _numList(daily['temperature_2m_min']);
    final dailyUv = _numList(daily['uv_index_max']);
    final dailyRainMm = _numList(daily['precipitation_sum']);
    final dailyRainProb = _numList(daily['precipitation_probability_max']);
    final sunrises = _stringList(daily['sunrise']);
    final sunsets = _stringList(daily['sunset']);

    final currentTemp = asDouble(current['temperature_2m']);
    var todayMin =
        dailyMin.isNotEmpty ? dailyMin.first.toDouble() : currentTemp;
    var todayMax =
        dailyMax.isNotEmpty ? dailyMax.first.toDouble() : currentTemp;
    if (todayMax < currentTemp) todayMax = currentTemp;
    if (todayMin > currentTemp) todayMin = currentTemp;

    final sunrise = sunrises.isNotEmpty
        ? epochFromLocalIso(sunrises.first, offset)
        : 0;
    final sunset =
        sunsets.isNotEmpty ? epochFromLocalIso(sunsets.first, offset) : 0;

    final hourlyTimes = _stringList(hourly['time']);
    final hourlyTemps = _numList(hourly['temperature_2m']);
    final hourlyCodes = _numList(hourly['weather_code']);
    final hourlyIsDay = _numList(hourly['is_day']);
    final hourlyRainProb = _numList(hourly['precipitation_probability']);
    final hourlyRainMm = _numList(hourly['precipitation']);
    final hourlyUv = _numList(hourly['uv_index']);
    final hourlyForecasts = <Forecast>[];
    for (var i = 0; i < hourlyTimes.length; i++) {
      final code = i < hourlyCodes.length ? hourlyCodes[i].toInt() : 3;
      final dayFlag = i < hourlyIsDay.length ? hourlyIsDay[i].toInt() == 1 : true;
      final look = appearanceForWmo(code, isDay: dayFlag);
      hourlyForecasts.add(
        Forecast(
          dateTime: epochFromLocalIso(hourlyTimes[i], offset),
          temperature: i < hourlyTemps.length ? hourlyTemps[i] : 0,
          icon: look.icon,
          condition: look.condition,
          description: look.description,
          localDate: hourlyTimes[i].split('T').first,
          utcOffsetSeconds: offset,
          precipitationProbability:
              i < hourlyRainProb.length ? hourlyRainProb[i].round() : null,
          precipitationMm:
              i < hourlyRainMm.length ? hourlyRainMm[i].toDouble() : null,
          uvIndex: i < hourlyUv.length ? hourlyUv[i].toDouble() : null,
        ),
      );
    }

    final currentHour = _currentHourForecast(hourlyForecasts, current, offset);
    final uvIndex = asDoubleOrNull(current['uv_index']) ??
        currentHour?.uvIndex ??
        (dailyUv.isNotEmpty ? dailyUv.first.toDouble() : null);
    final rainProb = asIntOrNull(current['precipitation_probability']) ??
        currentHour?.precipitationProbability ??
        (dailyRainProb.isNotEmpty ? dailyRainProb.first.round() : null);
    final rainMm = asDoubleOrNull(current['precipitation']) ??
        asDoubleOrNull(current['rain']) ??
        currentHour?.precipitationMm;

    final weather = applyWeatherConsistency(
      Weather(
        id: weatherCode,
        condition: appearance.condition,
        cityName: place.displayName,
        description: appearance.description,
        icon: appearance.icon,
        temperature: currentTemp,
        feelsLike: asDouble(current['apparent_temperature']),
        wind: asDouble(current['wind_speed_10m']),
        tempMin: todayMin,
        tempMax: todayMax,
        humidity: asInt(current['relative_humidity_2m']),
        sunrise: sunrise,
        sunset: sunset,
        latitude: place.latitude,
        longitude: place.longitude,
        uf: place.uf,
        ibgeCode: place.ibgeCode,
        timezone: timezone,
        utcOffsetSeconds: offset,
        sources: const ['Open-Meteo'],
        isDay: isDay,
        uvIndex: uvIndex,
        precipitationProbability: rainProb,
        precipitationMm: rainMm,
      ),
    );

    final dailyForecasts = <Forecast>[];
    for (var i = 0; i < dailyTimes.length; i++) {
      final code = i < dailyCodes.length ? dailyCodes[i].toInt() : 3;
      final look = appearanceForWmo(code, isDay: true);
      var max = i < dailyMax.length ? dailyMax[i].toDouble() : 0.0;
      var min = i < dailyMin.length ? dailyMin[i].toDouble() : 0.0;
      if (i == 0) {
        if (max < currentTemp) max = currentTemp;
        if (min > currentTemp) min = currentTemp;
      }
      dailyForecasts.add(
        Forecast(
          dateTime: epochFromLocalIso('${dailyTimes[i]}T12:00', offset),
          temperature: max,
          tempMin: min,
          tempMax: max,
          icon: look.icon,
          condition: look.condition,
          description: look.description,
          localDate: dailyTimes[i],
          utcOffsetSeconds: offset,
          precipitationProbability:
              i < dailyRainProb.length ? dailyRainProb[i].round() : null,
          precipitationMm:
              i < dailyRainMm.length ? dailyRainMm[i].toDouble() : null,
          uvIndex: i < dailyUv.length ? dailyUv[i].toDouble() : null,
        ),
      );
    }

    return OpenMeteoSnapshot(
      weather: weather,
      hourly: hourlyForecasts,
      daily: dailyForecasts,
    );
  }

  Forecast? _currentHourForecast(
    List<Forecast> hourly,
    Map<String, dynamic> current,
    int offset,
  ) {
    final currentTime = current['time']?.toString();
    if (currentTime == null || hourly.isEmpty) {
      return hourly.isEmpty ? null : hourly.first;
    }
    final epoch = epochFromLocalIso(
      currentTime.length >= 16 ? currentTime.substring(0, 16) : currentTime,
      offset,
    );
    Forecast? best;
    var bestDelta = 1 << 30;
    for (final item in hourly) {
      final delta = (item.dateTime - epoch).abs();
      if (delta < bestDelta) {
        bestDelta = delta;
        best = item;
      }
    }
    return best;
  }

  List<String> _stringList(dynamic value) {
    if (value is List) return value.map((e) => e.toString()).toList();
    return const [];
  }

  List<num> _numList(dynamic value) {
    if (value is List) return value.map(asNum).toList();
    return const [];
  }
}
