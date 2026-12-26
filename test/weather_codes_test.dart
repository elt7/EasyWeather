import 'package:easyweather_v2/data/mapping/weather_codes.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('maps WMO codes to existing OpenWeather-style icons', () {
    expect(iconForWmo(0, isDay: true), '01d');
    expect(iconForWmo(0, isDay: false), '01n');
    expect(iconForWmo(2, isDay: true), '03d');
    expect(iconForWmo(3, isDay: false), '04n');
    expect(iconForWmo(45, isDay: true), '50d');
    expect(iconForWmo(61, isDay: true), '10d');
    expect(iconForWmo(80, isDay: false), '09n');
    expect(iconForWmo(95, isDay: true), '11d');
    expect(iconForWmo(71, isDay: true), '13d');
  });

  test('returns natural pt-BR descriptions', () {
    expect(appearanceForWmo(0, isDay: true).description, 'Céu limpo');
    expect(appearanceForWmo(95, isDay: true).condition, 'Trovoada');
    expect(appearanceForWmo(53, isDay: false).icon, '09n');
  });

  test('maps MET Norway symbols and CPTEC abbreviations', () {
    expect(wmoFromMetSymbol('heavyrain'), 65);
    expect(isDayFromMetSymbol('clearsky_night'), isFalse);
    expect(appearanceForCptec('ci').description, 'Chuvas isoladas');
    expect(appearanceForCptec('t').icon, '11d');
  });

  test('maps official Portuguese summaries to consistent icons', () {
    expect(
      appearanceForOfficialText(
        'Muitas nuvens com pancadas de chuva e trovoadas isoladas',
        isDay: true,
      ).icon,
      '11d',
    );
    expect(
      appearanceForOfficialText('Parcialmente nublado', isDay: false).icon,
      '03n',
    );
  });
}
