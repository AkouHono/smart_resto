import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';
import 'package:smart_restaurant/app.dart';
import 'package:smart_restaurant/models/order.dart';
import 'package:smart_restaurant/services/api_client.dart';
import 'package:smart_restaurant/utils/format.dart';

ApiClient fakeApi() => ApiClient(
      baseUrl: 'http://api.test',
      httpClient: MockClient((request) async {
        final json = switch (request.url.path) {
          '/categories/' => [
              {'id': 1, 'name': 'Plats'},
            ],
          '/products/' => [
              {
                'id': 1,
                'name': 'Garba',
                'description': 'Attiéké et thon',
                'price': '2000.00',
                'category_id': 1,
                'is_available': true,
              },
              {
                'id': 2,
                'name': 'Soupe',
                'description': null,
                'price': '1500.00',
                'category_id': 1,
                'is_available': false,
              },
            ],
          _ => {'detail': 'Not found'},
        };
        return http.Response.bytes(utf8.encode(jsonEncode(json)), 200,
            headers: {'content-type': 'application/json'});
      }),
    );

void main() {
  setUpAll(() => initializeDateFormatting('fr_FR'));

  testWidgets('home -> menu shows products from the API', (tester) async {
    await tester.pumpWidget(
      Provider<ApiClient>.value(value: fakeApi(), child: const SmartRestaurantApp()),
    );
    expect(find.text('Smart Restaurant'), findsOneWidget);

    await tester.tap(find.text('Voir le menu et commander'));
    await tester.pumpAndSettle();

    expect(find.text('Plats'), findsOneWidget);
    expect(find.text('Garba'), findsOneWidget);
    expect(find.text('Indisponible'), findsOneWidget);
    expect(find.textContaining('2'), findsWidgets);
  });

  test('order request never contains a price', () {
    const request = OrderRequest(
      customerName: 'Awa',
      customerPhone: '0700000001',
      tableId: 3,
      quantities: {1: 2},
    );
    final json = request.toJson();
    expect(json['items'], [
      {'product_id': 1, 'quantity': 2},
    ]);
    expect(jsonEncode(json).contains('price'), isFalse);
    expect((json['customer'] as Map).containsKey('email'), isFalse);
  });

  test('status order and FCFA format', () {
    expect(OrderStatus.pending.next, OrderStatus.preparing);
    expect(OrderStatus.completed.next, isNull);
    expect(parseAmount('8.50'), 8.5);
    expect(formatPrice(6000).replaceAll(RegExp(r'\s'), ' '), '6 000 FCFA');
  });

  test('API error detail is shown to the user', () async {
    final api = ApiClient(
      baseUrl: 'http://api.test',
      httpClient: MockClient((_) async => http.Response(
          jsonEncode({'detail': 'Products currently unavailable: Soupe'}), 409)),
    );
    expect(
      () => api.createOrder(const OrderRequest(
          customerName: 'A', customerPhone: '0700000001', quantities: {2: 1})),
      throwsA(isA<ApiException>()
          .having((e) => e.message, 'message', contains('Soupe'))
          .having((e) => e.statusCode, 'status', 409)),
    );
  });

  testWidgets('layout fits a phone screen', (tester) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      Provider<ApiClient>.value(value: fakeApi(), child: const SmartRestaurantApp()),
    );
    await tester.tap(find.text('Voir le menu et commander'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byType(Card), findsNWidgets(2));
  });
}
