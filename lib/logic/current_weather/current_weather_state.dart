part of 'current_weather_bloc.dart';

sealed class CurrentWeatherState extends Equatable {
  const CurrentWeatherState();

  @override
  List<Object> get props => [];
}

final class CurrentWeatherInitialS extends CurrentWeatherState {}

final class CurrentWeatherLoadingS extends CurrentWeatherState {}

final class CurrentWeatherSuccessS extends CurrentWeatherState {
  final Weather weather;
  final List<Forecast> hourly;
  final List<Forecast> week;
  final Place place;
  final String? notice;
  final bool isRefreshing;
  final bool fromCache;

  const CurrentWeatherSuccessS({
    required this.weather,
    this.hourly = const [],
    this.week = const [],
    required this.place,
    this.notice,
    this.isRefreshing = false,
    this.fromCache = false,
  });

  @override
  List<Object> get props => [
        weather,
        hourly,
        week,
        place,
        notice ?? '',
        isRefreshing,
        fromCache,
      ];
}

final class CurrentWeatherByNameSuccessS extends CurrentWeatherState {
  final Weather weather;
  final List<Forecast> hourly;
  final List<Forecast> week;
  final Place place;
  final bool isRefreshing;

  const CurrentWeatherByNameSuccessS({
    required this.weather,
    this.hourly = const [],
    this.week = const [],
    required this.place,
    this.isRefreshing = false,
  });

  @override
  List<Object> get props => [weather, hourly, week, place, isRefreshing];
}

final class CurrentWeatherErrorS extends CurrentWeatherState {
  final String errorString;

  const CurrentWeatherErrorS({required this.errorString});
  @override
  List<Object> get props => [errorString];
}
