import 'package:flutter_test/flutter_test.dart';
import 'package:lab6_products/product.dart';
import 'package:lab6_products/product_api_client.dart';
import 'package:lab6_products/product_repository.dart';
import 'package:lab6_products/product_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Catalog extends ProductRepository {
  _Catalog(this.items) : super(ProductApiClient());

  final List<Product> items;

  @override
  Future<List<Product>> getProducts() async => items;

  @override
  Future<List<String>> getCategories() async => ['food', 'home'];
}

Product _product(
  int id,
  String title,
  String category,
  double price,
  double rating,
  String description,
  String brand,
) {
  return Product.fromJson({
    'id': id,
    'title': title,
    'category': category,
    'price': price,
    'rating': rating,
    'description': description,
    'brand': brand,
    'stock': 1,
  });
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late ProductState state;
  Iterable<int> ids() => state.filteredProducts.map((product) => product.id);

  setUp(() async {
    SharedPreferences.setMockInitialValues({
      'favorites': ['2', '3'],
    });
    state = ProductState(
      _Catalog([
        _product(3, 'Cocoa', 'food', 25, 2, 'Dark powder', 'North'),
        _product(1, 'Apple', 'food', 10, 3, 'Fresh fruit', 'Orchard'),
        _product(2, 'Board', 'home', 40, 5, 'Wood', 'North'),
      ]),
    );
    await state.loadData();
    await state.loadFavorites();
  });

  tearDown(() => state.dispose());

  test('default selection sorts the full catalog by title', () {
    expect(ids(), [1, 2, 3]);
    expect(state.products.map((product) => product.id), [3, 1, 2]);
  });

  test('title search ignores case', () {
    state.changeSearch('cOc');
    expect(ids(), [3]);
  });

  test('search matches descriptions', () {
    state.changeSearch('FRUIT');
    expect(ids(), [1]);
  });

  test('search matches brands', () {
    state.changeSearch('north');
    expect(ids(), [2, 3]);
  });

  test('search with no matches returns an empty list', () {
    state.changeSearch('missing');
    expect(ids(), isEmpty);
  });

  test('category filter selects products and null clears it', () {
    state.changeCategory('food');
    expect(ids(), [1, 3]);
    state.changeCategory(null);
    expect(ids(), [1, 2, 3]);
  });

  test('favorites filter excludes products outside favorites', () {
    state.changeFavoritesOnly(true);
    expect(ids(), [2, 3]);
  });

  test('search, category and favorites filters are combined', () {
    state.changeSearch('o');
    state.changeCategory('food');
    state.changeFavoritesOnly(true);
    expect(ids(), [3]);
  });

  for (final (sort, expected) in [
    (ProductSort.priceAscending, [1, 3, 2]),
    (ProductSort.priceDescending, [2, 3, 1]),
    (ProductSort.byRating, [2, 1, 3]),
  ]) {
    test('${sort.name} sorts products in the expected order', () {
      state.changeSort(sort);
      expect(ids(), expected);
    });
  }
}
