
import 'dart:convert';
import 'package:http/http.dart' as http;

class ProductApiClient {
  Future<http.Response> _getWithTimeout(Uri uri) {
    return http.get(uri).timeout(const Duration(seconds: 10));
  }

  Future<Map<String, dynamic>> getProducts() async {
    final uri = Uri.https('dummyjson.com', '/products', {
      'limit': '0',
    });

    final response = await _getWithTimeout(uri);

    if (response.statusCode != 200) {
      throw Exception(
        'Ошибка загрузки продуктов. Код: ${response.statusCode}',
      );
    }

    return jsonDecode(response.body) as Map<String, dynamic>;
  }

  Future<List<dynamic>> getCategories() async {
    final uri = Uri.https(
      'dummyjson.com',
      '/products/category-list',
    );

    final response = await _getWithTimeout(uri);

    if (response.statusCode != 200) {
      throw Exception(
        'Ошибка загрузки категорий. Код: ${response.statusCode}',
      );
    }

    return jsonDecode(response.body) as List<dynamic>;
  }
}
