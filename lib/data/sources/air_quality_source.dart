import 'package:easyweather_v2/data/http/weather_http_client.dart';
import 'package:easyweather_v2/data/json_numbers.dart';
import 'package:easyweather_v2/data/model/place.dart';
import 'package:easyweather_v2/data/weather_consistency.dart';

class AirQualityReading {
  const AirQualityReading({
    required this.europeanAqi,
    required this.label,
    this.uvIndex,
    this.pm25,
  });

  final int europeanAqi;
  final String label;
  final double? uvIndex;
  final double? pm25;
}

class AirQualitySource {
  AirQualitySource(this._http);

  final WeatherHttpClient _http;

  Future<AirQualityReading?> fetch(Place place) async {
    final uri = Uri.https('air-quality-api.open-meteo.com', '/v1/air-quality', {
      'latitude': place.latitude.toString(),
      'longitude': place.longitude.toString(),
      'current': 'european_aqi,us_aqi,pm2_5,uv_index',
      'timezone': 'auto',
    });
    final json = await _http.getJson(uri, timeout: const Duration(seconds: 6));
    return parse(json);
  }

  AirQualityReading? parse(Map<String, dynamic> json) {
    final currentRaw = json['current'];
    final current = currentRaw is Map
        ? Map<String, dynamic>.from(currentRaw)
        : json;
    final aqi = asIntOrNull(current['european_aqi']) ??
        asIntOrNull(current['us_aqi']);
    if (aqi == null) return null;
    return AirQualityReading(
      europeanAqi: aqi,
      label: europeanAqiLabel(aqi),
      uvIndex: asDoubleOrNull(current['uv_index']),
      pm25: asDoubleOrNull(current['pm2_5']),
    );
  }
}
