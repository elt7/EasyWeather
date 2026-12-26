import 'package:bloc/bloc.dart';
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
    on<GetCurrentWeatherByNameE>(_currentWeatherByNameHandler);
  }

  final WeatherRepository weatherRepository;

  Future<void> _currentWeatherHandler(
    GetCurrentWeatherE event,
    Emitter<CurrentWeatherState> emit,
  ) async {
    emit(CurrentWeatherLoadingS());

    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        await _emitFallback(
          emit,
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
          'Permissão de localização negada. Mostrando São Paulo. Você pode buscar outra cidade.',
        );
        return;
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 12),
        ),
      );
      final weather = await weatherRepository.getCurrentWeather(
        position.latitude,
        position.longitude,
      );
      emit(CurrentWeatherSuccessS(weather: weather));
    } catch (e) {
      try {
        await _emitFallback(
          emit,
          'Não foi possível usar o GPS. Mostrando São Paulo.',
        );
      } catch (_) {
        emit(CurrentWeatherErrorS(errorString: _friendlyError(e)));
      }
    }
  }

  Future<void> _currentWeatherByNameHandler(
    GetCurrentWeatherByNameE event,
    Emitter<CurrentWeatherState> emit,
  ) async {
    emit(CurrentWeatherLoadingS());
    try {
      final weather =
          await weatherRepository.getWeatherByName(cityName: event.cityName);
      emit(CurrentWeatherByNameSuccessS(weather: weather));
    } catch (e) {
      emit(CurrentWeatherErrorS(errorString: _friendlyError(e)));
    }
  }

  Future<void> _emitFallback(
    Emitter<CurrentWeatherState> emit,
    String message,
  ) async {
    final weather = await weatherRepository.getCurrentWeather(
      Place.saoPaulo.latitude,
      Place.saoPaulo.longitude,
    );
    emit(CurrentWeatherSuccessS(weather: weather, notice: message));
  }

  String _friendlyError(Object error) {
    final text = error.toString();
    if (text.contains('Não encontramos') || text.contains('Não foi possível')) {
      return text.replaceFirst('Exception: ', '');
    }
    return 'Não foi possível carregar o clima. Verifique a internet e tente de novo.';
  }
}
