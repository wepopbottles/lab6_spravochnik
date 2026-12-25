import 'product.dart';
import 'product_repository.dart';

Future<({List<Product> products, List<String> categories})> loadCatalog(
  ProductRepository repository,
) async {
  final products = List.of(await repository.getProducts());
  final categories = List.of(await repository.getCategories());
  return (products: products, categories: categories);
}
