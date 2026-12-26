import 'package:easyweather_v2/data/cache/weather_cache.dart';
import 'package:easyweather_v2/data/forecast_grouper.dart';
import 'package:easyweather_v2/data/http/weather_http_client.dart';
import 'package:easyweather_v2/data/location/geocoding_service.dart';
import 'package:easyweather_v2/data/model/forecast_model.dart';
import 'package:easyweather_v2/data/model/place.dart';
import 'package:easyweather_v2/data/model/weather_alert.dart';
import 'package:easyweather_v2/data/model/weather_model.dart';
import 'package:easyweather_v2/data/model/weather_snapshot.dart';
import 'package:easyweather_v2/data/sources/air_quality_source.dart';
import 'package:easyweather_v2/data/sources/cptec_source.dart';
import 'package:easyweather_v2/data/sources/inmet_source.dart';
import 'package:easyweather_v2/data/sources/met_norway_source.dart';
import 'package:easyweather_v2/data/sources/open_meteo_source.dart';
import 'package:easyweather_v2/data/weather_consistency.dart';

export 'package:easyweather_v2/data/model/weather_snapshot.dart';

class WeatherRepository {
  WeatherRepository({
    WeatherHttpClient? httpClient,
    GeocodingService? geocoding,
    OpenMeteoSource? openMeteo,
    MetNorwaySource? metNorway,
    InmetSource? inmet,
    CptecSource? cptec,
    AirQualitySource? airQuality,
    WeatherCache? cache,
    DateTime Function()? clock,
  }) : _http = httpClient ?? WeatherHttpClient() {
    _geocoding = geocoding ?? GeocodingService(_http);
    _openMeteo = openMeteo ?? OpenMeteoSource(_http);
    _metNorway = metNorway ?? MetNorwaySource(_http);
    _inmet = inmet ?? InmetSource(_http);
    _cptec = cptec ?? CptecSource(_http);
    _airQuality = airQuality ?? AirQualitySource(_http);
    _cache = cache;
    _clock = clock ?? DateTime.now;
  }

  final WeatherHttpClient _http;
  late final GeocodingService _geocoding;
  late final OpenMeteoSource _openMeteo;
  late final MetNorwaySource _metNorway;
  late final InmetSource _inmet;
  late final CptecSource _cptec;
  late final AirQualitySource _airQuality;
  late final WeatherCache? _cache;
  late final DateTime Function() _clock;

  WeatherSnapshot? _lastSnapshot;

  WeatherSnapshot? get lastSnapshot => _lastSnapshot;

  Future<WeatherSnapshot?> readCache() async {
    final cached = await _cache?.read();
    if (cached != null) _lastSnapshot = cached;
    return cached;
  }

  Future<void> persist(WeatherSnapshot snapshot) async {
    _lastSnapshot = snapshot;
    await _cache?.write(snapshot);
  }

  Future<Place> reverseGeocode(double lat, double lon) {
    return _geocoding.reverse(lat, lon);
  }

  Future<Place> resolveCity(String cityName) {
    return _geocoding.resolveCity(cityName);
  }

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
      snapshot = _lastSnapshot != null &&
              _samePlace(_lastSnapshot!.place, place)
          ? _lastSnapshot!
          : await loadPlace(place);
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
    return [grouped.todaysHourly, grouped.week];
  }

  /// Fast path: Open-Meteo (or MET Norway) only. Official extras are loaded later.
  Future<WeatherSnapshot> loadPrimary(Place place) async {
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

    var weather = applyWeatherConsistency(
      primary.weather.copyWith(
        cityName: place.displayName,
        uf: place.uf,
        ibgeCode: place.ibgeCode,
        latitude: place.latitude,
        longitude: place.longitude,
      ),
    );
    final daily = clampTodayDailyForecast(daily: primary.daily, weather: weather);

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

  /// Slow official Brazilian sources + air quality. Never throws.
  Future<WeatherSnapshot> enrich(WeatherSnapshot snapshot) async {
    var weather = snapshot.weather;
    var daily = snapshot.daily;
    final place = snapshot.place;
    final sources = [...weather.sources];

    final extras = await Future.wait([
      _safe(() => _inmet.fetchAlertsFor(place)),
      _safe(() => _inmet.fetchForecast(place)),
      _safe(() => _inmet.fetchNearestStation(place)),
      _safe(() => _cptec.fetchDaily(place)),
      _safe(() => _airQuality.fetch(place)),
    ]);

    final alerts = extras[0] as List<WeatherAlert>? ?? const <WeatherAlert>[];
    final inmetForecast = extras[1] as InmetForecastEnrichment?;
    final station = extras[2] as InmetStationObservation?;
    final cptecDaily = extras[3] as List<Forecast>? ?? const <Forecast>[];
    final airQuality = extras[4] as AirQualityReading?;

    if (alerts.isNotEmpty || inmetForecast != null || station != null) {
      if (!sources.contains('INMET')) sources.add('INMET');
    }
    if (cptecDaily.isNotEmpty && !sources.contains('CPTEC/INPE')) {
      sources.add('CPTEC/INPE');
    }
    if (airQuality != null && !sources.contains('Open-Meteo AQI')) {
      sources.add('Open-Meteo AQI');
    }

    if (inmetForecast != null) {
      weather = weather.copyWith(
        description: (inmetForecast.summary != null &&
                inmetForecast.summary!.trim().isNotEmpty)
            ? inmetForecast.summary
            : weather.description,
        humidity: inmetForecast.humidity ?? weather.humidity,
        sunrise: inmetForecast.sunrise ?? weather.sunrise,
        sunset: inmetForecast.sunset ?? weather.sunset,
      );
    } else if (cptecDaily.isNotEmpty &&
        (cptecDaily.first.description ?? '').trim().isNotEmpty) {
      weather = weather.copyWith(description: cptecDaily.first.description);
    }

    if (station != null && station.distanceKm <= 40) {
      weather = weather.copyWith(
        stationLabel: station.label,
        temperature: station.temperature ?? weather.temperature,
        humidity: station.humidity ?? weather.humidity,
        wind: station.wind ?? weather.wind,
      );
    }

    if (airQuality != null) {
      weather = weather.copyWith(
        airQualityIndex: airQuality.europeanAqi,
        airQualityLabel: airQuality.label,
        uvIndex: weather.uvIndex ?? airQuality.uvIndex,
      );
    }

    if (daily.isEmpty && cptecDaily.isNotEmpty) {
      daily = cptecDaily;
    }

    weather = applyWeatherConsistency(
      weather.copyWith(
        alerts: alerts,
        sources: sources.toSet().toList(),
      ),
    );
    daily = clampTodayDailyForecast(daily: daily, weather: weather);

    final enriched = WeatherSnapshot(
      weather: weather,
      hourly: snapshot.hourly,
      daily: daily,
      place: snapshot.place,
    );
    _lastSnapshot = enriched;
    return enriched;
  }

  Future<WeatherSnapshot> loadPlace(Place place) async {
    final primary = await loadPrimary(place);
    final snapshot = await enrich(primary);
    await persist(snapshot);
    return snapshot;
  }

  ForecastBundle groupedForecast(WeatherSnapshot snapshot) {
    return groupForecasts(
      hourly: snapshot.hourly,
      daily: snapshot.daily,
      nowUtc: _clock().toUtc(),
      utcOffsetSeconds: snapshot.weather.utcOffsetSeconds,
    );
  }

  Future<T?> _safe<T>(Future<T> Function() task) async {
    try {
      return await task().timeout(const Duration(seconds: 10));
    } catch (_) {
      return null;
    }
  }

  bool _samePlace(Place a, Place b) {
    return (a.latitude - b.latitude).abs() < 0.02 &&
        (a.longitude - b.longitude).abs() < 0.02;
  }
}

extension on Exception {
  Exception _withCause(Object cause) => Exception('$this ($cause)');
}
