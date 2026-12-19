import 'package:flutter_test/flutter_test.dart';
import 'package:lab6_products/product.dart';
import 'package:lab6_products/product_api_client.dart';
import 'package:lab6_products/product_repository.dart';
import 'package:lab6_products/product_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _CatalogRepository extends ProductRepository {
  _CatalogRepository() : super(ProductApiClient());

  final catalog = <Product>[];
  final categoryList = ['groceries'];

  @override
  Future<List<Product>> getProducts() async => catalog;

  @override
  Future<List<String>> getCategories() async => categoryList;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'catalog and favorites can only be changed through state methods',
    () async {
      SharedPreferences.setMockInitialValues({
        'favorites': ['1'],
      });
      final repository = _CatalogRepository();
      final state = ProductState(repository);
      addTearDown(state.dispose);

      await state.loadData();
      await state.loadFavorites();

      expect(state.products.clear, throwsUnsupportedError);
      expect(() => state.categories.add('fruit'), throwsUnsupportedError);
      expect(() => state.favorites.remove(1), throwsUnsupportedError);
      repository.categoryList.add('fruit');
      expect(state.categories, ['groceries']);

      await state.toggleFavorite(2);
      expect(state.favorites, [1, 2]);
      await state.toggleFavorite(1);
      expect(state.favorites, [2]);
    },
  );
}
