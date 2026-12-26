import 'package:easyweather_v2/data/forecast_grouper.dart';
import 'package:easyweather_v2/data/http/weather_http_client.dart';
import 'package:easyweather_v2/data/json_numbers.dart';
import 'package:easyweather_v2/data/location/brazil_states.dart';
import 'package:easyweather_v2/data/mapping/weather_codes.dart';
import 'package:easyweather_v2/data/model/forecast_model.dart';
import 'package:easyweather_v2/data/model/place.dart';
import 'package:easyweather_v2/data/model/weather_model.dart';
import 'package:easyweather_v2/data/solar.dart';
import 'package:easyweather_v2/data/sources/open_meteo_source.dart';

class MetNorwaySource {
  MetNorwaySource(this._http);

  final WeatherHttpClient _http;

  Future<OpenMeteoSnapshot> fetch(Place place) async {
    final uri = Uri.https(
      'api.met.no',
      '/weatherapi/locationforecast/2.0/compact',
      {
        'lat': place.latitude.toStringAsFixed(4),
        'lon': place.longitude.toStringAsFixed(4),
      },
    );
    final json = await _http.getJson(uri, timeout: const Duration(seconds: 8));
    return parse(json, place);
  }

  OpenMeteoSnapshot parse(Map<String, dynamic> json, Place place) {
    final offset =
        place.utcOffsetSeconds ?? utcOffsetSecondsForUf(place.uf);
    final properties = json['properties'] as Map<String, dynamic>? ?? const {};
    final series = properties['timeseries'] as List? ?? const [];
    if (series.isEmpty) {
      throw const FormatException('MET Norway sem série temporal');
    }

    final hourly = <Forecast>[];
    for (final raw in series) {
      if (raw is! Map) continue;
      final item = Map<String, dynamic>.from(raw);
      final time = DateTime.parse(item['time'].toString()).toUtc();
      final data = item['data'] as Map? ?? const {};
      final instant = (data['instant'] as Map?)?['details'] as Map? ?? const {};
      final next1 = data['next_1_hours'] as Map?;
      final next6 = data['next_6_hours'] as Map?;
      final symbol = (next1?['summary'] as Map?)?['symbol_code']?.toString() ??
          (next6?['summary'] as Map?)?['symbol_code']?.toString() ??
          'cloudy';
      final isDay = isDayFromMetSymbol(symbol);
      final wmo = wmoFromMetSymbol(symbol);
      final look = appearanceForWmo(wmo, isDay: isDay);
      hourly.add(
        Forecast(
          dateTime: time.millisecondsSinceEpoch ~/ 1000,
          temperature: asNum(instant['air_temperature']),
          icon: look.icon,
          condition: look.condition,
          description: look.description,
          localDate: localDateKeyFromEpoch(
            time.millisecondsSinceEpoch ~/ 1000,
            offset,
          ),
          utcOffsetSeconds: offset,
        ),
      );
    }

    final first = series.first as Map;
    final firstData = first['data'] as Map? ?? const {};
    final instant =
        (firstData['instant'] as Map?)?['details'] as Map? ?? const {};
    final symbol = ((firstData['next_1_hours'] as Map?)?['summary']
                as Map?)?['symbol_code']
            ?.toString() ??
        ((firstData['next_6_hours'] as Map?)?['summary'] as Map?)?['symbol_code']
            ?.toString() ??
        'cloudy';
    final look = appearanceForWmo(
      wmoFromMetSymbol(symbol),
      isDay: isDayFromMetSymbol(symbol),
    );

    final nowUtc = DateTime.now().toUtc();
    final todayKey = localDateKeyFromEpoch(
      nowUtc.millisecondsSinceEpoch ~/ 1000,
      offset,
    );
    final todayTemps = hourly
        .where((f) => f.localDate == todayKey)
        .map((f) => f.temperature.toDouble())
        .toList();
    final temp = asDouble(instant['air_temperature']);
    final humidity = asInt(instant['relative_humidity']);
    final wind = asDouble(instant['wind_speed']);
    final sun = approximateSunTimes(
      utcNow: nowUtc,
      latitude: place.latitude,
      longitude: place.longitude,
    );

    final weather = Weather(
      id: look.code,
      condition: look.condition,
      cityName: place.displayName,
      description: look.description,
      icon: look.icon,
      temperature: temp,
      feelsLike: temp,
      wind: wind,
      tempMin: todayTemps.isEmpty
          ? temp
          : todayTemps.reduce((a, b) => a < b ? a : b),
      tempMax: todayTemps.isEmpty
          ? temp
          : todayTemps.reduce((a, b) => a > b ? a : b),
      humidity: humidity,
      sunrise: sun.sunrise,
      sunset: sun.sunset,
      latitude: place.latitude,
      longitude: place.longitude,
      uf: place.uf,
      ibgeCode: place.ibgeCode,
      timezone: place.timezone ?? 'auto',
      utcOffsetSeconds: offset,
      sources: const ['MET Norway'],
    );

    final byDay = <String, List<Forecast>>{};
    for (final item in hourly) {
      byDay.putIfAbsent(item.localDate ?? '', () => []).add(item);
    }
    final daily = <Forecast>[];
    final keys = byDay.keys.where((k) => k.isNotEmpty).toList()..sort();
    for (final key in keys) {
      final items = byDay[key]!;
      final temps = items.map((e) => e.temperature.toDouble()).toList();
      items.sort((a, b) => severityRankForWmo(_codeFromIcon(b.icon))
          .compareTo(severityRankForWmo(_codeFromIcon(a.icon))));
      final representative = items.first;
      daily.add(
        Forecast(
          dateTime: epochFromLocalIso('${key}T12:00', offset),
          temperature: temps.reduce((a, b) => a > b ? a : b),
          tempMin: temps.reduce((a, b) => a < b ? a : b),
          tempMax: temps.reduce((a, b) => a > b ? a : b),
          icon: representative.icon.replaceAll('n', 'd'),
          condition: representative.condition,
          description: representative.description,
          localDate: key,
          utcOffsetSeconds: offset,
        ),
      );
    }

    return OpenMeteoSnapshot(weather: weather, hourly: hourly, daily: daily);
  }

  int _codeFromIcon(String icon) {
    if (icon.startsWith('11')) return 95;
    if (icon.startsWith('09') || icon.startsWith('10')) return 63;
    if (icon.startsWith('13')) return 71;
    if (icon.startsWith('50')) return 45;
    if (icon.startsWith('04')) return 3;
    return 1;
  }
}
