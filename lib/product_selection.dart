import 'product.dart';

enum ProductSort {
  byName('По названию'),
  priceAscending('Сначала дешевле'),
  priceDescending('Сначала дороже'),
  byRating('По рейтингу');

  const ProductSort(this.label);

  final String label;
}

List<Product> selectProducts(
  Iterable<Product> products, {
  required String searchText,
  required String? category,
  required bool favoritesOnly,
  required Iterable<int> favoriteIds,
  required ProductSort sort,
}) {
  final text = searchText.toLowerCase();
  final result = products.where((product) {
    final matchesSearch =
        product.title.toLowerCase().contains(text) ||
        product.description.toLowerCase().contains(text) ||
        product.brand.toLowerCase().contains(text);

    final matchesCategory = category == null || product.category == category;

    final matchesFavorite = !favoritesOnly || favoriteIds.contains(product.id);

    return matchesSearch && matchesCategory && matchesFavorite;
  }).toList();

  result.sort(switch (sort) {
    ProductSort.byName => (a, b) => a.title.compareTo(b.title),
    ProductSort.priceAscending => (a, b) => a.price.compareTo(b.price),
    ProductSort.priceDescending => (a, b) => b.price.compareTo(a.price),
    ProductSort.byRating => (a, b) => b.rating.compareTo(a.rating),
  });

  return result;
}
