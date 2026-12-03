import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';

import '../config/api_config.dart';
import '../models/category.dart';
import '../models/order.dart';
import '../models/product.dart';
import '../models/restaurant_table.dart';

/// Error with a message that can be shown to the user.
class ApiException implements Exception {
  final int? statusCode;
  final String message;
  const ApiException(this.message, {this.statusCode});

  bool get isUnauthorized => statusCode == 401;

  @override
  String toString() => message;
}

/// Single entry point to the FastAPI backend.
class ApiClient {
  ApiClient({http.Client? httpClient, String? baseUrl})
      : _http = httpClient ?? http.Client(),
        _baseUrl = baseUrl ?? ApiConfig.baseUrl;

  final http.Client _http;
  final String _baseUrl;

  /// Staff access code, sent in the X-Admin-Key header once the staff member is logged in.
  String? staffCode;

  // ---------- Menu (public) ----------

  Future<List<Category>> getCategories() async {
    final data = await _get('/categories/') as List;
    return data.map((e) => Category.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<List<Product>> getProducts({int? categoryId, bool availableOnly = false}) async {
    final data = await _get('/products/', {
      if (categoryId != null) 'category_id': '$categoryId',
      if (availableOnly) 'available_only': 'true',
    }) as List;
    return data.map((e) => Product.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<List<RestaurantTable>> getTables() async {
    final data = await _get('/tables/') as List;
    return data.map((e) => RestaurantTable.fromJson(e as Map<String, dynamic>)).toList();
  }

  // ---------- Staff ----------

  /// Checks a staff code without keeping it. Throws ApiException(401) if it is wrong.
  Future<void> checkStaffCode(String code) =>
      _run(() => _http.get(_uri('/auth/check'), headers: _headers(code: code)));

  // ---------- Menu management (staff) ----------

  Future<Category> createCategory(CategoryInput input) async =>
      Category.fromJson(await _send('POST', '/categories/', input.toJson()) as Map<String, dynamic>);

  Future<Category> updateCategory(int id, CategoryInput input) async => Category.fromJson(
      await _send('PATCH', '/categories/$id', input.toJson()) as Map<String, dynamic>);

  Future<void> deleteCategory(int id) => _send('DELETE', '/categories/$id');

  Future<Product> createProduct(ProductInput input) async =>
      Product.fromJson(await _send('POST', '/products/', input.toJson()) as Map<String, dynamic>);

  Future<Product> updateProduct(int id, ProductInput input) async => Product.fromJson(
      await _send('PATCH', '/products/$id', input.toJson()) as Map<String, dynamic>);

  Future<Product> setProductAvailability(int id, bool available) async => Product.fromJson(
      await _send('PATCH', '/products/$id', {'is_available': available}) as Map<String, dynamic>);

  Future<void> deleteProduct(int id) => _send('DELETE', '/products/$id');

  /// Uploads the product picture (JPEG, PNG or WebP). Replaces the previous one.
  Future<Product> uploadProductImage(int id, List<int> bytes, String filename) async {
    final data = await _run(() async {
      final request = http.MultipartRequest('POST', _uri('/products/$id/image'))
        ..headers.addAll(_headers())
        ..files.add(http.MultipartFile.fromBytes(
          'file',
          bytes,
          filename: filename,
          contentType: _imageMediaType(filename),
        ));
      return http.Response.fromStream(await _http.send(request));
    }, timeout: const Duration(seconds: 60));
    return Product.fromJson(data as Map<String, dynamic>);
  }

  Future<Product> deleteProductImage(int id) async =>
      Product.fromJson(await _send('DELETE', '/products/$id/image') as Map<String, dynamic>);

  static MediaType _imageMediaType(String filename) {
    final name = filename.toLowerCase();
    if (name.endsWith('.png')) return MediaType('image', 'png');
    if (name.endsWith('.webp')) return MediaType('image', 'webp');
    return MediaType('image', 'jpeg');
  }

  // ---------- Orders ----------

  Future<Order> createOrder(OrderRequest request) async {
    final data = await _send('POST', '/orders/', request.toJson());
    return Order.fromJson(data as Map<String, dynamic>);
  }

  Future<List<Order>> getOrders({OrderStatus? status}) async {
    final data = await _get('/orders/', {if (status != null) 'status': status.value}) as List;
    return data.map((e) => Order.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<Order> getOrder(int id) async =>
      Order.fromJson(await _get('/orders/$id') as Map<String, dynamic>);

  Future<Order> updateOrderStatus(int id, OrderStatus status) async {
    final data = await _send('PATCH', '/orders/$id/status', {'status': status.value});
    return Order.fromJson(data as Map<String, dynamic>);
  }

  // ---------- HTTP helpers ----------

  Map<String, String> _headers({String? code, bool json = false}) {
    final key = code ?? staffCode;
    return {
      'Accept': 'application/json',
      if (json) 'Content-Type': 'application/json',
      if (key != null && key.isNotEmpty) 'X-Admin-Key': key,
    };
  }

  Uri _uri(String path, [Map<String, String>? query]) => Uri.parse('$_baseUrl$path')
      .replace(queryParameters: (query == null || query.isEmpty) ? null : query);

  Future<dynamic> _get(String path, [Map<String, String>? query]) =>
      _run(() => _http.get(_uri(path, query), headers: _headers()));

  Future<dynamic> _send(String method, String path, [Object? body]) => _run(() async {
        final request = http.Request(method, _uri(path))
          ..headers.addAll(_headers(json: body != null));
        if (body != null) request.body = jsonEncode(body);
        return http.Response.fromStream(await _http.send(request));
      });

  Future<dynamic> _run(Future<http.Response> Function() call, {Duration? timeout}) async {
    final http.Response response;
    try {
      response = await call().timeout(timeout ?? ApiConfig.timeout);
    } on TimeoutException {
      throw const ApiException('Le serveur met trop de temps à répondre.');
    } catch (_) {
      throw const ApiException('Impossible de joindre le serveur. Vérifiez votre connexion.');
    }

    final body = response.bodyBytes.isEmpty ? null : jsonDecode(utf8.decode(response.bodyBytes));
    if (response.statusCode >= 200 && response.statusCode < 300) return body;
    throw ApiException(_errorMessage(response.statusCode, body), statusCode: response.statusCode);
  }

  static String _errorMessage(int status, dynamic body) {
    final detail = body is Map ? body['detail'] : null;
    if (status == 401) return 'Code d\'accès personnel incorrect.';
    if (detail is String) return detail;
    if (status == 422) return 'Certaines informations sont invalides.';
    if (status == 503) return 'Service momentanément indisponible.';
    return 'Erreur inattendue ($status).';
  }
}
