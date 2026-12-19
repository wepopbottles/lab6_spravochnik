import 'dart:collection';

import 'package:flutter/material.dart';

import 'favorites_storage.dart';
import 'product.dart';
import 'product_repository.dart';

enum ProductSort {
  byName('По названию'),
  priceAscending('Сначала дешевле'),
  priceDescending('Сначала дороже'),
  byRating('По рейтингу');

  const ProductSort(this.label);

  final String label;
}

class ProductState extends ChangeNotifier {
  final ProductRepository repository;
  final _favoritesStorage = const FavoritesStorage();

  ProductState(this.repository);

  List<Product> _products = [];
  List<String> _categories = [];

  List<int> _favorites = [];

  List<Product> get products => UnmodifiableListView(_products);
  List<String> get categories => UnmodifiableListView(_categories);
  List<int> get favorites => UnmodifiableListView(_favorites);

  bool isLoading = false;
  String? error;

  String searchText = '';
  String? selectedCategory;
  ProductSort selectedSort = ProductSort.byName;

  bool favoritesOnly = false;

  Future<void> loadData() async {
    isLoading = true;
    error = null;
    notifyListeners();

    try {
      final loadedProducts = List.of(await repository.getProducts());
      final loadedCategories = List.of(await repository.getCategories());

      _products = loadedProducts;
      _categories = loadedCategories;
      if (!_categories.contains(selectedCategory)) {
        selectedCategory = null;
      }
    } catch (e) {
      error = e.toString().replaceFirst('Exception: ', '');
    }

    isLoading = false;
    notifyListeners();
  }

  Future<void> loadFavorites() async {
    _favorites = await _favoritesStorage.load();
    notifyListeners();
  }

  Future<void> toggleFavorite(int productId) async {
    if (_favorites.contains(productId)) {
      _favorites.remove(productId);
    } else {
      _favorites.add(productId);
    }

    await _favoritesStorage.save(_favorites);

    notifyListeners();
  }

  bool isFavorite(int productId) {
    return _favorites.contains(productId);
  }

  void changeSearch(String value) {
    searchText = value;
    notifyListeners();
  }

  void changeCategory(String? category) {
    selectedCategory = category;
    notifyListeners();
  }

  void changeSort(ProductSort sort) {
    selectedSort = sort;
    notifyListeners();
  }

  void changeFavoritesOnly(bool value) {
    favoritesOnly = value;
    notifyListeners();
  }

  List<Product> get filteredProducts {
    List<Product> result = _products.where((product) {
      final text = searchText.toLowerCase();

      final matchesSearch =
          product.title.toLowerCase().contains(text) ||
          product.description.toLowerCase().contains(text) ||
          product.brand.toLowerCase().contains(text);

      final matchesCategory =
          selectedCategory == null ||
          product.category == selectedCategory;

      final matchesFavorite =
          !favoritesOnly || _favorites.contains(product.id);

      return matchesSearch && matchesCategory && matchesFavorite;
    }).toList();

    result.sort(switch (selectedSort) {
      ProductSort.byName => (a, b) => a.title.compareTo(b.title),
      ProductSort.priceAscending => (a, b) => a.price.compareTo(b.price),
      ProductSort.priceDescending => (a, b) => b.price.compareTo(a.price),
      ProductSort.byRating => (a, b) => b.rating.compareTo(a.rating),
    });

    return result;
  }
}
