import 'package:easyweather_v2/data/cache/key_value_store.dart';
import 'package:easyweather_v2/data/cache/weather_cache.dart';
import 'package:easyweather_v2/data/model/forecast_model.dart';
import 'package:easyweather_v2/data/model/place.dart';
import 'package:easyweather_v2/data/model/weather_alert.dart';
import 'package:easyweather_v2/data/model/weather_model.dart';
import 'package:easyweather_v2/data/model/weather_snapshot.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const place = Place(
    name: 'Ji-Paraná',
    uf: 'RO',
    latitude: -10.88,
    longitude: -61.95,
    ibgeCode: '1100122',
  );

  final snapshot = WeatherSnapshot(
    place: place,
    weather: const Weather(
      id: 95,
      condition: 'Trovoada',
      cityName: 'Ji-Paraná, RO',
      description: 'Muitas nuvens com pancadas de chuva e trovoadas isoladas',
      icon: '11d',
      temperature: 34.8,
      feelsLike: 39.8,
      wind: 3.1,
      tempMin: 24,
      tempMax: 34.8,
      humidity: 85,
      sunrise: 10,
      sunset: 20,
      sources: ['Open-Meteo', 'INMET'],
      uvIndex: 8.2,
      precipitationProbability: 70,
      precipitationMm: 2.4,
      airQualityIndex: 28,
      airQualityLabel: 'Razoável',
      alerts: [
        WeatherAlert(
          id: '1',
          title: 'Tempestade',
          severity: 'Perigo Potencial',
          colorHex: '#FFFE00',
          states: 'RO',
          startLabel: '26/12 00:00',
          endLabel: '26/12 23:59',
        ),
      ],
    ),
    hourly: const [
      Forecast(
        dateTime: 100,
        temperature: 34,
        icon: '11d',
        condition: 'Trovoada',
        precipitationProbability: 70,
        precipitationMm: 1.2,
        uvIndex: 7.1,
      ),
    ],
    daily: const [
      Forecast(
        dateTime: 200,
        temperature: 35,
        icon: '11d',
        condition: 'Trovoada',
        tempMin: 24,
        tempMax: 35,
        localDate: '2026-12-26',
        precipitationProbability: 80,
      ),
    ],
  );

  test('serializes and restores weather, forecast, alerts and coordinates',
      () async {
    final cache = WeatherCache(MemoryKeyValueStore());
    await cache.write(snapshot);
    final restored = await cache.read();

    expect(restored, isNotNull);
    expect(restored!.place.displayName, 'Ji-Paraná, RO');
    expect(restored.place.latitude, closeTo(-10.88, 0.0001));
    expect(restored.weather.temperature, 34.8);
    expect(restored.weather.icon, '11d');
    expect(restored.weather.alerts, hasLength(1));
    expect(restored.weather.alerts.first.title, 'Tempestade');
    expect(restored.weather.uvIndex, 8.2);
    expect(restored.weather.airQualityLabel, 'Razoável');
    expect(restored.hourly.first.precipitationProbability, 70);
    expect(restored.daily.first.tempMax, 35);
  });

  test('round-trips snapshot JSON without SharedPreferences', () {
    final encoded = WeatherCache.encodeSnapshot(snapshot);
    final decoded = WeatherCache.decodeSnapshot(encoded);
    expect(decoded.weather.cityName, snapshot.weather.cityName);
    expect(decoded.hourly, hasLength(1));
    expect(decoded.daily, hasLength(1));
  });
}
