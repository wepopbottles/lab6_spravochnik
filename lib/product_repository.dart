
import 'product.dart';
import 'product_api_client.dart';

class ProductRepository {
  final ProductApiClient apiClient;

  ProductRepository(this.apiClient);

  Future<List<Product>> getProducts() async {
    final data = await apiClient.getProducts();

    final productsJson = data['products'] as List;

    return productsJson.map((item) {
      return Product.fromJson(item as Map<String, dynamic>);
    }).toList();
  }

  Future<List<String>> getCategories() async {
    final data = await apiClient.getCategories();

    return data.map((category) {
      return category.toString();
    }).toList();
  }
}
