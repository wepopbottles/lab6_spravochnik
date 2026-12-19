import 'dart:collection';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
      _products = List.of(await repository.getProducts());
      _categories = List.of(await repository.getCategories());
    } catch (e) {
      error = e.toString().replaceFirst('Exception: ', '');
    }

    isLoading = false;
    notifyListeners();
  }

  Future<void> loadFavorites() async {
    final prefs = await SharedPreferences.getInstance();

    _favorites = (prefs.getStringList('favorites') ?? [])
        .map((id) => int.parse(id))
        .toList();

    notifyListeners();
  }

  Future<void> toggleFavorite(int productId) async {
    if (_favorites.contains(productId)) {
      _favorites.remove(productId);
    } else {
      _favorites.add(productId);
    }

    final prefs = await SharedPreferences.getInstance();

    await prefs.setStringList(
      'favorites',
      _favorites.map((id) => id.toString()).toList(),
    );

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
