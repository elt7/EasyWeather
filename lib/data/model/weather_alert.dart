import 'package:easyweather_v2/data/json_numbers.dart';
import 'package:equatable/equatable.dart';

class WeatherAlert extends Equatable {
  const WeatherAlert({
    required this.id,
    required this.title,
    required this.severity,
    required this.colorHex,
    required this.states,
    required this.startLabel,
    required this.endLabel,
    this.risks,
    this.instructions,
    this.municipalities,
    this.geocodes = const [],
    this.sequence = 0,
  });

  final String id;
  final String title;
  final String severity;
  final String colorHex;
  final String states;
  final String startLabel;
  final String endLabel;
  final String? risks;
  final String? instructions;
  final String? municipalities;
  final List<String> geocodes;
  final int sequence;

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'id': id,
      'title': title,
      'severity': severity,
      'colorHex': colorHex,
      'states': states,
      'startLabel': startLabel,
      'endLabel': endLabel,
      'risks': risks,
      'instructions': instructions,
      'municipalities': municipalities,
      'geocodes': geocodes,
      'sequence': sequence,
    };
  }

  factory WeatherAlert.fromMap(Map<String, dynamic> map) {
    return WeatherAlert(
      id: map['id']?.toString() ?? '',
      title: map['title']?.toString() ?? 'Aviso meteorológico',
      severity: map['severity']?.toString() ?? '',
      colorHex: map['colorHex']?.toString() ?? '#FFFE00',
      states: map['states']?.toString() ?? '',
      startLabel: map['startLabel']?.toString() ?? '',
      endLabel: map['endLabel']?.toString() ?? '',
      risks: map['risks']?.toString(),
      instructions: map['instructions']?.toString(),
      municipalities: map['municipalities']?.toString(),
      geocodes: (map['geocodes'] as List?)?.map((e) => e.toString()).toList() ??
          const [],
      sequence: asInt(map['sequence']),
    );
  }

  @override
  List<Object?> get props => [
        id,
        title,
        severity,
        colorHex,
        states,
        startLabel,
        endLabel,
        risks,
        instructions,
        municipalities,
        geocodes,
        sequence,
      ];
}
