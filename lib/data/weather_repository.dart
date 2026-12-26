import 'package:easyweather_v2/data/forecast_grouper.dart';
import 'package:easyweather_v2/data/http/weather_http_client.dart';
import 'package:easyweather_v2/data/location/geocoding_service.dart';
import 'package:easyweather_v2/data/model/forecast_model.dart';
import 'package:easyweather_v2/data/model/place.dart';
import 'package:easyweather_v2/data/model/weather_alert.dart';
import 'package:easyweather_v2/data/model/weather_model.dart';
import 'package:easyweather_v2/data/sources/cptec_source.dart';
import 'package:easyweather_v2/data/sources/inmet_source.dart';
import 'package:easyweather_v2/data/sources/met_norway_source.dart';
import 'package:easyweather_v2/data/sources/open_meteo_source.dart';

class WeatherSnapshot {
  const WeatherSnapshot({
    required this.weather,
    required this.hourly,
    required this.daily,
    required this.place,
  });

  final Weather weather;
  final List<Forecast> hourly;
  final List<Forecast> daily;
  final Place place;
}

class WeatherRepository {
  WeatherRepository({
    WeatherHttpClient? httpClient,
    GeocodingService? geocoding,
    OpenMeteoSource? openMeteo,
    MetNorwaySource? metNorway,
    InmetSource? inmet,
    CptecSource? cptec,
    DateTime Function()? clock,
  }) : _http = httpClient ?? WeatherHttpClient() {
    _geocoding = geocoding ?? GeocodingService(_http);
    _openMeteo = openMeteo ?? OpenMeteoSource(_http);
    _metNorway = metNorway ?? MetNorwaySource(_http);
    _inmet = inmet ?? InmetSource(_http);
    _cptec = cptec ?? CptecSource(_http);
    _clock = clock ?? DateTime.now;
  }

  final WeatherHttpClient _http;
  late final GeocodingService _geocoding;
  late final OpenMeteoSource _openMeteo;
  late final MetNorwaySource _metNorway;
  late final InmetSource _inmet;
  late final CptecSource _cptec;
  late final DateTime Function() _clock;

  WeatherSnapshot? _lastSnapshot;

  Future<Weather> getCurrentWeather(double lat, double lon) async {
    final place = await _geocoding.reverse(lat, lon);
    final snapshot = await loadPlace(place);
    return snapshot.weather;
  }

  Future<Weather> getWeatherByName({required String cityName}) async {
    final place = await _geocoding.resolveCity(cityName);
    final snapshot = await loadPlace(place);
    return snapshot.weather;
  }

  Future<List<List<Forecast>>> getForecast({
    String? cityName,
    Place? place,
  }) async {
    WeatherSnapshot snapshot;
    if (place != null) {
      snapshot = await loadPlace(place);
    } else if (_lastSnapshot != null &&
        (cityName == null ||
            cityName.isEmpty ||
            _lastSnapshot!.weather.cityName == cityName)) {
      snapshot = _lastSnapshot!;
    } else {
      final resolved = await _geocoding.resolveCity(cityName ?? '');
      snapshot = await loadPlace(resolved);
    }

    final grouped = groupForecasts(
      hourly: snapshot.hourly,
      daily: snapshot.daily,
      nowUtc: _clock().toUtc(),
      utcOffsetSeconds: snapshot.weather.utcOffsetSeconds,
    );
    return [grouped.todaysHourly, grouped.daily];
  }

  Future<WeatherSnapshot> loadPlace(Place place) async {
    OpenMeteoSnapshot? primary;
    Object? primaryError;
    try {
      primary = await _openMeteo.fetch(place);
    } catch (error) {
      primaryError = error;
    }

    if (primary == null) {
      try {
        primary = await _metNorway.fetch(place);
      } catch (fallbackError) {
        throw Exception(
          'Não foi possível obter a previsão agora. Verifique a conexão e tente de novo.',
        )._withCause(primaryError ?? fallbackError);
      }
    }

    var weather = primary.weather.copyWith(
      cityName: place.displayName,
      uf: place.uf,
      ibgeCode: place.ibgeCode,
      latitude: place.latitude,
      longitude: place.longitude,
    );
    var daily = primary.daily;
    final sources = [...weather.sources];

    final extras = await Future.wait([
      _safe(() => _inmet.fetchAlertsFor(place)),
      _safe(() => _inmet.fetchForecast(place)),
      _safe(() => _inmet.fetchNearestStation(place)),
      _safe(() => _cptec.fetchDaily(place)),
    ]);

    final alerts = extras[0] as List<WeatherAlert>? ?? const <WeatherAlert>[];
    final inmetForecast = extras[1] as InmetForecastEnrichment?;
    final station = extras[2] as InmetStationObservation?;
    final cptecDaily = extras[3] as List<Forecast>? ?? const <Forecast>[];

    if (alerts.isNotEmpty || inmetForecast != null || station != null) {
      sources.add('INMET');
    }
    if (cptecDaily.isNotEmpty) {
      sources.add('CPTEC/INPE');
    }

    if (inmetForecast != null) {
      weather = weather.copyWith(
        description: (inmetForecast.summary != null &&
                inmetForecast.summary!.trim().isNotEmpty)
            ? inmetForecast.summary
            : weather.description,
        tempMin: inmetForecast.tempMin ?? weather.tempMin,
        tempMax: inmetForecast.tempMax ?? weather.tempMax,
        humidity: inmetForecast.humidity ?? weather.humidity,
        sunrise: inmetForecast.sunrise ?? weather.sunrise,
        sunset: inmetForecast.sunset ?? weather.sunset,
      );
    }

    if (station != null && station.distanceKm <= 40) {
      weather = weather.copyWith(
        stationLabel: station.label,
        temperature: station.temperature ?? weather.temperature,
        humidity: station.humidity ?? weather.humidity,
        wind: station.wind ?? weather.wind,
      );
    }

    if (daily.isEmpty && cptecDaily.isNotEmpty) {
      daily = cptecDaily;
    }

    weather = weather.copyWith(
      alerts: alerts,
      sources: sources.toSet().toList(),
    );

    final snapshot = WeatherSnapshot(
      weather: weather,
      hourly: primary.hourly,
      daily: daily,
      place: place.copyWith(
        timezone: weather.timezone,
        utcOffsetSeconds: weather.utcOffsetSeconds,
      ),
    );
    _lastSnapshot = snapshot;
    return snapshot;
  }

  Future<T?> _safe<T>(Future<T> Function() task) async {
    try {
      return await task().timeout(const Duration(seconds: 10));
    } catch (_) {
      return null;
    }
  }
}

extension on Exception {
  Exception _withCause(Object cause) => Exception('$this ($cause)');
}
