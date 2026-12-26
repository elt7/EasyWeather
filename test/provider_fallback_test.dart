import 'dart:convert';

import 'package:easyweather_v2/data/http/weather_http_client.dart';
import 'package:easyweather_v2/data/location/geocoding_service.dart';
import 'package:easyweather_v2/data/model/place.dart';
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
      'timezone': 'America/Manaus',
      'current': {
        'temperature_2m': 26,
        'relative_humidity_2m': 90,
        'apparent_temperature': 31,
        'weather_code': 80,
        'wind_speed_10m': 1,
        'is_day': 1,
      },
      'hourly': {
        'time': ['2026-12-26T12:00', '2026-12-26T13:00'],
        'temperature_2m': [26, 27],
        'weather_code': [80, 81],
        'is_day': [1, 1],
      },
      'daily': {
        'time': ['2026-12-26', '2026-12-27'],
        'weather_code': [80, 3],
        'temperature_2m_max': [28, 30],
        'temperature_2m_min': [24, 25],
        'sunrise': ['2026-12-26T05:51'],
        'sunset': ['2026-12-26T18:09'],
      },
    };

Map<String, dynamic> _metBody() => {
      'properties': {
        'timeseries': [
          {
            'time': '2026-12-26T16:00:00Z',
            'data': {
              'instant': {
                'details': {
                  'air_temperature': 25.6,
                  'relative_humidity': 92,
                  'wind_speed': 0.8,
                }
              },
              'next_1_hours': {
                'summary': {'symbol_code': 'heavyrain'}
              }
            }
          }
        ]
      }
    };

void main() {
  const place = Place(
    name: 'Manaus',
    uf: 'AM',
    latitude: -3.10,
    longitude: -60.02,
    ibgeCode: '1302603',
    utcOffsetSeconds: -4 * 3600,
  );

  test('Open-Meteo parser accepts integer JSON numbers', () {
    final source = OpenMeteoSource(
      WeatherHttpClient(client: MockClient((_) async => http.Response('{}', 500))),
    );
    final snapshot = source.parse(_openMeteoBody(), place);
    expect(snapshot.weather.temperature, 26);
    expect(snapshot.weather.icon, '09d');
    expect(snapshot.daily, hasLength(2));
    expect(snapshot.weather.utcOffsetSeconds, -14400);
  });

  test('falls back to MET Norway when Open-Meteo fails', () async {
    final client = MockClient((request) async {
      final host = request.url.host;
      if (host.contains('open-meteo.com') &&
          request.url.path.contains('forecast')) {
        return http.Response('unavailable', 503);
      }
      if (host.contains('met.no')) {
        return http.Response(jsonEncode(_metBody()), 200);
      }
      return http.Response('{}', 404);
    });
    final httpClient = WeatherHttpClient(client: client);
    final repo = WeatherRepository(
      httpClient: httpClient,
      geocoding: GeocodingService(httpClient),
      openMeteo: OpenMeteoSource(httpClient),
      metNorway: MetNorwaySource(httpClient),
      inmet: InmetSource(httpClient),
      cptec: CptecSource(httpClient),
      clock: () => DateTime.utc(2026, 12, 26, 16, 15),
    );

    final snapshot = await repo.loadPlace(place);
    expect(snapshot.weather.sources, contains('MET Norway'));
    expect(snapshot.weather.temperature, 25.6);
    expect(snapshot.weather.cityName, 'Manaus, AM');
  });

  test('uses Open-Meteo when it succeeds and ignores slow official extras',
      () async {
    final client = MockClient((request) async {
      if (request.url.host.contains('open-meteo.com')) {
        return http.Response(jsonEncode(_openMeteoBody()), 200);
      }
      return http.Response('timeout', 504);
    });
    final httpClient = WeatherHttpClient(client: client);
    final repo = WeatherRepository(
      httpClient: httpClient,
      openMeteo: OpenMeteoSource(httpClient),
      metNorway: MetNorwaySource(httpClient),
      inmet: InmetSource(httpClient),
      cptec: CptecSource(httpClient),
    );

    final snapshot = await repo.loadPlace(place);
    expect(snapshot.weather.sources.first, 'Open-Meteo');
    expect(snapshot.weather.temperature, 26);
    expect(snapshot.hourly, isNotEmpty);
  });

  test('does not replace local weather with a distant INMET station', () async {
    final client = MockClient((request) async {
      if (request.url.host.contains('open-meteo.com')) {
        return http.Response(jsonEncode(_openMeteoBody()), 200);
      }
      if (request.url.path.contains('/estacoes/T')) {
        return http.Response(
          jsonEncode([
            {
              'CD_SITUACAO': 'Operante',
              'CD_ESTACAO': 'A999',
              'DC_NOME': 'ESTACAO LONGE',
              'VL_LATITUDE': '-10.0',
              'VL_LONGITUDE': '-50.0',
            }
          ]),
          200,
        );
      }
      if (request.url.path.contains('/estacao/')) {
        return http.Response(
          jsonEncode([
            {'TEM_INS': 11.0, 'UMD_INS': 40, 'VEN_VEL': 9.0}
          ]),
          200,
        );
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
    );

    final snapshot = await repo.loadPlace(place);
    expect(snapshot.weather.temperature, 26);
    expect(snapshot.weather.humidity, 90);
    expect(snapshot.weather.stationLabel, isNull);
  });

  test('parses CPTEC XML forecast', () {
    final source = CptecSource(
      WeatherHttpClient(client: MockClient((_) async => http.Response('', 500))),
    );
    const xml =
        "<?xml version='1.0' encoding='ISO-8859-1'?><cidade><nome>Manaus</nome><uf>AM</uf><previsao><dia>2026-12-26</dia><tempo>ci</tempo><maxima>32</maxima><minima>25</minima><iuv>0.0</iuv></previsao></cidade>";
    final daily = source.parseForecastXml(xml, utcOffsetSeconds: -4 * 3600);
    expect(daily, hasLength(1));
    expect(daily.first.tempMax, 32);
    expect(daily.first.description, 'Chuvas isoladas');
  });
}
