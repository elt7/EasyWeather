part of 'weather_forecast_bloc.dart';

sealed class WeatherForecastEvent extends Equatable {
  const WeatherForecastEvent();

  @override
  List<Object> get props => [];
}

final class GetWeatherForecastE extends WeatherForecastEvent {
  final String cityName;
  final double? latitude;
  final double? longitude;
  final String? uf;
  final String? ibgeCode;
  final int? utcOffsetSeconds;

  const GetWeatherForecastE({
    required this.cityName,
    this.latitude,
    this.longitude,
    this.uf,
    this.ibgeCode,
    this.utcOffsetSeconds,
  });

  @override
  List<Object> get props => [
        cityName,
        latitude ?? 0,
        longitude ?? 0,
        uf ?? '',
        ibgeCode ?? '',
        utcOffsetSeconds ?? 0,
      ];
}
