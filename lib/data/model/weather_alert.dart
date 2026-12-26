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
