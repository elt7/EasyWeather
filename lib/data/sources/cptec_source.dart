import 'package:easyweather_v2/data/http/weather_http_client.dart';
import 'package:easyweather_v2/data/json_numbers.dart';
import 'package:easyweather_v2/data/location/text_normalize.dart';
import 'package:easyweather_v2/data/mapping/weather_codes.dart';
import 'package:easyweather_v2/data/model/forecast_model.dart';
import 'package:easyweather_v2/data/model/place.dart';

class CptecCity {
  const CptecCity({required this.id, required this.name, required this.uf});

  final String id;
  final String name;
  final String uf;
}

class CptecSource {
  CptecSource(this._http);

  final WeatherHttpClient _http;

  Future<List<Forecast>> fetchDaily(Place place) async {
    final city = await resolveCity(place);
    if (city == null) return const [];
    try {
      final xml = await _http.getText(
        Uri.parse(
          'https://servicos.cptec.inpe.br/XML/cidade/7dias/${city.id}/previsao.xml',
        ),
        timeout: const Duration(seconds: 5),
      );
      return parseForecastXml(xml, utcOffsetSeconds: place.utcOffsetSeconds ?? -3 * 3600);
    } catch (_) {
      return _fetchBrasilApi(city, place);
    }
  }

  Future<CptecCity?> resolveCity(Place place) async {
    try {
      final xml = await _http.getText(
        Uri.https('servicos.cptec.inpe.br', '/XML/listaCidades', {
          'city': _stripAccents(place.name),
        }),
        timeout: const Duration(seconds: 5),
      );
      final cities = parseCityXml(xml);
      final uf = place.uf?.toUpperCase();
      final exact = cities.where((c) {
        final sameName =
            normalizeSearchText(c.name) == normalizeSearchText(place.name);
        final sameUf = uf == null || uf.isEmpty || c.uf.toUpperCase() == uf;
        return sameName && sameUf;
      });
      if (exact.isNotEmpty) return exact.first;
      if (cities.isNotEmpty) return cities.first;
    } catch (_) {
      // Fall through to BrasilAPI, which mirrors CPTEC city codes.
    }

    try {
      final data = await _http.getJsonAny(
        Uri.parse(
          'https://brasilapi.com.br/api/cptec/v1/cidade/${Uri.encodeComponent(place.name)}',
        ),
        timeout: const Duration(seconds: 5),
      );
      if (data is List) {
        for (final raw in data) {
          if (raw is! Map) continue;
          final city = CptecCity(
            id: raw['id'].toString(),
            name: raw['nome']?.toString() ?? place.name,
            uf: raw['estado']?.toString() ?? '',
          );
          if (place.uf == null ||
              city.uf.toUpperCase() == place.uf!.toUpperCase()) {
            return city;
          }
        }
      }
    } catch (_) {}
    return null;
  }

  List<CptecCity> parseCityXml(String xml) {
    final cities = <CptecCity>[];
    final blocks = RegExp(r'<cidade>(.*?)</cidade>', dotAll: true).allMatches(xml);
    for (final block in blocks) {
      final body = block.group(1)!;
      final name = _tag(body, 'nome');
      final uf = _tag(body, 'uf');
      final id = _tag(body, 'id');
      if (name != null && id != null) {
        cities.add(CptecCity(id: id, name: name, uf: uf ?? ''));
      }
    }
    return cities;
  }

  List<Forecast> parseForecastXml(
    String xml, {
    required int utcOffsetSeconds,
  }) {
    final forecasts = <Forecast>[];
    final blocks =
        RegExp(r'<previsao>(.*?)</previsao>', dotAll: true).allMatches(xml);
    for (final block in blocks) {
      final body = block.group(1)!;
      final day = _tag(body, 'dia');
      if (day == null) continue;
      final tempo = _tag(body, 'tempo') ?? 'nd';
      final look = appearanceForCptec(tempo);
      final max = asDouble(_tag(body, 'maxima'));
      final min = asDouble(_tag(body, 'minima'));
      forecasts.add(
        Forecast(
          dateTime: _epochNoon(day, utcOffsetSeconds),
          temperature: max,
          tempMin: min,
          tempMax: max,
          icon: look.icon,
          condition: look.condition,
          description: look.description,
          localDate: day,
          utcOffsetSeconds: utcOffsetSeconds,
        ),
      );
    }
    return forecasts;
  }

  Future<List<Forecast>> _fetchBrasilApi(CptecCity city, Place place) async {
    try {
      final data = await _http.getJson(
        Uri.parse(
          'https://brasilapi.com.br/api/cptec/v1/clima/previsao/${city.id}/6',
        ),
        timeout: const Duration(seconds: 5),
      );
      return parseBrasilApi(data, place.utcOffsetSeconds ?? -3 * 3600);
    } catch (_) {
      return const [];
    }
  }

  List<Forecast> parseBrasilApi(Map<String, dynamic> json, int offset) {
    final items = json['clima'];
    if (items is! List) return const [];
    final forecasts = <Forecast>[];
    for (final raw in items) {
      if (raw is! Map) continue;
      final day = raw['data']?.toString();
      if (day == null) continue;
      final look = appearanceForCptec(raw['condicao']?.toString() ?? 'nd');
      final max = asDouble(raw['max']);
      final min = asDouble(raw['min']);
      forecasts.add(
        Forecast(
          dateTime: _epochNoon(day, offset),
          temperature: max,
          tempMin: min,
          tempMax: max,
          icon: look.icon,
          condition: look.condition,
          description: raw['condicao_desc']?.toString() ?? look.description,
          localDate: day,
          utcOffsetSeconds: offset,
        ),
      );
    }
    return forecasts;
  }

  String? _tag(String body, String tag) {
    final match = RegExp('<$tag>(.*?)</$tag>', dotAll: true).firstMatch(body);
    return match?.group(1)?.trim();
  }

  int _epochNoon(String day, int offset) {
    return DateTime.parse('${day}T12:00:00Z')
            .subtract(Duration(seconds: offset))
            .millisecondsSinceEpoch ~/
        1000;
  }

  String _stripAccents(String value) => normalizeSearchText(value);
}
