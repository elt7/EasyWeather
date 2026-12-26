import 'package:easyweather_v2/data/http/weather_http_client.dart';
import 'package:easyweather_v2/data/model/place.dart';
import 'package:easyweather_v2/data/sources/air_quality_source.dart';
import 'package:easyweather_v2/data/sources/open_meteo_source.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  const place = Place(
    name: 'Ji-Paraná',
    uf: 'RO',
    latitude: -10.88,
    longitude: -61.95,
  );

  test('parses rain probability, rain volume and UV from Open-Meteo', () {
    final source = OpenMeteoSource(
      WeatherHttpClient(client: MockClient((_) async => http.Response('{}', 500))),
    );
    final snapshot = source.parse({
      'utc_offset_seconds': -14400,
      'timezone': 'America/Porto_Velho',
      'current': {
        'time': '2026-12-26T17:00',
        'temperature_2m': 34.8,
        'relative_humidity_2m': 85,
        'apparent_temperature': 39.8,
        'weather_code': 95,
        'wind_speed_10m': 3.1,
        'is_day': 1,
        'precipitation': 1.4,
        'uv_index': 8.4,
        'precipitation_probability': 70,
      },
      'hourly': {
        'time': ['2026-12-26T17:00', '2026-12-26T18:00'],
        'temperature_2m': [34.8, 33.1],
        'weather_code': [95, 80],
        'is_day': [1, 0],
        'precipitation_probability': [70, 55],
        'precipitation': [1.4, 0.6],
        'uv_index': [8.4, 2.1],
      },
      'daily': {
        'time': ['2026-12-26', '2026-12-27'],
        'weather_code': [95, 80],
        'temperature_2m_max': [32, 33],
        'temperature_2m_min': [24, 23],
        'sunrise': ['2026-12-26T05:46'],
        'sunset': ['2026-12-26T18:30'],
        'uv_index_max': [9.1, 8.0],
        'precipitation_sum': [6.2, 3.1],
        'precipitation_probability_max': [80, 60],
      },
    }, place);

    expect(snapshot.weather.precipitationProbability, 70);
    expect(snapshot.weather.precipitationMm, 1.4);
    expect(snapshot.weather.uvIndex, 8.4);
    expect(snapshot.weather.tempMax, greaterThanOrEqualTo(34.8));
    expect(snapshot.hourly.first.precipitationProbability, 70);
    expect(snapshot.daily.first.uvIndex, 9.1);
    expect(snapshot.daily.first.precipitationMm, 6.2);
  });

  test('parses Open-Meteo air quality and falls back when payload is empty', () {
    final source = AirQualitySource(
      WeatherHttpClient(client: MockClient((_) async => http.Response('{}', 500))),
    );
    final reading = source.parse({
      'current': {
        'european_aqi': 28,
        'pm2_5': 7.4,
        'uv_index': 6.2,
      },
    });
    expect(reading, isNotNull);
    expect(reading!.europeanAqi, 28);
    expect(reading.label, 'Razoável');
    expect(source.parse({'current': {}}), isNull);
  });
}
