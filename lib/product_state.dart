
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'product.dart';
import 'product_repository.dart';

class ProductState extends ChangeNotifier {
  final ProductRepository repository;

  ProductState(this.repository);

  List<Product> products = [];
  List<String> categories = [];

  List<int> favorites = [];

  bool isLoading = false;
  String? error;

  String searchText = '';
  String selectedCategory = 'Все';
  String selectedSort = 'По названию';

  bool favoritesOnly = false;

  Future<void> loadData() async {
    isLoading = true;
    error = null;
    notifyListeners();

    try {
      final loadedProducts = await repository.getProducts();
      final loadedCategories = ['Все', ...await repository.getCategories()];

      products = loadedProducts;
      categories = loadedCategories;
      if (!categories.contains(selectedCategory)) {
        selectedCategory = 'Все';
      }
    } catch (e) {
      error = e.toString().replaceFirst('Exception: ', '');
    }

    isLoading = false;
    notifyListeners();
  }

  Future<void> loadFavorites() async {
    final prefs = await SharedPreferences.getInstance();

    favorites = (prefs.getStringList('favorites') ?? [])
        .map((id) => int.parse(id))
        .toList();

    notifyListeners();
  }

  Future<void> toggleFavorite(int productId) async {
    if (favorites.contains(productId)) {
      favorites.remove(productId);
    } else {
      favorites.add(productId);
    }

    final prefs = await SharedPreferences.getInstance();

    await prefs.setStringList(
      'favorites',
      favorites.map((id) => id.toString()).toList(),
    );

    notifyListeners();
  }

  bool isFavorite(int productId) {
    return favorites.contains(productId);
  }

  void changeSearch(String value) {
    searchText = value;
    notifyListeners();
  }

  void changeCategory(String category) {
    selectedCategory = category;
    notifyListeners();
  }

  void changeSort(String sort) {
    selectedSort = sort;
    notifyListeners();
  }

  void changeFavoritesOnly(bool value) {
    favoritesOnly = value;
    notifyListeners();
  }

  List<Product> get filteredProducts {
    List<Product> result = products.where((product) {
      final text = searchText.toLowerCase();

      final matchesSearch =
          product.title.toLowerCase().contains(text) ||
          product.description.toLowerCase().contains(text) ||
          product.brand.toLowerCase().contains(text);

      final matchesCategory =
          selectedCategory == 'Все' ||
          product.category == selectedCategory;

      final matchesFavorite =
          !favoritesOnly || favorites.contains(product.id);

      return matchesSearch && matchesCategory && matchesFavorite;
    }).toList();

    if (selectedSort == 'По названию') {
      result.sort((a, b) => a.title.compareTo(b.title));
    } else if (selectedSort == 'Сначала дешевле') {
      result.sort((a, b) => a.price.compareTo(b.price));
    } else if (selectedSort == 'Сначала дороже') {
      result.sort((a, b) => b.price.compareTo(a.price));
    } else if (selectedSort == 'По рейтингу') {
      result.sort((a, b) => b.rating.compareTo(a.rating));
    }

    return result;
  }
}
