import 'package:easyweather_v2/data/mapping/weather_codes.dart';
import 'package:easyweather_v2/data/model/weather_model.dart';
import 'package:easyweather_v2/data/weather_consistency.dart';
import 'package:flutter_test/flutter_test.dart';

Weather _weather({
  String description = 'Céu limpo',
  String icon = '01d',
  String condition = 'Céu limpo',
  double temperature = 34.8,
  double tempMin = 24,
  double tempMax = 32,
}) {
  return Weather(
    id: 0,
    condition: condition,
    cityName: 'Ji-Paraná, RO',
    description: description,
    icon: icon,
    temperature: temperature,
    feelsLike: 39.8,
    wind: 3.1,
    tempMin: tempMin,
    tempMax: tempMax,
    humidity: 85,
    sunrise: 1,
    sunset: 2,
  );
}

void main() {
  test('maps official cloudy/rain/thunder text to a matching icon', () {
    final look = appearanceForOfficialText(
      'Muitas nuvens com pancadas de chuva e trovoadas isoladas',
      isDay: true,
    );
    expect(look.icon, '11d');
    expect(look.condition, 'Trovoada');
  });

  test('aligns the displayed icon with the enriched INMET description', () {
    final aligned = alignIconWithDescription(
      _weather(
        description: 'Muitas nuvens com pancadas de chuva e trovoadas isoladas',
        icon: '01d',
      ),
    );
    expect(aligned.icon, '11d');
    expect(aligned.description, contains('trovoadas'));
  });

  test('clamps daily max/min so they never contradict the current temperature',
      () {
    final clamped = clampDailyRange(_weather());
    expect(clamped.tempMax, greaterThanOrEqualTo(clamped.temperature));
    expect(clamped.tempMin, lessThanOrEqualTo(clamped.temperature));
    expect(clamped.tempMax, 34.8);
    expect(clamped.tempMin, 24);
  });

  test('converts stored m/s wind to km/h for Brazilian display', () {
    expect(windMsToKmh(3.1), closeTo(11.16, 0.001));
    expect(formatWindKmh(3.1), '11 km/h');
    expect(formatWindKmh(1), '4 km/h');
  });

  test('returns pt-BR UV and air-quality labels', () {
    expect(uvRiskLabel(1), 'Baixo');
    expect(uvRiskLabel(4), 'Moderado');
    expect(uvRiskLabel(6.5), 'Alto');
    expect(uvRiskLabel(9), 'Muito alto');
    expect(uvRiskLabel(11), 'Extremo');
    expect(europeanAqiLabel(15), 'Boa');
    expect(europeanAqiLabel(45), 'Moderada');
    expect(europeanAqiLabel(90), 'Muito ruim');
  });
}
