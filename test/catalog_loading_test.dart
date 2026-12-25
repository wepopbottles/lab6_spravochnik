import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:lab6_products/product.dart';
import 'package:lab6_products/product_api_client.dart';
import 'package:lab6_products/product_repository.dart';
import 'package:lab6_products/product_state.dart';

class _RepositoryMock implements ProductRepository {
  final calls = <String>[];
  Future<List<Product>> Function() productsResponse = () async => [];
  Future<List<String>> Function() categoriesResponse = () async => [];

  @override
  ProductApiClient get apiClient => throw UnsupportedError('No real API');

  @override
  Future<List<Product>> getProducts() {
    calls.add('products');
    return productsResponse();
  }

  @override
  Future<List<String>> getCategories() {
    calls.add('categories');
    return categoriesResponse();
  }
}

Product _product(int id, String category) => Product.fromJson({
  'id': id,
  'category': category,
  'price': 10,
  'rating': 4,
  'stock': 1,
});

void main() {
  final oldProduct = _product(1, 'groceries');
  final newProduct = _product(2, 'beauty');
  late _RepositoryMock repository;
  late ProductState state;

  setUp(() {
    repository = _RepositoryMock()
      ..productsResponse = (() async => [oldProduct])
      ..categoriesResponse = () async => ['groceries'];
    state = ProductState(repository);
  });
  tearDown(() => state.dispose());

  test(
    'successful load requests products and categories once in order',
    () async {
      await state.loadData();

      expect(repository.calls, ['products', 'categories']);
      expect(state.products, [oldProduct]);
      expect(state.categories, ['groceries']);
      expect(state.error, isNull);
    },
  );

  test('pending products prevent a premature categories request', () async {
    final products = Completer<List<Product>>();
    repository.productsResponse = () => products.future;
    final pending = state.loadData();

    expect(repository.calls, ['products']);
    expect(state.isLoading, isTrue);
    products.complete([oldProduct]);
    await pending;

    expect(repository.calls, ['products', 'categories']);
    expect(state.products, [oldProduct]);
  });

  test(
    'product failure skips categories and preserves the prior catalog',
    () async {
      await state.loadData();
      repository.calls.clear();
      repository.productsResponse = () async =>
          throw Exception('Products failed');

      await state.loadData();

      expect(repository.calls, ['products']);
      expect(state.products, [oldProduct]);
      expect(state.categories, ['groceries']);
      expect(state.error, 'Products failed');
      expect(state.isLoading, isFalse);
    },
  );

  test('category failure preserves the prior catalog and selection', () async {
    await state.loadData();
    state.changeCategory('groceries');
    repository.calls.clear();
    repository
      ..productsResponse = (() async => [newProduct])
      ..categoriesResponse = () async => throw Exception('Categories failed');

    await state.loadData();

    expect(repository.calls, ['products', 'categories']);
    expect(state.products, [oldProduct]);
    expect(state.categories, ['groceries']);
    expect(state.selectedCategory, 'groceries');
    expect(state.error, 'Categories failed');
  });

  test(
    'only publishes the new catalog after the single categories response',
    () async {
      await state.loadData();
      repository.calls.clear();
      final categories = Completer<List<String>>();
      final requested = Completer<void>();
      repository
        ..productsResponse = (() async => [newProduct])
        ..categoriesResponse = () {
          requested.complete();
          return categories.future;
        };

      final pending = state.loadData();
      await requested.future;
      expect(state.products, [oldProduct]);
      expect(state.categories, ['groceries']);
      expect(state.isLoading, isTrue);
      categories.complete(['beauty']);
      await pending;

      expect(repository.calls, ['products', 'categories']);
      expect(state.products, [newProduct]);
      expect(state.categories, ['beauty']);
    },
  );

  test('retry reloads both lists once and clears the previous error', () async {
    repository.categoriesResponse = () async => throw Exception('Try again');
    await state.loadData();
    expect(state.error, 'Try again');
    repository.categoriesResponse = () async => ['groceries'];

    await state.loadData();

    expect(repository.calls, [
      'products',
      'categories',
      'products',
      'categories',
    ]);
    expect(state.error, isNull);
    expect(state.products, [oldProduct]);
    expect(state.categories, ['groceries']);
  });

  test(
    'a category that remains available stays selected after one reload',
    () async {
      state.changeCategory('groceries');
      await state.loadData();

      expect(repository.calls, ['products', 'categories']);
      expect(state.selectedCategory, 'groceries');
      expect(state.filteredProducts, [oldProduct]);
    },
  );

  test('a removed category resets after one successful reload', () async {
    await state.loadData();
    state.changeCategory('groceries');
    repository.calls.clear();
    repository
      ..productsResponse = (() async => [newProduct])
      ..categoriesResponse = () async => ['beauty'];

    await state.loadData();

    expect(repository.calls, ['products', 'categories']);
    expect(state.selectedCategory, isNull);
    expect(state.filteredProducts, [newProduct]);
  });
}
