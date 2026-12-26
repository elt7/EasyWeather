part of 'weather_forecast_bloc.dart';

sealed class WeatherForecastState extends Equatable {
  const WeatherForecastState();

  @override
  List<Object> get props => [];
}

final class WeatherForecastInitialS extends WeatherForecastState {}

final class WeatherForecastLoadingS extends WeatherForecastState {}

final class WeatherForecastSuccessS extends WeatherForecastState {
  final List<Forecast> todaysForecastList;
  final List<Forecast> fiveDaysForecastList;
  final double? weatherUv;
  final String? airQualityLabel;
  final int? airQualityIndex;

  const WeatherForecastSuccessS({
    required this.todaysForecastList,
    required this.fiveDaysForecastList,
    this.weatherUv,
    this.airQualityLabel,
    this.airQualityIndex,
  });
  @override
  List<Object> get props => [
        todaysForecastList,
        fiveDaysForecastList,
        weatherUv ?? -1,
        airQualityLabel ?? '',
        airQualityIndex ?? -1,
      ];
}

final class WeatherForecastErrorS extends WeatherForecastState {
  final String errorString;

  const WeatherForecastErrorS({required this.errorString});
  @override
  List<Object> get props => [errorString];
}
