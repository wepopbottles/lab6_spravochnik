import 'package:flutter_test/flutter_test.dart';
import 'package:lab6_products/product_api_client.dart';
import 'package:lab6_products/product_repository.dart';
import 'package:lab6_products/product_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('favorites keep the existing key and string ID format', () async {
    SharedPreferences.setMockInitialValues({
      'favorites': ['1', '12'],
    });
    final repository = ProductRepository(ProductApiClient());
    final state = ProductState(repository);
    addTearDown(state.dispose);

    await state.loadFavorites();
    expect(state.favorites, [1, 12]);

    await state.toggleFavorite(34);
    final prefs = await SharedPreferences.getInstance();
    await prefs.reload();
    expect(prefs.getStringList('favorites'), ['1', '12', '34']);

    await state.toggleFavorite(12);
    await prefs.reload();
    expect(prefs.getStringList('favorites'), ['1', '34']);

    final reloadedState = ProductState(repository);
    addTearDown(reloadedState.dispose);
    await reloadedState.loadFavorites();
    expect(reloadedState.favorites, [1, 34]);
  });
}
