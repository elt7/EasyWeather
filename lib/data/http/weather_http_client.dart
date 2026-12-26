import 'dart:convert';

import 'package:http/http.dart' as http;

/// Shared HTTP helper with timeouts and an identifying User-Agent.
/// Nominatim and MET Norway require a proper User-Agent header.
class WeatherHttpClient {
  WeatherHttpClient({http.Client? client}) : _client = client ?? http.Client();

  static const userAgent =
      'EasyWeather-BR/2.0 (https://github.com/elt7/EasyWeather; contato via GitHub)';

  final http.Client _client;

  Future<http.Response> get(
    Uri uri, {
    Duration timeout = const Duration(seconds: 8),
    Map<String, String>? headers,
  }) {
    return _client
        .get(
          uri,
          headers: {
            'User-Agent': userAgent,
            'Accept': 'application/json, application/xml, text/xml, */*',
            ...?headers,
          },
        )
        .timeout(timeout);
  }

  Future<Map<String, dynamic>> getJson(
    Uri uri, {
    Duration timeout = const Duration(seconds: 8),
  }) async {
    final response = await get(uri, timeout: timeout);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw WeatherHttpException(
        'HTTP ${response.statusCode} em ${uri.host}',
        statusCode: response.statusCode,
      );
    }
    final decoded = jsonDecode(utf8.decode(response.bodyBytes));
    if (decoded is Map<String, dynamic>) return decoded;
    throw const FormatException('JSON inesperado');
  }

  Future<dynamic> getJsonAny(
    Uri uri, {
    Duration timeout = const Duration(seconds: 8),
  }) async {
    final response = await get(uri, timeout: timeout);
    if (response.statusCode == 204 || response.bodyBytes.isEmpty) {
      return null;
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw WeatherHttpException(
        'HTTP ${response.statusCode} em ${uri.host}',
        statusCode: response.statusCode,
      );
    }
    return jsonDecode(utf8.decode(response.bodyBytes));
  }

  Future<String> getText(
    Uri uri, {
    Duration timeout = const Duration(seconds: 6),
    Encoding fallback = latin1,
  }) async {
    final response = await get(uri, timeout: timeout);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw WeatherHttpException(
        'HTTP ${response.statusCode} em ${uri.host}',
        statusCode: response.statusCode,
      );
    }
    try {
      return utf8.decode(response.bodyBytes);
    } catch (_) {
      return fallback.decode(response.bodyBytes);
    }
  }

  void close() => _client.close();
}

class WeatherHttpException implements Exception {
  const WeatherHttpException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}
