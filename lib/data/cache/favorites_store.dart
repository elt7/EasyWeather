import 'dart:convert';

import 'package:easyweather_v2/data/cache/key_value_store.dart';
import 'package:easyweather_v2/data/model/place.dart';

class FavoritesStore {
  FavoritesStore(this._store);

  static const storageKey = 'easyweather.favorites.v1';

  final KeyValueStore _store;

  Future<List<Place>> read() async {
    final raw = await _store.getString(storageKey);
    if (raw == null || raw.isEmpty) return const [];
    try {
      return decode(raw);
    } catch (_) {
      return const [];
    }
  }

  Future<void> write(List<Place> places) async {
    await _store.setString(storageKey, encode(places));
  }

  static String encode(List<Place> places) {
    return json.encode(places.map((place) => place.toMap()).toList());
  }

  static List<Place> decode(String raw) {
    final decoded = json.decode(raw);
    if (decoded is! List) return const [];
    return decoded
        .whereType<Map>()
        .map((item) => Place.fromMap(Map<String, dynamic>.from(item)))
        .where((place) => place.name.trim().isNotEmpty)
        .toList();
  }

  static bool samePlace(Place a, Place b) {
    if (a.ibgeCode != null &&
        a.ibgeCode!.isNotEmpty &&
        a.ibgeCode == b.ibgeCode) {
      return true;
    }
    final sameName = a.name.toLowerCase() == b.name.toLowerCase();
    final sameUf = (a.uf ?? '').toUpperCase() == (b.uf ?? '').toUpperCase();
    if (sameName && sameUf) return true;
    return (a.latitude - b.latitude).abs() < 0.05 &&
        (a.longitude - b.longitude).abs() < 0.05;
  }
}
