// ignore_for_file: public_member_api_docs, sort_constructors_first
import 'dart:convert';

import 'package:easyweather_v2/data/json_numbers.dart';
import 'package:equatable/equatable.dart';

class Forecast extends Equatable {
  final int dateTime;
  final num temperature;
  final String icon;
  final String condition;
  final String? description;
  final double? tempMin;
  final double? tempMax;
  final String? localDate;
  final int utcOffsetSeconds;
  final int? precipitationProbability;
  final double? precipitationMm;
  final double? uvIndex;

  const Forecast({
    required this.dateTime,
    required this.temperature,
    required this.icon,
    required this.condition,
    this.description,
    this.tempMin,
    this.tempMax,
    this.localDate,
    this.utcOffsetSeconds = -3 * 3600,
    this.precipitationProbability,
    this.precipitationMm,
    this.uvIndex,
  });

  Forecast copyWith({
    int? dateTime,
    num? temperature,
    String? icon,
    String? condition,
    String? description,
    double? tempMin,
    double? tempMax,
    String? localDate,
    int? utcOffsetSeconds,
    int? precipitationProbability,
    double? precipitationMm,
    double? uvIndex,
  }) {
    return Forecast(
      dateTime: dateTime ?? this.dateTime,
      temperature: temperature ?? this.temperature,
      icon: icon ?? this.icon,
      condition: condition ?? this.condition,
      description: description ?? this.description,
      tempMin: tempMin ?? this.tempMin,
      tempMax: tempMax ?? this.tempMax,
      localDate: localDate ?? this.localDate,
      utcOffsetSeconds: utcOffsetSeconds ?? this.utcOffsetSeconds,
      precipitationProbability:
          precipitationProbability ?? this.precipitationProbability,
      precipitationMm: precipitationMm ?? this.precipitationMm,
      uvIndex: uvIndex ?? this.uvIndex,
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'dateTime': dateTime,
      'temperature': temperature,
      'icon': icon,
      'condition': condition,
      'description': description,
      'tempMin': tempMin,
      'tempMax': tempMax,
      'localDate': localDate,
      'utcOffsetSeconds': utcOffsetSeconds,
      'precipitationProbability': precipitationProbability,
      'precipitationMm': precipitationMm,
      'uvIndex': uvIndex,
    };
  }

  /// Parses both the original OpenWeatherMap list item and the internal map.
  /// Numeric fields accept integers, which previously crashed `as double`.
  factory Forecast.fromMap(Map<String, dynamic> map) {
    if (map['dt'] != null && map['main'] is Map && map['weather'] is List) {
      final weather = (map['weather'] as List).first as Map;
      return Forecast(
        dateTime: asInt(map['dt']),
        temperature: asNum(map['main']['temp']),
        icon: weather['icon']?.toString() ?? '03d',
        condition: weather['main']?.toString() ?? '',
        description: weather['description']?.toString(),
      );
    }

    return Forecast(
      dateTime: asInt(map['dateTime']),
      temperature: asNum(map['temperature']),
      icon: map['icon']?.toString() ?? '03d',
      condition: map['condition']?.toString() ?? '',
      description: map['description']?.toString(),
      tempMin: map['tempMin'] == null ? null : asDouble(map['tempMin']),
      tempMax: map['tempMax'] == null ? null : asDouble(map['tempMax']),
      localDate: map['localDate']?.toString(),
      utcOffsetSeconds: asInt(map['utcOffsetSeconds'], fallback: -3 * 3600),
      precipitationProbability: asIntOrNull(map['precipitationProbability']),
      precipitationMm: asDoubleOrNull(map['precipitationMm']),
      uvIndex: asDoubleOrNull(map['uvIndex']),
    );
  }

  String toJson() => json.encode(toMap());

  factory Forecast.fromJson(String source) =>
      Forecast.fromMap(json.decode(source) as Map<String, dynamic>);

  @override
  List<Object?> get props => [
        dateTime,
        temperature,
        icon,
        condition,
        description,
        tempMin,
        tempMax,
        localDate,
        utcOffsetSeconds,
        precipitationProbability,
        precipitationMm,
        uvIndex,
      ];
}
