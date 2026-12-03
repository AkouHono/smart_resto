import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:smart_restaurant/app.dart';
import 'package:smart_restaurant/services/api_client.dart';
import 'package:smart_restaurant/services/staff_session.dart';

const staffCode = 'code-test';

/// In-memory fake of the backend, enough for the widget tests.
class FakeBackend {
  final requests = <http.Request>[];
  final categories = <Map<String, dynamic>>[
    {'id': 1, 'name': 'Plats', 'description': 'Nos spécialités', 'position': 10},
    {'id': 2, 'name': 'Boissons', 'description': null, 'position': 20},
  ];
  final products = <Map<String, dynamic>>[
    {
      'id': 1,
      'name': 'Garba',
      'description': 'Attiéké et thon',
      'price': '2000.00',
      'category_id': 1,
      'is_available': true,
      'image_url': null,
      'position': 10,
    },
    {
      'id': 2,
      'name': 'Soupe',
      'description': null,
      'price': '1500.00',
      'category_id': 1,
      'is_available': false,
      'image_url': null,
      'position': 20,
    },
  ];

  late final client = MockClient((request) async {
    requests.add(request);
    final path = request.url.path;
    final staff = request.headers['X-Admin-Key'] == staffCode;

    http.Response json(Object body, [int status = 200]) => http.Response.bytes(
        utf8.encode(jsonEncode(body)), status,
        headers: {'content-type': 'application/json'});
    final unauthorized = json({'detail': 'invalid'}, 401);

    if (request.method == 'GET' && path == '/categories/') return json(categories);
    if (request.method == 'GET' && path == '/products/') return json(products);
    if (path == '/auth/check') return staff ? json({'status': 'ok'}) : unauthorized;

    if (!staff) return unauthorized;

    final imageMatch = RegExp(r'^/products/(\d+)/image$').firstMatch(path);
    if (imageMatch != null) {
      final id = int.parse(imageMatch.group(1)!);
      final product = products.firstWhere((p) => p['id'] == id);
      product['image_url'] = request.method == 'POST' ? '/media/products/uploaded.jpg' : null;
      return json(product);
    }

    final body = request.body.isEmpty ? <String, dynamic>{} : jsonDecode(request.body) as Map;

    if (request.method == 'POST' && path == '/products/') {
      final created = {...body, 'id': products.length + 10};
      products.add(Map<String, dynamic>.from(created));
      return json(created, 201);
    }
    final productMatch = RegExp(r'^/products/(\d+)$').firstMatch(path);
    if (productMatch != null) {
      final id = int.parse(productMatch.group(1)!);
      final product = products.firstWhere((p) => p['id'] == id);
      if (request.method == 'PATCH') {
        product.addAll(Map<String, dynamic>.from(body));
        return json(product);
      }
      if (request.method == 'DELETE') {
        products.remove(product);
        return http.Response('', 204);
      }
    }
    if (request.method == 'POST' && path == '/categories/') {
      final created = {...body, 'id': categories.length + 10};
      categories.add(Map<String, dynamic>.from(created));
      return json(created, 201);
    }
    return json({'detail': 'Not found'}, 404);
  });

  ApiClient api() => ApiClient(baseUrl: 'http://api.test', httpClient: client);
}

Widget buildApp(ApiClient api) => MultiProvider(
      providers: [
        Provider<ApiClient>.value(value: api),
        ChangeNotifierProvider<StaffSession>(create: (_) => StaffSession(api)),
      ],
      child: const SmartRestaurantApp(),
    );
