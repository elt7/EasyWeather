import 'package:bloc/bloc.dart';
import 'package:easyweather_v2/data/model/forecast_model.dart';
import 'package:easyweather_v2/data/model/place.dart';
import 'package:easyweather_v2/data/model/weather_model.dart';
import 'package:easyweather_v2/data/weather_repository.dart';
import 'package:equatable/equatable.dart';
import 'package:geolocator/geolocator.dart';

part 'current_weather_event.dart';
part 'current_weather_state.dart';

class CurrentWeatherBloc
    extends Bloc<CurrentWeatherEvent, CurrentWeatherState> {
  CurrentWeatherBloc({WeatherRepository? weatherRepository})
      : weatherRepository = weatherRepository ?? WeatherRepository(),
        super(CurrentWeatherInitialS()) {
    on<GetCurrentWeatherE>(_currentWeatherHandler);
    on<RefreshWeatherE>(_refreshHandler);
    on<GetCurrentWeatherByNameE>(_currentWeatherByNameHandler);
    on<GetWeatherForPlaceE>(_placeHandler);
  }

  final WeatherRepository weatherRepository;
  int _requestId = 0;
  bool _usingGps = true;

  Future<void> _currentWeatherHandler(
    GetCurrentWeatherE event,
    Emitter<CurrentWeatherState> emit,
  ) async {
    _usingGps = true;
    final requestId = ++_requestId;
    await _emitCacheIfAvailable(emit, requestId, refreshing: true);
    await _loadGpsWeather(emit, requestId);
  }

  Future<void> _refreshHandler(
    RefreshWeatherE event,
    Emitter<CurrentWeatherState> emit,
  ) async {
    final requestId = ++_requestId;
    final current = state;
    if (current is CurrentWeatherSuccessS) {
      emit(CurrentWeatherSuccessS(
        weather: current.weather,
        hourly: current.hourly,
        week: current.week,
        place: current.place,
        notice: current.notice,
        isRefreshing: true,
        fromCache: current.fromCache,
      ));
    } else if (current is CurrentWeatherByNameSuccessS) {
      emit(CurrentWeatherByNameSuccessS(
        weather: current.weather,
        hourly: current.hourly,
        week: current.week,
        place: current.place,
        isRefreshing: true,
      ));
    } else {
      await _emitCacheIfAvailable(emit, requestId, refreshing: true);
    }

    if (_usingGps) {
      await _loadGpsWeather(emit, requestId);
      return;
    }

    final place = _placeFromState(state);
    if (place != null) {
      await _loadPlaceProgressively(
        emit,
        requestId,
        place,
        byName: state is CurrentWeatherByNameSuccessS,
      );
    }
  }

  Future<void> _currentWeatherByNameHandler(
    GetCurrentWeatherByNameE event,
    Emitter<CurrentWeatherState> emit,
  ) async {
    _usingGps = false;
    final requestId = ++_requestId;
    if (state is! CurrentWeatherSuccessS &&
        state is! CurrentWeatherByNameSuccessS) {
      emit(CurrentWeatherLoadingS());
    }
    try {
      final place = await weatherRepository.resolveCity(event.cityName);
      if (requestId != _requestId) return;
      await _loadPlaceProgressively(emit, requestId, place, byName: true);
    } catch (e) {
      if (requestId != _requestId) return;
      if (state is CurrentWeatherSuccessS ||
          state is CurrentWeatherByNameSuccessS) {
        return;
      }
      emit(CurrentWeatherErrorS(errorString: _friendlyError(e)));
    }
  }

  Future<void> _placeHandler(
    GetWeatherForPlaceE event,
    Emitter<CurrentWeatherState> emit,
  ) async {
    _usingGps = false;
    final requestId = ++_requestId;
    await _loadPlaceProgressively(emit, requestId, event.place, byName: true);
  }

  Future<void> _loadGpsWeather(
    Emitter<CurrentWeatherState> emit,
    int requestId,
  ) async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        await _emitFallback(
          emit,
          requestId,
          'Ative o serviço de localização para usar o GPS. Mostrando São Paulo.',
        );
        return;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        await _emitFallback(
          emit,
          requestId,
          'Permissão de localização negada. Mostrando São Paulo. Você pode buscar outra cidade.',
        );
        return;
      }

      Position? lastKnown;
      try {
        lastKnown = await Geolocator.getLastKnownPosition();
      } catch (_) {
        lastKnown = null;
      }

      if (lastKnown != null && requestId == _requestId) {
        await _loadCoordinatesProgressively(
          emit,
          requestId,
          lastKnown.latitude,
          lastKnown.longitude,
          enrich: false,
        );
      }

      Position? fresh;
      try {
        fresh = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.medium,
            timeLimit: Duration(seconds: 8),
          ),
        );
      } catch (_) {
        fresh = lastKnown;
      }

      if (requestId != _requestId) return;

      if (fresh == null) {
        if (state is CurrentWeatherSuccessS ||
            state is CurrentWeatherByNameSuccessS) {
          await _enrichCurrent(emit, requestId);
          return;
        }
        await _emitFallback(
          emit,
          requestId,
          'Não foi possível usar o GPS. Mostrando São Paulo.',
        );
        return;
      }

      final movedFar = lastKnown == null ||
          Geolocator.distanceBetween(
                lastKnown.latitude,
                lastKnown.longitude,
                fresh.latitude,
                fresh.longitude,
              ) >
              800;
      if (movedFar) {
        await _loadCoordinatesProgressively(
          emit,
          requestId,
          fresh.latitude,
          fresh.longitude,
        );
      } else {
        await _enrichCurrent(emit, requestId);
      }
    } catch (e) {
      if (requestId != _requestId) return;
      try {
        await _emitFallback(
          emit,
          requestId,
          'Não foi possível usar o GPS. Mostrando São Paulo.',
        );
      } catch (_) {
        if (state is! CurrentWeatherSuccessS &&
            state is! CurrentWeatherByNameSuccessS) {
          emit(CurrentWeatherErrorS(errorString: _friendlyError(e)));
        }
      }
    }
  }

  Future<void> _loadCoordinatesProgressively(
    Emitter<CurrentWeatherState> emit,
    int requestId,
    double latitude,
    double longitude, {
    bool enrich = true,
  }) async {
    final place = await weatherRepository.reverseGeocode(latitude, longitude);
    if (requestId != _requestId) return;
    await _loadPlaceProgressively(
      emit,
      requestId,
      place,
      byName: false,
      enrich: enrich,
    );
  }

  Future<void> _loadPlaceProgressively(
    Emitter<CurrentWeatherState> emit,
    int requestId,
    Place place, {
    required bool byName,
    bool enrich = true,
  }) async {
    try {
      final primary = await weatherRepository.loadPrimary(place);
      if (requestId != _requestId) return;
      _emitSnapshot(emit, primary, byName: byName, refreshing: enrich);
      if (!enrich) return;
      await _enrichSnapshot(emit, requestId, primary, byName: byName);
    } catch (e) {
      if (requestId != _requestId) return;
      if (state is CurrentWeatherSuccessS ||
          state is CurrentWeatherByNameSuccessS) {
        _clearRefreshing(emit);
        return;
      }
      emit(CurrentWeatherErrorS(errorString: _friendlyError(e)));
    }
  }

  Future<void> _enrichCurrent(
    Emitter<CurrentWeatherState> emit,
    int requestId,
  ) async {
    final snapshot = weatherRepository.lastSnapshot;
    if (snapshot == null) {
      _clearRefreshing(emit);
      return;
    }
    await _enrichSnapshot(
      emit,
      requestId,
      snapshot,
      byName: state is CurrentWeatherByNameSuccessS,
    );
  }

  Future<void> _enrichSnapshot(
    Emitter<CurrentWeatherState> emit,
    int requestId,
    WeatherSnapshot snapshot, {
    required bool byName,
  }) async {
    try {
      final enriched = await weatherRepository.enrich(snapshot);
      if (requestId != _requestId) return;
      await weatherRepository.persist(enriched);
      if (requestId != _requestId) return;
      _emitSnapshot(emit, enriched, byName: byName, refreshing: false);
    } catch (_) {
      if (requestId != _requestId) return;
      await weatherRepository.persist(snapshot);
      _clearRefreshing(emit);
    }
  }

  Future<void> _emitCacheIfAvailable(
    Emitter<CurrentWeatherState> emit,
    int requestId, {
    required bool refreshing,
  }) async {
    if (state is CurrentWeatherSuccessS ||
        state is CurrentWeatherByNameSuccessS) {
      return;
    }
    final cached = await weatherRepository.readCache();
    if (cached == null || requestId != _requestId) {
      if (state is CurrentWeatherInitialS) emit(CurrentWeatherLoadingS());
      return;
    }
    _emitSnapshot(
      emit,
      cached,
      byName: false,
      refreshing: refreshing,
      fromCache: true,
    );
  }

  Future<void> _emitFallback(
    Emitter<CurrentWeatherState> emit,
    int requestId,
    String message,
  ) async {
    if (state is CurrentWeatherSuccessS ||
        state is CurrentWeatherByNameSuccessS) {
      await _enrichCurrent(emit, requestId);
      return;
    }
    final primary = await weatherRepository.loadPrimary(Place.saoPaulo);
    if (requestId != _requestId) return;
    _emitSnapshot(
      emit,
      primary,
      byName: false,
      refreshing: true,
      notice: message,
    );
    await _enrichSnapshot(emit, requestId, primary, byName: false);
  }

  void _emitSnapshot(
    Emitter<CurrentWeatherState> emit,
    WeatherSnapshot snapshot, {
    required bool byName,
    required bool refreshing,
    bool fromCache = false,
    String? notice,
  }) {
    final grouped = weatherRepository.groupedForecast(snapshot);
    if (byName) {
      emit(CurrentWeatherByNameSuccessS(
        weather: snapshot.weather,
        hourly: grouped.todaysHourly,
        week: grouped.week,
        place: snapshot.place,
        isRefreshing: refreshing,
      ));
      return;
    }
    emit(CurrentWeatherSuccessS(
      weather: snapshot.weather,
      hourly: grouped.todaysHourly,
      week: grouped.week,
      place: snapshot.place,
      notice: notice,
      isRefreshing: refreshing,
      fromCache: fromCache,
    ));
  }

  void _clearRefreshing(Emitter<CurrentWeatherState> emit) {
    final current = state;
    if (current is CurrentWeatherSuccessS) {
      emit(CurrentWeatherSuccessS(
        weather: current.weather,
        hourly: current.hourly,
        week: current.week,
        place: current.place,
        notice: current.notice,
        isRefreshing: false,
        fromCache: current.fromCache,
      ));
    } else if (current is CurrentWeatherByNameSuccessS) {
      emit(CurrentWeatherByNameSuccessS(
        weather: current.weather,
        hourly: current.hourly,
        week: current.week,
        place: current.place,
        isRefreshing: false,
      ));
    }
  }

  Place? _placeFromState(CurrentWeatherState state) {
    if (state is CurrentWeatherSuccessS) return state.place;
    if (state is CurrentWeatherByNameSuccessS) return state.place;
    return weatherRepository.lastSnapshot?.place;
  }

  String _friendlyError(Object error) {
    final text = error.toString();
    if (text.contains('Não encontramos') || text.contains('Não foi possível')) {
      return text.replaceFirst('Exception: ', '');
    }
    return 'Não foi possível carregar o clima. Verifique a internet e tente de novo.';
  }
}
