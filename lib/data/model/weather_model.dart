// ignore_for_file: public_member_api_docs, sort_constructors_first
import 'dart:convert';

import 'package:easyweather_v2/data/json_numbers.dart';
import 'package:easyweather_v2/data/model/place.dart';
import 'package:easyweather_v2/data/model/weather_alert.dart';
import 'package:equatable/equatable.dart';

class Weather extends Equatable {
  final int id;
  final String condition;
  final String cityName;
  final String description;
  final String icon;
  final double temperature;
  final double feelsLike;
  final double wind;
  final double tempMin;
  final double tempMax;
  final int humidity;
  final int sunrise;
  final int sunset;
  final double latitude;
  final double longitude;
  final String? uf;
  final String? ibgeCode;
  final String timezone;
  final int utcOffsetSeconds;
  final List<String> sources;
  final List<WeatherAlert> alerts;
  final String? stationLabel;
  final bool isDay;
  final double? uvIndex;
  final int? precipitationProbability;
  final double? precipitationMm;
  final int? airQualityIndex;
  final String? airQualityLabel;

  const Weather({
    required this.id,
    required this.condition,
    required this.cityName,
    required this.description,
    required this.icon,
    required this.temperature,
    required this.feelsLike,
    required this.wind,
    required this.tempMin,
    required this.tempMax,
    required this.humidity,
    required this.sunrise,
    required this.sunset,
    this.latitude = 0,
    this.longitude = 0,
    this.uf,
    this.ibgeCode,
    this.timezone = 'America/Sao_Paulo',
    this.utcOffsetSeconds = -3 * 3600,
    this.sources = const [],
    this.alerts = const [],
    this.stationLabel,
    this.isDay = true,
    this.uvIndex,
    this.precipitationProbability,
    this.precipitationMm,
    this.airQualityIndex,
    this.airQualityLabel,
  });

  Place get place => Place(
        name: cityName.contains(',') ? cityName.split(',').first.trim() : cityName,
        latitude: latitude,
        longitude: longitude,
        uf: uf,
        ibgeCode: ibgeCode,
        timezone: timezone,
        utcOffsetSeconds: utcOffsetSeconds,
      );

  Weather copyWith({
    int? id,
    String? condition,
    String? cityName,
    String? description,
    String? icon,
    double? temperature,
    double? feelsLike,
    double? wind,
    double? tempMin,
    double? tempMax,
    int? humidity,
    int? sunrise,
    int? sunset,
    double? latitude,
    double? longitude,
    String? uf,
    String? ibgeCode,
    String? timezone,
    int? utcOffsetSeconds,
    List<String>? sources,
    List<WeatherAlert>? alerts,
    String? stationLabel,
    bool? isDay,
    double? uvIndex,
    int? precipitationProbability,
    double? precipitationMm,
    int? airQualityIndex,
    String? airQualityLabel,
  }) {
    return Weather(
      id: id ?? this.id,
      condition: condition ?? this.condition,
      cityName: cityName ?? this.cityName,
      description: description ?? this.description,
      icon: icon ?? this.icon,
      temperature: temperature ?? this.temperature,
      feelsLike: feelsLike ?? this.feelsLike,
      wind: wind ?? this.wind,
      tempMin: tempMin ?? this.tempMin,
      tempMax: tempMax ?? this.tempMax,
      humidity: humidity ?? this.humidity,
      sunrise: sunrise ?? this.sunrise,
      sunset: sunset ?? this.sunset,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      uf: uf ?? this.uf,
      ibgeCode: ibgeCode ?? this.ibgeCode,
      timezone: timezone ?? this.timezone,
      utcOffsetSeconds: utcOffsetSeconds ?? this.utcOffsetSeconds,
      sources: sources ?? this.sources,
      alerts: alerts ?? this.alerts,
      stationLabel: stationLabel ?? this.stationLabel,
      isDay: isDay ?? this.isDay,
      uvIndex: uvIndex ?? this.uvIndex,
      precipitationProbability:
          precipitationProbability ?? this.precipitationProbability,
      precipitationMm: precipitationMm ?? this.precipitationMm,
      airQualityIndex: airQualityIndex ?? this.airQualityIndex,
      airQualityLabel: airQualityLabel ?? this.airQualityLabel,
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'id': id,
      'condition': condition,
      'cityName': cityName,
      'description': description,
      'icon': icon,
      'temperature': temperature,
      'feelsLike': feelsLike,
      'wind': wind,
      'tempMin': tempMin,
      'tempMax': tempMax,
      'humidity': humidity,
      'sunrise': sunrise,
      'sunset': sunset,
      'latitude': latitude,
      'longitude': longitude,
      'uf': uf,
      'ibgeCode': ibgeCode,
      'timezone': timezone,
      'utcOffsetSeconds': utcOffsetSeconds,
      'sources': sources,
      'alerts': alerts.map((alert) => alert.toMap()).toList(),
      'stationLabel': stationLabel,
      'isDay': isDay,
      'uvIndex': uvIndex,
      'precipitationProbability': precipitationProbability,
      'precipitationMm': precipitationMm,
      'airQualityIndex': airQualityIndex,
      'airQualityLabel': airQualityLabel,
    };
  }

  /// Parses both the original OpenWeatherMap payload and the internal map.
  /// Integer JSON values such as `"temp": 28` no longer crash `as double`.
  factory Weather.fromMap(Map<String, dynamic> map) {
    if (map['weather'] is List && map['main'] is Map) {
      final weather = (map['weather'] as List).first as Map;
      final main = map['main'] as Map;
      final wind = map['wind'] as Map? ?? const {};
      final sys = map['sys'] as Map? ?? const {};
      return Weather(
        id: asInt(weather['id']),
        condition: weather['main']?.toString() ?? '',
        description: weather['description']?.toString() ?? '',
        icon: weather['icon']?.toString() ?? '03d',
        cityName: map['name']?.toString() ?? '',
        temperature: asDouble(main['temp']),
        feelsLike: asDouble(main['feels_like']),
        wind: asDouble(wind['speed']),
        tempMin: asDouble(main['temp_min']),
        tempMax: asDouble(main['temp_max']),
        humidity: asInt(main['humidity']),
        sunrise: asInt(sys['sunrise']),
        sunset: asInt(sys['sunset']),
        latitude: asDouble((map['coord'] as Map?)?['lat']),
        longitude: asDouble((map['coord'] as Map?)?['lon']),
      );
    }

    return Weather(
      id: asInt(map['id']),
      condition: map['condition']?.toString() ?? '',
      cityName: map['cityName']?.toString() ?? '',
      description: map['description']?.toString() ?? '',
      icon: map['icon']?.toString() ?? '03d',
      temperature: asDouble(map['temperature']),
      feelsLike: asDouble(map['feelsLike']),
      wind: asDouble(map['wind']),
      tempMin: asDouble(map['tempMin']),
      tempMax: asDouble(map['tempMax']),
      humidity: asInt(map['humidity']),
      sunrise: asInt(map['sunrise']),
      sunset: asInt(map['sunset']),
      latitude: asDouble(map['latitude']),
      longitude: asDouble(map['longitude']),
      uf: map['uf']?.toString(),
      ibgeCode: map['ibgeCode']?.toString(),
      timezone: map['timezone']?.toString() ?? 'America/Sao_Paulo',
      utcOffsetSeconds: asInt(map['utcOffsetSeconds'], fallback: -3 * 3600),
      sources: (map['sources'] as List?)?.map((e) => e.toString()).toList() ??
          const [],
      alerts: (map['alerts'] as List?)
              ?.whereType<Map>()
              .map((e) => WeatherAlert.fromMap(Map<String, dynamic>.from(e)))
              .toList() ??
          const [],
      stationLabel: map['stationLabel']?.toString(),
      isDay: map['isDay'] != false,
      uvIndex: asDoubleOrNull(map['uvIndex']),
      precipitationProbability: asIntOrNull(map['precipitationProbability']),
      precipitationMm: asDoubleOrNull(map['precipitationMm']),
      airQualityIndex: asIntOrNull(map['airQualityIndex']),
      airQualityLabel: map['airQualityLabel']?.toString(),
    );
  }

  String toJson() => json.encode(toMap());

  factory Weather.fromJson(String source) =>
      Weather.fromMap(json.decode(source) as Map<String, dynamic>);

  @override
  List<Object?> get props {
    return [
      id,
      condition,
      cityName,
      description,
      icon,
      temperature,
      feelsLike,
      wind,
      tempMin,
      tempMax,
      humidity,
      sunrise,
      sunset,
      latitude,
      longitude,
      uf,
      ibgeCode,
      timezone,
      utcOffsetSeconds,
      sources,
      alerts,
      stationLabel,
      isDay,
      uvIndex,
      precipitationProbability,
      precipitationMm,
      airQualityIndex,
      airQualityLabel,
    ];
  }
}
