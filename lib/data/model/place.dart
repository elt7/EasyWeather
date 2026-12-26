import 'package:equatable/equatable.dart';

class Place extends Equatable {
  const Place({
    required this.name,
    required this.latitude,
    required this.longitude,
    this.uf,
    this.stateName,
    this.ibgeCode,
    this.timezone,
    this.utcOffsetSeconds,
    this.population,
  });

  final String name;
  final double latitude;
  final double longitude;
  final String? uf;
  final String? stateName;
  final String? ibgeCode;
  final String? timezone;
  final int? utcOffsetSeconds;
  final int? population;

  String get displayName {
    if (uf != null && uf!.isNotEmpty) return '$name, $uf';
    if (stateName != null && stateName!.isNotEmpty) return '$name, $stateName';
    return name;
  }

  Place copyWith({
    String? name,
    double? latitude,
    double? longitude,
    String? uf,
    String? stateName,
    String? ibgeCode,
    String? timezone,
    int? utcOffsetSeconds,
    int? population,
  }) {
    return Place(
      name: name ?? this.name,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      uf: uf ?? this.uf,
      stateName: stateName ?? this.stateName,
      ibgeCode: ibgeCode ?? this.ibgeCode,
      timezone: timezone ?? this.timezone,
      utcOffsetSeconds: utcOffsetSeconds ?? this.utcOffsetSeconds,
      population: population ?? this.population,
    );
  }

  static const saoPaulo = Place(
    name: 'São Paulo',
    uf: 'SP',
    stateName: 'São Paulo',
    latitude: -23.5505,
    longitude: -46.6333,
    ibgeCode: '3550308',
    timezone: 'America/Sao_Paulo',
    utcOffsetSeconds: -3 * 3600,
  );

  @override
  List<Object?> get props => [
        name,
        latitude,
        longitude,
        uf,
        stateName,
        ibgeCode,
        timezone,
        utcOffsetSeconds,
        population,
      ];
}
