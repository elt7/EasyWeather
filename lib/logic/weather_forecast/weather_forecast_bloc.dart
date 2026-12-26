import 'package:bloc/bloc.dart';
import 'package:easyweather_v2/data/model/forecast_model.dart';
import 'package:easyweather_v2/data/model/place.dart';
import 'package:easyweather_v2/data/weather_repository.dart';
import 'package:equatable/equatable.dart';

part 'weather_forecast_event.dart';
part 'weather_forecast_state.dart';

class WeatherForecastBloc
    extends Bloc<WeatherForecastEvent, WeatherForecastState> {
  final WeatherRepository weatherRepository;
  WeatherForecastBloc(this.weatherRepository)
      : super(WeatherForecastInitialS()) {
    on<GetWeatherForecastE>(_weatherForecastHandler);
  }

  Future<void> _weatherForecastHandler(
    GetWeatherForecastE event,
    Emitter<WeatherForecastState> emit,
  ) async {
    emit(WeatherForecastLoadingS());

    try {
      Place? place;
      if (event.latitude != null && event.longitude != null) {
        place = Place(
          name: event.cityName.split(',').first.trim(),
          latitude: event.latitude!,
          longitude: event.longitude!,
          uf: event.uf,
          ibgeCode: event.ibgeCode,
          utcOffsetSeconds: event.utcOffsetSeconds,
        );
      }
      final items = await weatherRepository.getForecast(
        cityName: event.cityName,
        place: place,
      );

      emit(WeatherForecastSuccessS(
          todaysForecastList: items[0], fiveDaysForecastList: items[1]));
    } catch (e) {
      emit(const WeatherForecastErrorS(
        errorString:
            'Não foi possível carregar a previsão. Tente novamente em instantes.',
      ));
    }
  }
}
