import 'package:easyweather_v2/data/json_numbers.dart';
import 'package:easyweather_v2/data/model/forecast_model.dart';
import 'package:easyweather_v2/data/model/weather_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('asDouble accepts integers that previously crashed as double', () {
    expect(asDouble(28), 28.0);
    expect(asDouble(28.5), 28.5);
    expect(asDouble('31'), 31.0);
    expect(asInt(28.0), 28);
  });

  test('Weather.fromMap parses integer OpenWeatherMap numbers', () {
    final weather = Weather.fromMap({
      'weather': [
        {
          'id': 800,
          'main': 'Clear',
          'description': 'céu limpo',
          'icon': '01d',
        }
      ],
      'name': 'Manaus',
      'main': {
        'temp': 28,
        'feels_like': 31,
        'temp_min': 24,
        'temp_max': 32,
        'humidity': 90,
      },
      'wind': {'speed': 1},
      'sys': {'sunrise': 1700000000, 'sunset': 1700040000},
      'coord': {'lat': -3, 'lon': -60},
    });

    expect(weather.temperature, 28.0);
    expect(weather.feelsLike, 31.0);
    expect(weather.tempMin, 24.0);
    expect(weather.wind, 1.0);
    expect(weather.cityName, 'Manaus');
  });

  test('Forecast.fromMap parses integer temperatures', () {
    final forecast = Forecast.fromMap({
      'dt': 1700000000,
      'main': {'temp': 27},
      'weather': [
        {'icon': '10d', 'main': 'Rain'}
      ],
    });
    expect(forecast.temperature, 27);
    expect(forecast.icon, '10d');
  });
}
