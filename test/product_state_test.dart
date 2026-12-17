import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:lab6_products/product_api_client.dart';
import 'package:lab6_products/product_repository.dart';
import 'package:lab6_products/product_state.dart';

class TestProductApiClient extends ProductApiClient {
  late int productId;
  late String category;
  late Future<List<String>> Function() loadCategories;

  @override
  Future<Map<String, dynamic>> getProducts() async => {
    'products': [
      {
        'id': productId,
        'category': category,
        'price': 10,
        'rating': 4,
        'stock': 1,
      },
    ],
  };

  @override
  Future<List<String>> getCategories() => loadCategories();
}

void main() {
  late TestProductApiClient api;
  late ProductState state;

  setUp(() {
    api = TestProductApiClient()
      ..productId = 1
      ..category = 'groceries'
      ..loadCategories = () async => ['groceries'];
    state = ProductState(ProductRepository(api));
  });
  tearDown(() => state.dispose());

  test(
    'category failure preserves the previous catalog and retry replaces it',
    () async {
      await state.loadData();
      state.changeCategory('groceries');

      api
        ..productId = 2
        ..category = 'beauty'
        ..loadCategories = () async => throw Exception('Категории недоступны');
      await state.loadData();

      expect(state.error, 'Категории недоступны');
      expect(state.isLoading, isFalse);
      expect(state.categories, ['Все', 'groceries']);
      expect(state.products.map((product) => product.id), [1]);
      expect(state.filteredProducts.map((product) => product.id), [1]);

      api.loadCategories = () async => ['beauty'];
      await state.loadData();

      expect(state.error, isNull);
      expect(state.categories, ['Все', 'beauty']);
      expect(state.products.map((product) => product.id), [2]);
      expect(state.selectedCategory, 'Все');
      expect(state.filteredProducts.map((product) => product.id), [2]);
    },
  );

  test('a first category failure leaves both lists empty', () async {
    api.loadCategories = () async => throw Exception('Категории недоступны');

    await state.loadData();

    expect(state.error, 'Категории недоступны');
    expect(state.isLoading, isFalse);
    expect(state.categories, isEmpty);
    expect(state.products, isEmpty);
  });

  test(
    'products stay unchanged while the new categories are loading',
    () async {
      await state.loadData();
      final requested = Completer<void>();
      final categories = Completer<List<String>>();
      api
        ..productId = 2
        ..category = 'beauty'
        ..loadCategories = () {
          requested.complete();
          return categories.future;
        };

      final pending = state.loadData();
      await requested.future;
      final idsWhileLoading = state.products
          .map((product) => product.id)
          .toList();
      final categoriesWhileLoading = List<String>.of(state.categories);
      categories.complete(['beauty']);
      await pending;

      expect(idsWhileLoading, [1]);
      expect(categoriesWhileLoading, ['Все', 'groceries']);
      expect(state.categories, ['Все', 'beauty']);
      expect(state.products.map((product) => product.id), [2]);
    },
  );
}
