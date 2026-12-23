import 'package:ecommerce_app/configs/api_config.dart';
import 'package:ecommerce_app/models/product.dart';
import 'package:http/http.dart' as http;

class ProductService {
  List<Product> listProducts = [];

  Future<List<Product>> getAllProducts() async {
    try {
      final url = ApiConfig.uri(ApiConfig.product);
      final response = await http.get(url);
      if (response.statusCode == 200) {
        listProducts = productFromJson(response.body);
      }
    } catch (_) {
      // In case of network errors, listProducts remains empty
    }
    return listProducts;
  }

  Future<List<Product>> getProductsByCategory(String category) async {
    try {
      final url = ApiConfig.uri(ApiConfig.product, {'category': category});
      final response = await http.get(url);
      if (response.statusCode == 200) {
        return productFromJson(response.body);
      }
    } catch (_) {}
    return [];
  }

  Future<List<Product>> searchProducts(String query) async {
    try {
      final url = ApiConfig.uri(ApiConfig.product, {'q': query});
      final response = await http.get(url);
      if (response.statusCode == 200) {
        return productFromJson(response.body);
      }
    } catch (_) {}
    return [];
  }
}
