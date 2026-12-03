import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:smart_restaurant/config/api_config.dart';
import 'package:smart_restaurant/services/api_client.dart';

import 'helpers.dart';
import 'staff_test.dart' show openMenuAdmin;

void main() {
  setUpAll(() => initializeDateFormatting('fr_FR'));

  test('uploaded pictures are served by the API', () {
    expect(ApiConfig.resolveMediaUrl('/media/products/a.jpg'),
        '${ApiConfig.baseUrl}/media/products/a.jpg');
    expect(ApiConfig.resolveMediaUrl('https://cdn.test/a.jpg'), 'https://cdn.test/a.jpg');
    expect(ApiConfig.resolveMediaUrl(''), isNull);
    expect(ApiConfig.resolveMediaUrl(null), isNull);
  });

  test('photo upload is a multipart request with the staff code', () async {
    late http.Request sent;
    final api = ApiClient(
      baseUrl: 'http://api.test',
      httpClient: MockClient((request) async {
        sent = request;
        return http.Response(
          '{"id":1,"name":"Garba","price":"2000.00","category_id":1,'
          '"is_available":true,"image_url":"/media/products/x.png","position":10}',
          200,
        );
      }),
    )..staffCode = 'secret';

    final product = await api.uploadProductImage(1, [0x89, 0x50, 0x4E, 0x47], 'plat.png');

    expect(sent.method, 'POST');
    expect(sent.url.path, '/products/1/image');
    expect(sent.headers['X-Admin-Key'], 'secret');
    expect(sent.headers['content-type'], startsWith('multipart/form-data'));
    final body = latin1.decode(sent.bodyBytes).toLowerCase(); // binary file inside
    expect(body, contains('name="file"; filename="plat.png"'));
    expect(body, contains('content-type: image/png'));
    expect(product.imageUrl, '/media/products/x.png');
  });

  testWidgets('home shows categories and featured dishes', (tester) async {
    tester.view.physicalSize = const Size(1000, 1600); // whole home page visible
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(buildApp(FakeBackend().api()));
    await tester.pumpAndSettle();

    expect(find.text('Nos catégories'), findsOneWidget);
    expect(find.text('Les incontournables'), findsOneWidget);
    expect(find.text('Garba'), findsOneWidget);
    expect(find.text('Soupe'), findsNothing); // unavailable dishes are not featured

    await tester.tap(find.text('Garba'));
    await tester.pumpAndSettle();
    expect(find.text('Notre menu'), findsOneWidget);
    expect(find.text('Attiéké et thon'), findsOneWidget);
  });

  testWidgets('manager removes an uploaded photo', (tester) async {
    final backend = FakeBackend();
    backend.products.first['image_url'] = '/media/products/old.jpg';
    await openMenuAdmin(tester, backend);

    await tester.tap(find.text('Garba'));
    await tester.pumpAndSettle();
    expect(find.text('Photo du plat'), findsOneWidget);
    // The uploaded photo is not shown as a link to edit
    expect(find.text('/media/products/old.jpg'), findsNothing);

    await tester.tap(find.text('Retirer la photo'));
    await tester.pump();
    await tester.tap(find.text('Enregistrer'));
    await tester.pumpAndSettle();

    expect(backend.products.first['image_url'], isNull);
  });

  testWidgets('editing keeps the uploaded photo', (tester) async {
    final backend = FakeBackend();
    backend.products.first['image_url'] = '/media/products/old.jpg';
    await openMenuAdmin(tester, backend);

    await tester.tap(find.text('Garba'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextFormField, 'Prix *'), '2500');
    await tester.tap(find.text('Enregistrer'));
    await tester.pumpAndSettle();

    expect(backend.products.first['price'], '2500');
    expect(backend.products.first['image_url'], '/media/products/old.jpg');
  });
}
