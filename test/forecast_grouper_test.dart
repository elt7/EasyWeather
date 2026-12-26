import 'package:easyweather_v2/data/forecast_grouper.dart';
import 'package:easyweather_v2/data/model/forecast_model.dart';
import 'package:flutter_test/flutter_test.dart';

Forecast _hour(String localIso, int offset, {num temp = 26}) {
  return Forecast(
    dateTime: epochFromLocalIso(localIso, offset),
    temperature: temp,
    icon: '10d',
    condition: 'Chuva',
    localDate: localIso.split('T').first,
    utcOffsetSeconds: offset,
  );
}

Forecast _day(String date, int offset) {
  return Forecast(
    dateTime: epochFromLocalIso('${date}T12:00', offset),
    temperature: 30,
    tempMin: 24,
    tempMax: 30,
    icon: '02d',
    condition: 'Parcialmente nublado',
    localDate: date,
    utcOffsetSeconds: offset,
  );
}

void main() {
  test('groups today hours and upcoming days in America/Manaus UTC-4', () {
    const offset = -4 * 3600;
    // 12:15 in Manaus == 16:15 UTC
    final nowUtc = DateTime.utc(2026, 12, 26, 16, 15);
    final hourly = [
      for (var h = 0; h < 24; h++)
        _hour('2026-12-26T${h.toString().padLeft(2, '0')}:00', offset),
      for (var h = 0; h < 24; h++)
        _hour('2026-12-27T${h.toString().padLeft(2, '0')}:00', offset),
    ];
    final daily = [
      _day('2026-12-26', offset),
      _day('2026-12-27', offset),
      _day('2026-12-28', offset),
      _day('2026-12-29', offset),
      _day('2026-12-30', offset),
      _day('2026-12-31', offset),
      _day('2027-01-01', offset),
    ];

    final grouped = groupForecasts(
      hourly: hourly,
      daily: daily,
      nowUtc: nowUtc,
      utcOffsetSeconds: offset,
    );

    expect(grouped.todaysHourly, isNotEmpty);
    expect(
      grouped.todaysHourly.every((item) => item.localDate == '2026-12-26'),
      isTrue,
    );
    expect(
      grouped.todaysHourly.first.dateTime,
      epochFromLocalIso('2026-12-26T12:00', offset),
    );
    expect(grouped.daily.map((e) => e.localDate).toList(), [
      '2026-12-27',
      '2026-12-28',
      '2026-12-29',
      '2026-12-30',
      '2026-12-31',
      '2027-01-01',
    ]);
  });

  test('does not depend on a hardcoded 11:00 slot in UTC-3', () {
    const offset = -3 * 3600;
    final nowUtc = DateTime.utc(2026, 12, 26, 18, 0); // 15:00 in São Paulo
    final daily = [
      _day('2026-12-26', offset),
      _day('2026-12-27', offset),
      _day('2026-12-28', offset),
      _day('2026-12-29', offset),
      _day('2026-12-30', offset),
      _day('2026-12-31', offset),
    ];
    final grouped = groupForecasts(
      hourly: [
        _hour('2026-12-26T14:00', offset),
        _hour('2026-12-26T15:00', offset),
        _hour('2026-12-26T16:00', offset),
      ],
      daily: daily,
      nowUtc: nowUtc,
      utcOffsetSeconds: offset,
    );

    expect(grouped.todaysHourly.map((e) => e.localDate).toSet(), {'2026-12-26'});
    expect(grouped.daily.length, 5);
    expect(grouped.daily.first.localDate, '2026-12-27');
    expect(grouped.week.first.localDate, '2026-12-26');
    expect(grouped.week.length, 6);
  });
}
