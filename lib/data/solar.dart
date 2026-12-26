import 'dart:math' as math;

/// Approximate sunrise/sunset (unix seconds, UTC) used when a fallback source
/// such as MET Norway does not provide solar times.
({int sunrise, int sunset}) approximateSunTimes({
  required DateTime utcNow,
  required double latitude,
  required double longitude,
}) {
  final day = DateTime.utc(utcNow.year, utcNow.month, utcNow.day);
  final n = day.difference(DateTime.utc(utcNow.year, 1, 1)).inDays + 1;
  final lngHour = longitude / 15.0;

  int compute({required bool sunrise}) {
    final t = n + ((sunrise ? 6 : 18) - lngHour) / 24.0;
    final m = (0.9856 * t) - 3.289;
    var l = m +
        (1.916 * math.sin(_rad(m))) +
        (0.020 * math.sin(2 * _rad(m))) +
        282.634;
    l = _norm(l, 360);
    var ra = _deg(math.atan(0.91764 * math.tan(_rad(l))));
    ra = _norm(ra, 360);
    final lQuad = (l / 90).floor() * 90;
    final raQuad = (ra / 90).floor() * 90;
    ra = (ra + (lQuad - raQuad)) / 15.0;
    final sinDec = 0.39782 * math.sin(_rad(l));
    final cosDec = math.cos(math.asin(sinDec));
    final cosH = (math.cos(_rad(90.833)) - (sinDec * math.sin(_rad(latitude)))) /
        (cosDec * math.cos(_rad(latitude)));
    if (cosH > 1 || cosH < -1) {
      final fallbackHour = sunrise ? 6 : 18;
      return day
              .add(Duration(hours: fallbackHour))
              .millisecondsSinceEpoch ~/
          1000;
    }
    var h = sunrise ? 360 - _deg(math.acos(cosH)) : _deg(math.acos(cosH));
    h /= 15.0;
    final localMean = h + ra - (0.06571 * t) - 6.622;
    var ut = localMean - lngHour;
    ut = _norm(ut, 24);
    final hours = ut.floor();
    final minutes = ((ut - hours) * 60).round();
    return day
            .add(Duration(hours: hours, minutes: minutes))
            .millisecondsSinceEpoch ~/
        1000;
  }

  return (sunrise: compute(sunrise: true), sunset: compute(sunrise: false));
}

double _rad(double deg) => deg * math.pi / 180.0;
double _deg(double rad) => rad * 180.0 / math.pi;

double _norm(double value, double max) {
  var result = value;
  while (result < 0) {
    result += max;
  }
  while (result >= max) {
    result -= max;
  }
  return result;
}
