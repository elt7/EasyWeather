import 'dart:math' as math;

import 'package:easyweather_v2/data/forecast_grouper.dart';
import 'package:easyweather_v2/data/http/weather_http_client.dart';
import 'package:easyweather_v2/data/json_numbers.dart';
import 'package:easyweather_v2/data/location/text_normalize.dart';
import 'package:easyweather_v2/data/model/place.dart';
import 'package:easyweather_v2/data/model/weather_alert.dart';

class InmetForecastEnrichment {
  const InmetForecastEnrichment({
    this.summary,
    this.tempMin,
    this.tempMax,
    this.humidity,
    this.sunrise,
    this.sunset,
  });

  final String? summary;
  final double? tempMin;
  final double? tempMax;
  final int? humidity;
  final int? sunrise;
  final int? sunset;
}

class InmetStationObservation {
  const InmetStationObservation({
    required this.stationCode,
    required this.stationName,
    required this.distanceKm,
    this.temperature,
    this.humidity,
    this.wind,
  });

  final String stationCode;
  final String stationName;
  final double distanceKm;
  final double? temperature;
  final int? humidity;
  final double? wind;

  String get label {
    final distance = distanceKm.toStringAsFixed(0);
    return 'Estação INMET $stationName ($distance km)';
  }
}

class InmetSource {
  InmetSource(this._http);

  final WeatherHttpClient _http;
  List<Map<String, dynamic>>? _stations;

  Future<List<WeatherAlert>> fetchAlertsFor(Place place) async {
    final json = await _http.getJson(
      Uri.parse('https://apiprevmet3.inmet.gov.br/avisos/ativos'),
      timeout: const Duration(seconds: 10),
    );
    return parseAlerts(json, place);
  }

  List<WeatherAlert> parseAlerts(Map<String, dynamic> json, Place place) {
    final merged = <String, WeatherAlert>{};
    for (final bucket in ['hoje', 'futuro']) {
      final items = json[bucket];
      if (items is! List) continue;
      for (final raw in items) {
        if (raw is! Map) continue;
        final alert = _alertFromMap(Map<String, dynamic>.from(raw));
        if (alert == null) continue;
        if (!_matchesPlace(alert, raw, place)) continue;
        final previous = merged[alert.id];
        if (previous == null || alert.sequence >= previous.sequence) {
          merged[alert.id] = alert;
        }
      }
    }
    return merged.values.toList();
  }

  WeatherAlert? _alertFromMap(Map<String, dynamic> map) {
    if (map['encerrado'] == true) return null;
    final id = (map['id_aviso'] ?? map['id'])?.toString();
    if (id == null || id.isEmpty) return null;
    final geocodes = splitCsv(map['geocodes']?.toString() ?? '');
    return WeatherAlert(
      id: id,
      title: map['descricao']?.toString() ?? 'Aviso meteorológico',
      severity: map['severidade']?.toString() ?? '',
      colorHex: map['aviso_cor']?.toString() ?? '#FFFE00',
      states: map['estados']?.toString() ?? '',
      startLabel: _windowLabel(map['data_inicio'], map['hora_inicio']),
      endLabel: _windowLabel(map['data_fim'], map['hora_fim']),
      risks: _stringOrJoin(map['riscos']),
      instructions: _stringOrJoin(map['instrucoes']),
      municipalities: map['municipios']?.toString(),
      geocodes: geocodes,
      sequence: asInt(map['id_sequencia']),
    );
  }

  bool _matchesPlace(WeatherAlert alert, Map raw, Place place) {
    final ibge = place.ibgeCode;
    if (ibge != null && ibge.isNotEmpty && alert.geocodes.contains(ibge)) {
      return true;
    }
    final municipios = normalizeSearchText(alert.municipalities ?? '');
    final city = normalizeSearchText(place.name);
    if (city.isNotEmpty && municipios.contains(city)) {
      final uf = place.uf;
      if (uf == null || uf.isEmpty) return true;
      final rawMunicipios = alert.municipalities ?? '';
      if (rawMunicipios.toUpperCase().contains(' - $uf') ||
          rawMunicipios.toUpperCase().contains('-$uf')) {
        return true;
      }
    }
    return false;
  }

  Future<InmetForecastEnrichment?> fetchForecast(Place place) async {
    final code = place.ibgeCode;
    if (code == null || code.isEmpty) return null;
    final json = await _http.getJson(
      Uri.parse('https://apiprevmet3.inmet.gov.br/previsao/$code'),
      timeout: const Duration(seconds: 5),
    );
    return parseForecast(json, place);
  }

  InmetForecastEnrichment? parseForecast(
    Map<String, dynamic> json,
    Place place, {
    DateTime? nowUtc,
  }) {
    final city = json[place.ibgeCode] ?? json.values.cast<dynamic>().firstWhere(
          (value) => value is Map,
          orElse: () => null,
        );
    if (city is! Map) return null;
    final offset = place.utcOffsetSeconds ?? -3 * 3600;
    final localNow =
        (nowUtc ?? DateTime.now().toUtc()).add(Duration(seconds: offset));
    final dayKey =
        '${localNow.day.toString().padLeft(2, '0')}/${localNow.month.toString().padLeft(2, '0')}/${localNow.year}';
    final day = city[dayKey];
    if (day is! Map) return null;

    final periodName = localNow.hour < 12
        ? 'manha'
        : localNow.hour < 18
            ? 'tarde'
            : 'noite';
    final period = (day[periodName] is Map)
        ? Map<String, dynamic>.from(day[periodName] as Map)
        : _firstPeriod(day);
    if (period == null) return null;

    final humidityMax = asIntOrNull(period['umidade_max']);
    final humidityMin = asIntOrNull(period['umidade_min']);
    int? humidity;
    if (humidityMax != null && humidityMin != null) {
      humidity = ((humidityMax + humidityMin) / 2).round();
    } else {
      humidity = humidityMax ?? humidityMin;
    }

    return InmetForecastEnrichment(
      summary: period['resumo']?.toString(),
      tempMin: asDoubleOrNull(period['temp_min']),
      tempMax: asDoubleOrNull(period['temp_max']),
      humidity: humidity,
      sunrise: _clockToEpoch(period['nascer']?.toString(), localNow, offset),
      sunset: _clockToEpoch(period['ocaso']?.toString(), localNow, offset),
    );
  }

  Future<InmetStationObservation?> fetchNearestStation(Place place) async {
    final stations = await _loadStations();
    if (stations.isEmpty) return null;

    Map<String, dynamic>? nearest;
    var best = double.infinity;
    for (final station in stations) {
      if (station['CD_SITUACAO']?.toString() != 'Operante') continue;
      final lat = asDoubleOrNull(station['VL_LATITUDE']);
      final lon = asDoubleOrNull(station['VL_LONGITUDE']);
      if (lat == null || lon == null) continue;
      final distance = haversineKm(place.latitude, place.longitude, lat, lon);
      if (distance < best) {
        best = distance;
        nearest = station;
      }
    }
    if (nearest == null) return null;

    final code = nearest['CD_ESTACAO']?.toString() ?? '';
    double? temperature;
    int? humidity;
    double? wind;
    try {
      final today = DateTime.now().toUtc();
      final stamp =
          '${today.year.toString().padLeft(4, '0')}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}';
      final data = await _http.getJsonAny(
        Uri.parse(
          'https://apitempo.inmet.gov.br/estacao/$stamp/$stamp/$code',
        ),
        timeout: const Duration(seconds: 4),
      );
      if (data is List && data.isNotEmpty && data.last is Map) {
        final last = Map<String, dynamic>.from(data.last as Map);
        temperature = asDoubleOrNull(last['TEM_INS']);
        humidity = asIntOrNull(last['UMD_INS']);
        wind = asDoubleOrNull(last['VEN_VEL']);
      }
    } catch (_) {
      // Observation endpoints can be empty or token-gated; station identity
      // is still useful enrichment.
    }

    return InmetStationObservation(
      stationCode: code,
      stationName: nearest['DC_NOME']?.toString() ?? code,
      distanceKm: best,
      temperature: temperature,
      humidity: humidity,
      wind: wind,
    );
  }

  Future<List<Map<String, dynamic>>> _loadStations() async {
    if (_stations != null) return _stations!;
    final data = await _http.getJsonAny(
      Uri.parse('https://apitempo.inmet.gov.br/estacoes/T'),
      timeout: const Duration(seconds: 5),
    );
    if (data is! List) return const [];
    _stations = data
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
    return _stations!;
  }

  Map<String, dynamic>? _firstPeriod(Map day) {
    for (final key in ['manha', 'tarde', 'noite']) {
      if (day[key] is Map) return Map<String, dynamic>.from(day[key] as Map);
    }
    return null;
  }

  int? _clockToEpoch(String? clock, DateTime localNow, int offset) {
    if (clock == null || clock.isEmpty) return null;
    final match = RegExp(r'(\d{1,2})h(\d{2})').firstMatch(clock);
    if (match == null) return null;
    final iso =
        '${localNow.year.toString().padLeft(4, '0')}-${localNow.month.toString().padLeft(2, '0')}-${localNow.day.toString().padLeft(2, '0')}T${match.group(1)!.padLeft(2, '0')}:${match.group(2)}';
    return epochFromLocalIso(iso, offset);
  }

  String _windowLabel(dynamic date, dynamic hour) {
    final raw = date?.toString() ?? '';
    final parsed = DateTime.tryParse(raw);
    final day = parsed == null
        ? raw
        : '${parsed.day.toString().padLeft(2, '0')}/${parsed.month.toString().padLeft(2, '0')}';
    final clock = hour?.toString() ?? '';
    if (clock.isEmpty) return day;
    return '$day $clock';
  }

  String? _stringOrJoin(dynamic value) {
    if (value == null) return null;
    if (value is List) return value.map((e) => e.toString()).join(' ');
    return value.toString();
  }
}

List<String> splitCsv(String value) {
  if (value.trim().isEmpty) return const [];
  return value
      .split(',')
      .map((e) => e.trim())
      .where((e) => e.isNotEmpty)
      .toList();
}

double haversineKm(double lat1, double lon1, double lat2, double lon2) {
  const earth = 6371.0;
  final dLat = _rad(lat2 - lat1);
  final dLon = _rad(lon2 - lon1);
  final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
      math.cos(_rad(lat1)) *
          math.cos(_rad(lat2)) *
          math.sin(dLon / 2) *
          math.sin(dLon / 2);
  return 2 * earth * math.asin(math.sqrt(a));
}

double _rad(double deg) => deg * math.pi / 180.0;
