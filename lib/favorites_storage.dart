import 'package:shared_preferences/shared_preferences.dart';

class FavoritesStorage {
  const FavoritesStorage();

  static const _key = 'favorites';

  Future<List<int>> load() async {
    final prefs = await SharedPreferences.getInstance();
    return (prefs.getStringList(_key) ?? []).map(int.parse).toList();
  }

  Future<void> save(List<int> productIds) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      _key,
      productIds.map((id) => id.toString()).toList(),
    );
  }
}
