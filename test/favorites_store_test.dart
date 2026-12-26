import 'package:easyweather_v2/data/cache/favorites_store.dart';
import 'package:easyweather_v2/data/cache/key_value_store.dart';
import 'package:easyweather_v2/data/model/place.dart';
import 'package:easyweather_v2/logic/favorites/favorites_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const jiParana = Place(
    name: 'Ji-Paraná',
    uf: 'RO',
    latitude: -10.88,
    longitude: -61.95,
    ibgeCode: '1100122',
  );
  const manaus = Place(
    name: 'Manaus',
    uf: 'AM',
    latitude: -3.10,
    longitude: -60.02,
    ibgeCode: '1302603',
  );

  test('persists favorite cities locally and restores them', () async {
    final store = FavoritesStore(MemoryKeyValueStore());
    await store.write([jiParana, manaus]);
    final restored = await store.read();
    expect(restored.map((place) => place.displayName), [
      'Ji-Paraná, RO',
      'Manaus, AM',
    ]);
  });

  test('favorites cubit toggles and removes cities', () async {
    final cubit = FavoritesCubit(FavoritesStore(MemoryKeyValueStore()));
    await cubit.load();
    expect(cubit.state, isEmpty);

    await cubit.toggle(jiParana);
    expect(cubit.isFavorite(jiParana), isTrue);
    expect(cubit.state, hasLength(1));

    await cubit.toggle(manaus);
    expect(cubit.state, hasLength(2));

    await cubit.remove(jiParana);
    expect(cubit.isFavorite(jiParana), isFalse);
    expect(cubit.state.single.displayName, 'Manaus, AM');
  });
}
