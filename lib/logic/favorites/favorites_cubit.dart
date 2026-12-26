import 'package:easyweather_v2/data/cache/favorites_store.dart';
import 'package:easyweather_v2/data/model/place.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class FavoritesCubit extends Cubit<List<Place>> {
  FavoritesCubit(this._store) : super(const []);

  final FavoritesStore _store;

  Future<void> load() async {
    emit(await _store.read());
  }

  bool isFavorite(Place place) {
    return state.any((item) => FavoritesStore.samePlace(item, place));
  }

  Future<void> toggle(Place place) async {
    final current = [...state];
    final index =
        current.indexWhere((item) => FavoritesStore.samePlace(item, place));
    if (index >= 0) {
      current.removeAt(index);
    } else {
      current.add(place);
    }
    emit(current);
    await _store.write(current);
  }

  Future<void> remove(Place place) async {
    final current = state
        .where((item) => !FavoritesStore.samePlace(item, place))
        .toList();
    emit(current);
    await _store.write(current);
  }
}
