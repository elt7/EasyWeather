import 'dart:convert';

import 'package:easyweather_v2/data/http/weather_http_client.dart';
import 'package:easyweather_v2/data/location/brazil_states.dart';
import 'package:easyweather_v2/data/location/geocoding_service.dart';
import 'package:easyweather_v2/data/location/text_normalize.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test('normalizes accents for Brazilian city search', () {
    expect(normalizeSearchText('Belém'), 'belem');
    expect(normalizeSearchText('São Paulo'), 'sao paulo');
    expect(normalizeSearchText('Macapá'), 'macapa');
  });

  test('parses city and UF disambiguation', () {
    final manaus = parseCityQuery('Manaus, AM');
    expect(manaus.city, 'Manaus');
    expect(manaus.uf, 'AM');

    final belem = parseCityQuery('Belém PA');
    expect(belem.city, 'Belém');
    expect(belem.uf, 'PA');
  });

  test('maps state names to UF', () {
    expect(ufFromStateName('Amazonas'), 'AM');
    expect(ufFromStateName('Pará'), 'PA');
    expect(utcOffsetSecondsForUf('AM'), -4 * 3600);
    expect(utcOffsetSecondsForUf('SP'), -3 * 3600);
  });

  test('does not attach another municipality coordinates to an IBGE match',
      () async {
    final client = MockClient((request) async {
      if (request.url.host.contains('ibge.gov.br')) {
        return http.Response(
          jsonEncode([
            {
              'id': 1302603,
              'nome': 'Manaus',
              'microrregiao': {
                'mesorregiao': {
                  'UF': {'sigla': 'AM', 'nome': 'Amazonas'}
                }
              }
            },
            {
              'id': 1300029,
              'nome': 'Alvarães',
              'microrregiao': {
                'mesorregiao': {
                  'UF': {'sigla': 'AM', 'nome': 'Amazonas'}
                }
              }
            },
          ]),
          200,
        );
      }
      if (request.url.host.contains('open-meteo.com')) {
        return http.Response(
          jsonEncode({
            'results': [
              {
                'name': 'Manaus',
                'latitude': -3.1,
                'longitude': -60.0,
                'admin1': 'Amazonas',
                'timezone': 'America/Manaus',
                'population': 2000000,
              }
            ]
          }),
          200,
        );
      }
      return http.Response('[]', 200);
    });

    final places =
        await GeocodingService(WeatherHttpClient(client: client)).searchCities(
      'Alvarães, AM',
    );
    expect(
      places.where((place) => place.name == 'Alvarães' && place.ibgeCode == '1300029'),
      isEmpty,
    );
    expect(places.any((place) => place.name == 'Manaus'), isTrue);
  });
}
