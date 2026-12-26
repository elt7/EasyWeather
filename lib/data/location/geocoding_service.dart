import 'package:easyweather_v2/data/http/weather_http_client.dart';
import 'package:easyweather_v2/data/json_numbers.dart';
import 'package:easyweather_v2/data/location/brazil_states.dart';
import 'package:easyweather_v2/data/location/text_normalize.dart';
import 'package:easyweather_v2/data/model/place.dart';

class GeocodingService {
  GeocodingService(this._http);

  final WeatherHttpClient _http;
  List<_IbgeMunicipality>? _ibgeCache;

  Future<Place> resolveCity(String query) async {
    final results = await searchCities(query);
    if (results.isEmpty) {
      throw Exception('Não encontramos “$query”. Tente o nome da cidade e a UF, como Belém, PA.');
    }
    return results.first;
  }

  Future<List<Place>> searchCities(String query) async {
    final parsed = parseCityQuery(query);
    if (parsed.city.trim().isEmpty) return const [];

    final ibge = await _searchIbge(parsed);
    final openMeteo = await _searchOpenMeteo(parsed);
    final merged = <Place>[];

    for (final municipality in ibge) {
      final match = _bestOpenMeteoMatch(openMeteo, municipality);
      if (match != null) {
        merged.add(
          match.copyWith(
            name: municipality.name,
            uf: municipality.uf,
            stateName: municipality.stateName,
            ibgeCode: municipality.id,
          ),
        );
      }
    }

    for (final place in openMeteo) {
      final already = merged.any(
        (item) =>
            normalizeSearchText(item.name) == normalizeSearchText(place.name) &&
            item.uf == place.uf,
      );
      if (!already) merged.add(place);
    }

    if (merged.isEmpty) {
      merged.addAll(await _searchNominatim(parsed));
    }

    merged.sort((a, b) {
      final aExact =
          normalizeSearchText(a.name) == normalizeSearchText(parsed.city);
      final bExact =
          normalizeSearchText(b.name) == normalizeSearchText(parsed.city);
      if (aExact != bExact) return aExact ? -1 : 1;
      return (b.population ?? 0).compareTo(a.population ?? 0);
    });
    return merged;
  }

  Future<Place> reverse(double latitude, double longitude) async {
    final nominatim = await _reverseNominatim(latitude, longitude);
    if (nominatim != null) return _attachIbge(nominatim);

    final bigDataCloud = await _reverseBigDataCloud(latitude, longitude);
    if (bigDataCloud != null) return _attachIbge(bigDataCloud);

    return Place(
      name: 'Sua localização',
      latitude: latitude,
      longitude: longitude,
    );
  }

  Future<Place?> _reverseNominatim(double latitude, double longitude) async {
    try {
      final json = await _http.getJson(
        Uri.https('nominatim.openstreetmap.org', '/reverse', {
          'lat': latitude.toString(),
          'lon': longitude.toString(),
          'format': 'json',
          'addressdetails': '1',
          'accept-language': 'pt-BR',
        }),
        timeout: const Duration(seconds: 6),
      );
      final address = json['address'] as Map<String, dynamic>? ?? const {};
      final name = (address['city'] ??
              address['town'] ??
              address['municipality'] ??
              address['village'] ??
              address['county'])
          ?.toString();
      if (name == null || name.isEmpty) return null;
      final iso = address['ISO3166-2-lvl4']?.toString();
      final uf = iso != null && iso.contains('-')
          ? iso.split('-').last
          : ufFromStateName(address['state']?.toString());
      return Place(
        name: name,
        latitude: latitude,
        longitude: longitude,
        uf: uf,
        stateName: address['state']?.toString(),
        utcOffsetSeconds: utcOffsetSecondsForUf(uf),
      );
    } catch (_) {
      return null;
    }
  }

  Future<Place?> _reverseBigDataCloud(double latitude, double longitude) async {
    try {
      final json = await _http.getJson(
        Uri.https('api.bigdatacloud.net', '/data/reverse-geocode-client', {
          'latitude': latitude.toString(),
          'longitude': longitude.toString(),
          'localityLanguage': 'pt',
        }),
        timeout: const Duration(seconds: 6),
      );
      final name = (json['locality'] ?? json['city'])?.toString();
      if (name == null || name.isEmpty) return null;
      final iso = json['principalSubdivisionCode']?.toString();
      final uf = iso != null && iso.contains('-')
          ? iso.split('-').last
          : ufFromStateName(json['principalSubdivision']?.toString());
      return Place(
        name: name,
        latitude: latitude,
        longitude: longitude,
        uf: uf,
        stateName: json['principalSubdivision']?.toString(),
        utcOffsetSeconds: utcOffsetSecondsForUf(uf),
      );
    } catch (_) {
      return null;
    }
  }

  Future<Place> _attachIbge(Place place) async {
    final parsed = ParsedCityQuery(
      raw: place.displayName,
      city: place.name,
      uf: place.uf,
    );
    final matches = await _searchIbge(parsed);
    if (matches.isEmpty) return place;
    final best = matches.first;
    return place.copyWith(
      name: best.name,
      uf: best.uf,
      stateName: best.stateName,
      ibgeCode: best.id,
    );
  }

  Future<List<_IbgeMunicipality>> _searchIbge(ParsedCityQuery parsed) async {
    try {
      final all = await _loadIbge();
      final needle = normalizeSearchText(parsed.city);
      if (needle.isEmpty) return const [];
      final uf = parsed.uf?.toUpperCase();
      final matches = all.where((item) {
        if (uf != null && item.uf != uf) return false;
        final name = normalizeSearchText(item.name);
        return name == needle || name.startsWith(needle) || name.contains(needle);
      }).toList();
      matches.sort((a, b) {
        final aExact = normalizeSearchText(a.name) == needle;
        final bExact = normalizeSearchText(b.name) == needle;
        if (aExact != bExact) return aExact ? -1 : 1;
        return a.name.compareTo(b.name);
      });
      return matches.take(8).toList();
    } catch (_) {
      return const [];
    }
  }

  Future<List<_IbgeMunicipality>> _loadIbge() async {
    if (_ibgeCache != null) return _ibgeCache!;
    final data = await _http.getJsonAny(
      Uri.parse(
        'https://servicodados.ibge.gov.br/api/v1/localidades/municipios?orderBy=nome',
      ),
      timeout: const Duration(seconds: 8),
    );
    if (data is! List) return const [];
    _ibgeCache = data.whereType<Map>().map((raw) {
      final map = Map<String, dynamic>.from(raw);
      final uf = (((map['microrregiao'] as Map?)?['mesorregiao'] as Map?)?['UF']
              as Map?) ??
          const {};
      return _IbgeMunicipality(
        id: map['id'].toString(),
        name: map['nome']?.toString() ?? '',
        uf: uf['sigla']?.toString() ?? '',
        stateName: uf['nome']?.toString() ?? '',
      );
    }).toList();
    return _ibgeCache!;
  }

  Future<List<Place>> _searchOpenMeteo(ParsedCityQuery parsed) async {
    try {
      final json = await _http.getJson(
        Uri.https('geocoding-api.open-meteo.com', '/v1/search', {
          'name': parsed.city,
          'count': '10',
          'language': 'pt',
          'countryCode': 'BR',
          'format': 'json',
        }),
        timeout: const Duration(seconds: 6),
      );
      final results = json['results'];
      if (results is! List) return const [];
      final places = <Place>[];
      for (final raw in results) {
        if (raw is! Map) continue;
        final map = Map<String, dynamic>.from(raw);
        final uf = ufFromStateName(map['admin1']?.toString());
        if (parsed.uf != null && uf != parsed.uf) continue;
        places.add(
          Place(
            name: map['name']?.toString() ?? parsed.city,
            latitude: asDouble(map['latitude']),
            longitude: asDouble(map['longitude']),
            uf: uf,
            stateName: map['admin1']?.toString(),
            timezone: map['timezone']?.toString(),
            utcOffsetSeconds: utcOffsetSecondsForUf(uf),
            population: asIntOrNull(map['population']),
          ),
        );
      }
      return places;
    } catch (_) {
      return const [];
    }
  }

  Place? _bestOpenMeteoMatch(List<Place> places, _IbgeMunicipality municipality) {
    final needle = normalizeSearchText(municipality.name);
    final sameUf = places.where((p) => p.uf == municipality.uf).toList();
    for (final place in sameUf) {
      if (normalizeSearchText(place.name) == needle) return place;
    }
    for (final place in places) {
      if (normalizeSearchText(place.name) == needle) return place;
    }
    return sameUf.isNotEmpty ? sameUf.first : null;
  }

  Future<List<Place>> _searchNominatim(ParsedCityQuery parsed) async {
    try {
      final query = parsed.uf == null ? parsed.city : '${parsed.city}, ${parsed.uf}';
      final data = await _http.getJsonAny(
        Uri.https('nominatim.openstreetmap.org', '/search', {
          'q': query,
          'countrycodes': 'br',
          'format': 'json',
          'addressdetails': '1',
          'limit': '5',
          'accept-language': 'pt-BR',
        }),
        timeout: const Duration(seconds: 6),
      );
      if (data is! List) return const [];
      final places = <Place>[];
      for (final raw in data) {
        if (raw is! Map) continue;
        final address = raw['address'] as Map? ?? const {};
        final iso = address['ISO3166-2-lvl4']?.toString();
        final uf = iso != null && iso.contains('-')
            ? iso.split('-').last
            : ufFromStateName(address['state']?.toString());
        if (parsed.uf != null && uf != parsed.uf) continue;
        places.add(
          Place(
            name: (address['city'] ??
                    address['town'] ??
                    address['municipality'] ??
                    raw['name'] ??
                    parsed.city)
                .toString(),
            latitude: asDouble(raw['lat']),
            longitude: asDouble(raw['lon']),
            uf: uf,
            stateName: address['state']?.toString(),
            utcOffsetSeconds: utcOffsetSecondsForUf(uf),
          ),
        );
      }
      return places;
    } catch (_) {
      return const [];
    }
  }
}

class _IbgeMunicipality {
  const _IbgeMunicipality({
    required this.id,
    required this.name,
    required this.uf,
    required this.stateName,
  });

  final String id;
  final String name;
  final String uf;
  final String stateName;
}
