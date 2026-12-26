import 'package:intl/intl.dart';

DateTime locationDateTime(int timeStamp, {int utcOffsetSeconds = -3 * 3600}) {
  return DateTime.fromMillisecondsSinceEpoch(timeStamp * 1000, isUtc: true)
      .add(Duration(seconds: utcOffsetSeconds));
}

String formatTime(int timeStamp, {int utcOffsetSeconds = -3 * 3600}) {
  final dateTime = locationDateTime(timeStamp, utcOffsetSeconds: utcOffsetSeconds);
  return DateFormat('HH:mm', 'pt_BR').format(dateTime);
}

String formatDate(int timeStamp, {int utcOffsetSeconds = -3 * 3600}) {
  final dateTime = locationDateTime(timeStamp, utcOffsetSeconds: utcOffsetSeconds);
  return DateFormat('dd/MM/yyyy', 'pt_BR').format(dateTime);
}

String formatDay(int timeStamp, {int utcOffsetSeconds = -3 * 3600}) {
  final dateTime = locationDateTime(timeStamp, utcOffsetSeconds: utcOffsetSeconds);
  return DateFormat('EEE', 'pt_BR').format(dateTime);
}

String formatTimeHr(int timeStamp, {int utcOffsetSeconds = -3 * 3600}) {
  final dateTime = locationDateTime(timeStamp, utcOffsetSeconds: utcOffsetSeconds);
  return DateFormat('HH', 'pt_BR').format(dateTime);
}

String getGreetings({DateTime? now}) {
  final dateTime = now ?? DateTime.now();

  if (dateTime.hour >= 5 && dateTime.hour < 12) {
    return 'Bom dia!';
  }

  if (dateTime.hour >= 12 && dateTime.hour < 18) {
    return 'Boa tarde!';
  }
  return 'Boa noite!';
}

List<int> todayMiliSecEpoch() {
  final today = DateTime.now();
  final todayMidnight = DateTime(today.year, today.month, today.day);
  final tomorrowMidnight = todayMidnight.add(const Duration(days: 1));

  return [
    todayMidnight.millisecondsSinceEpoch,
    tomorrowMidnight.millisecondsSinceEpoch
  ];
}

String formatTemperature(num value) => '${value.toStringAsFixed(1)}°C';
