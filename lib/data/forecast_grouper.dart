import 'package:easyweather_v2/data/model/forecast_model.dart';

class ForecastBundle {
  const ForecastBundle({
    required this.todaysHourly,
    required this.daily,
    required this.week,
  });

  final List<Forecast> todaysHourly;
  final List<Forecast> daily;
  final List<Forecast> week;
}

/// Groups hourly points by the location's calendar day instead of a hardcoded
/// clock hour. The original app kept only `'11'` local-hour slots, which
/// dropped days in Brazilian timezones such as UTC-3 and UTC-4.
ForecastBundle groupForecasts({
  required List<Forecast> hourly,
  required List<Forecast> daily,
  required DateTime nowUtc,
  required int utcOffsetSeconds,
}) {
  final localNow = nowUtc.toUtc().add(Duration(seconds: utcOffsetSeconds));
  final todayKey = _dateKey(localNow);

  final todaysHourly = hourly.where((item) {
    final local = localDateTimeFromEpoch(item.dateTime, utcOffsetSeconds);
    final key = item.localDate ?? _dateKey(local);
    return key == todayKey && local.hour >= localNow.hour;
  }).toList()
    ..sort((a, b) => a.dateTime.compareTo(b.dateTime));

  final upcomingDaily = daily.where((item) {
    final key = item.localDate ??
        _dateKey(localDateTimeFromEpoch(item.dateTime, utcOffsetSeconds));
    return key.compareTo(todayKey) > 0;
  }).toList()
    ..sort((a, b) => a.dateTime.compareTo(b.dateTime));

  final week = daily.where((item) {
    final key = item.localDate ??
        _dateKey(localDateTimeFromEpoch(item.dateTime, utcOffsetSeconds));
    return key.compareTo(todayKey) >= 0;
  }).toList()
    ..sort((a, b) => a.dateTime.compareTo(b.dateTime));

  return ForecastBundle(
    todaysHourly: todaysHourly,
    daily: upcomingDaily,
    week: week.take(7).toList(),
  );
}

DateTime localDateTimeFromEpoch(int timestamp, int utcOffsetSeconds) {
  return DateTime.fromMillisecondsSinceEpoch(timestamp * 1000, isUtc: true)
      .add(Duration(seconds: utcOffsetSeconds));
}

int epochFromLocalIso(String iso, int utcOffsetSeconds) {
  final parsed = DateTime.parse(iso);
  final asUtc = DateTime.utc(
    parsed.year,
    parsed.month,
    parsed.day,
    parsed.hour,
    parsed.minute,
    parsed.second,
  ).subtract(Duration(seconds: utcOffsetSeconds));
  return asUtc.millisecondsSinceEpoch ~/ 1000;
}

String localDateKeyFromEpoch(int timestamp, int utcOffsetSeconds) {
  return _dateKey(localDateTimeFromEpoch(timestamp, utcOffsetSeconds));
}

String _dateKey(DateTime local) {
  final y = local.year.toString().padLeft(4, '0');
  final m = local.month.toString().padLeft(2, '0');
  final d = local.day.toString().padLeft(2, '0');
  return '$y-$m-$d';
}
