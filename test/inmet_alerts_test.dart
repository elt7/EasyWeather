import 'package:easyweather_v2/data/model/place.dart';
import 'package:easyweather_v2/data/sources/inmet_source.dart';
import 'package:easyweather_v2/data/http/weather_http_client.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  final source = InmetSource(
    WeatherHttpClient(client: MockClient((_) async => http.Response('{}', 200))),
  );

  const macapa = Place(
    name: 'Macapá',
    uf: 'AP',
    latitude: 0.03,
    longitude: -51.05,
    ibgeCode: '1600303',
  );

  const manaus = Place(
    name: 'Manaus',
    uf: 'AM',
    latitude: -3.1,
    longitude: -60.0,
    ibgeCode: '1302603',
  );

  final payload = {
    'hoje': [
      {
        'id_aviso': 28976,
        'id_sequencia': 1,
        'descricao': 'Chuvas Intensas',
        'severidade': 'Perigo Potencial',
        'aviso_cor': '#FFFE00',
        'estados': 'Amapá',
        'geocodes': '1600105,1600303,1600501',
        'municipios':
            'Amapá - AP (1600105),Macapá - AP (1600303),Oiapoque - AP (1600501)',
        'data_inicio': '2026-12-26T00:00:00.000Z',
        'hora_inicio': '00:00',
        'data_fim': '2026-12-26T00:00:00.000Z',
        'hora_fim': '23:59',
        'riscos': ['Chuva forte'],
        'instrucoes': ['Evite áreas alagadas'],
        'encerrado': false,
      }
    ],
    'futuro': [
      {
        'id_aviso': 28976,
        'id_sequencia': 2,
        'descricao': 'Chuvas Intensas',
        'severidade': 'Perigo',
        'aviso_cor': '#FF8C00',
        'estados': 'Amapá',
        'geocodes': '1600303',
        'municipios': 'Macapá - AP (1600303)',
        'data_inicio': '2026-12-26T00:00:00.000Z',
        'hora_inicio': '00:00',
        'data_fim': '2026-12-27T00:00:00.000Z',
        'hora_fim': '12:00',
        'riscos': 'Alagamentos',
        'instrucoes': 'Acompanhe os avisos',
        'encerrado': false,
      }
    ],
  };

  test('parses INMET alerts and matches IBGE geocodes', () {
    final alerts = source.parseAlerts(payload, macapa);
    expect(alerts, hasLength(1));
    expect(alerts.first.title, 'Chuvas Intensas');
    expect(alerts.first.sequence, 2);
    expect(alerts.first.severity, 'Perigo');
    expect(alerts.first.geocodes, contains('1600303'));
  });

  test('does not attach alerts from another municipality', () {
    expect(source.parseAlerts(payload, manaus), isEmpty);
  });

  test('splitCsv keeps geocode strings intact', () {
    expect(splitCsv('1600105,1600303'), ['1600105', '1600303']);
  });

  test('parses INMET municipal forecast without icon payloads', () {
    final enrichment = source.parseForecast(
      {
        '1302603': {
          '26/12/2026': {
            'manha': {
              'resumo': 'Muitas nuvens com pancadas de chuva isoladas',
              'temp_max': 32,
              'temp_min': 27,
              'umidade_max': 100,
              'umidade_min': 80,
              'nascer': '05h54',
              'ocaso': '18h10',
            },
            'tarde': {
              'resumo': 'Pancadas de chuva',
              'temp_max': 31,
              'temp_min': 26,
              'umidade_max': 95,
              'umidade_min': 70,
              'nascer': '05h54',
              'ocaso': '18h10',
            },
          }
        }
      },
      manaus.copyWith(utcOffsetSeconds: -4 * 3600),
      nowUtc: DateTime.utc(2026, 12, 26, 16, 0), // 12:00 in Manaus -> tarde
    );

    expect(enrichment, isNotNull);
    expect(enrichment!.summary, 'Pancadas de chuva');
    expect(enrichment.tempMax, 31);
    expect(enrichment.humidity, 83);
  });
}
