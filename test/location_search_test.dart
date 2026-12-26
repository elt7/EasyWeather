import 'package:easyweather_v2/data/location/brazil_states.dart';
import 'package:easyweather_v2/data/location/text_normalize.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('normalizes accents for Brazilian city search', () {
    expect(normalizeSearchText('Belém'), 'belem');
    expect(normalizeSearchText('São Paulo'), 'sao paulo');
    expect(normalizeSearchText('Macapá'), 'macapa');
  });

  test('parses city and UF disambiguation', () {
    final manaus = parseCityQuery('Manaus, AM');
    expect(manaus.city, 'Manaus');
    expect(manaus.uf, 'AM');

    final belem = parseCityQuery('Belém PA');
    expect(belem.city, 'Belém');
    expect(belem.uf, 'PA');
  });

  test('maps state names to UF', () {
    expect(ufFromStateName('Amazonas'), 'AM');
    expect(ufFromStateName('Pará'), 'PA');
    expect(utcOffsetSecondsForUf('AM'), -4 * 3600);
    expect(utcOffsetSecondsForUf('SP'), -3 * 3600);
  });
}
