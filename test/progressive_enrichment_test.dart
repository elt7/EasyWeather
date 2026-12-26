import 'dart:convert';

import 'package:easyweather_v2/data/http/weather_http_client.dart';
import 'package:easyweather_v2/data/model/place.dart';
import 'package:easyweather_v2/data/sources/air_quality_source.dart';
import 'package:easyweather_v2/data/sources/cptec_source.dart';
import 'package:easyweather_v2/data/sources/inmet_source.dart';
import 'package:easyweather_v2/data/sources/met_norway_source.dart';
import 'package:easyweather_v2/data/sources/open_meteo_source.dart';
import 'package:easyweather_v2/data/weather_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

Map<String, dynamic> _openMeteoBody() => {
      'utc_offset_seconds': -14400,
      'timezone': 'America/Porto_Velho',
      'current': {
        'temperature_2m': 34.8,
        'relative_humidity_2m': 85,
        'apparent_temperature': 39.8,
        'weather_code': 0,
        'wind_speed_10m': 3.1,
        'is_day': 1,
        'uv_index': 8.0,
        'precipitation_probability': 40,
        'precipitation': 0.2,
      },
      'hourly': {
        'time': ['2026-12-26T17:00'],
        'temperature_2m': [34.8],
        'weather_code': [0],
        'is_day': [1],
        'precipitation_probability': [40],
        'precipitation': [0.2],
        'uv_index': [8.0],
      },
      'daily': {
        'time': ['2026-12-26'],
        'weather_code': [0],
        'temperature_2m_max': [32],
        'temperature_2m_min': [24],
        'sunrise': ['2026-12-26T05:46'],
        'sunset': ['2026-12-26T18:30'],
      },
    };

void main() {
  const place = Place(
    name: 'Ji-Paraná',
    uf: 'RO',
    latitude: -10.88,
    longitude: -61.95,
    ibgeCode: '1100122',
    utcOffsetSeconds: -4 * 3600,
  );

  test('primary forecast returns before slow official extras finish', () async {
    var extrasStarted = false;
    final client = MockClient((request) async {
      if (request.url.host == 'api.open-meteo.com') {
        return http.Response(jsonEncode(_openMeteoBody()), 200);
      }
      extrasStarted = true;
      await Future<void>.delayed(const Duration(milliseconds: 250));
      return http.Response('{}', 504);
    });
    final httpClient = WeatherHttpClient(client: client);
    final repo = WeatherRepository(
      httpClient: httpClient,
      openMeteo: OpenMeteoSource(httpClient),
      metNorway: MetNorwaySource(httpClient),
      inmet: InmetSource(httpClient),
      cptec: CptecSource(httpClient),
      airQuality: AirQualitySource(httpClient),
    );

    final primary = await repo.loadPrimary(place);
    expect(primary.weather.sources, ['Open-Meteo']);
    expect(primary.weather.temperature, 34.8);
    expect(primary.weather.tempMax, greaterThanOrEqualTo(34.8));
    expect(extrasStarted, isFalse);

    final enriched = await repo.enrich(primary);
    expect(enriched.weather.temperature, 34.8);
    expect(extrasStarted, isTrue);
  });

  test('enrichment aligns icon with INMET text and adds air quality', () async {
    final client = MockClient((request) async {
      final host = request.url.host;
      final path = request.url.path;
      if (host == 'api.open-meteo.com') {
        return http.Response(jsonEncode(_openMeteoBody()), 200);
      }
      if (host.contains('air-quality-api.open-meteo.com')) {
        return http.Response(
          jsonEncode({
            'current': {'european_aqi': 22, 'uv_index': 7.5}
          }),
          200,
        );
      }
      if (path.contains('/previsao/')) {
        return http.Response(
          jsonEncode({
            '1100122': {
              '26/12/2026': {
                'tarde': {
                  'resumo':
                      'Muitas nuvens com pancadas de chuva e trovoadas isoladas',
                  'temp_min': 24,
                  'temp_max': 32,
                  'umidade_min': 70,
                  'umidade_max': 90,
                }
              }
            }
          }),
          200,
        );
      }
      if (path.contains('/avisos/ativos')) {
        return http.Response(jsonEncode({'hoje': [], 'futuro': []}), 200);
      }
      return http.Response('{}', 404);
    });
    final httpClient = WeatherHttpClient(client: client);
    final repo = WeatherRepository(
      httpClient: httpClient,
      openMeteo: OpenMeteoSource(httpClient),
      metNorway: MetNorwaySource(httpClient),
      inmet: InmetSource(httpClient),
      cptec: CptecSource(httpClient),
      airQuality: AirQualitySource(httpClient),
      clock: () => DateTime.utc(2026, 12, 26, 21, 0),
    );

    final primary = await repo.loadPrimary(place);
    expect(primary.weather.icon, '01d');

    final enriched = await repo.enrich(primary);
    expect(
      enriched.weather.description,
      contains('trovoadas isoladas'),
    );
    expect(enriched.weather.icon, '11d');
    expect(enriched.weather.tempMax, greaterThanOrEqualTo(34.8));
    expect(enriched.weather.airQualityIndex, 22);
    expect(enriched.weather.sources, contains('Open-Meteo AQI'));
  });
}
