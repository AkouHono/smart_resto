import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'helpers.dart';

Future<void> login(WidgetTester tester, FakeBackend backend, String code) async {
  // Tablet-size screen so the whole admin list and form are visible
  tester.view.physicalSize = const Size(1000, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(buildApp(backend.api()));
  await tester.tap(find.text('Espace personnel'));
  await tester.pumpAndSettle();
  await tester.enterText(find.byType(TextField), code);
  await tester.tap(find.text('Se connecter'));
  await tester.pumpAndSettle();
}

Future<void> openMenuAdmin(WidgetTester tester, FakeBackend backend) async {
  await login(tester, backend, staffCode);
  await tester.tap(find.text('Gestion du menu'));
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() => initializeDateFormatting('fr_FR'));

  testWidgets('wrong code is refused', (tester) async {
    await login(tester, FakeBackend(), 'mauvais');
    expect(find.text('Code d\'accès personnel incorrect.'), findsOneWidget);
    expect(find.text('Gestion du menu'), findsNothing);
  });

  testWidgets('manager sees the whole menu, sorted by category', (tester) async {
    await openMenuAdmin(tester, FakeBackend());
    expect(find.text('Plats'), findsOneWidget);
    expect(find.text('Boissons'), findsOneWidget);
    expect(find.text('Garba'), findsOneWidget);
    expect(find.text('Soupe'), findsOneWidget);
    expect(find.text('Aucun plat dans cette catégorie'), findsOneWidget); // Boissons
  });

  testWidgets('availability switch updates the product', (tester) async {
    final backend = FakeBackend();
    await openMenuAdmin(tester, backend);

    await tester.tap(find.byType(Switch).first); // Garba -> unavailable
    await tester.pumpAndSettle();

    final patch = backend.requests.lastWhere((r) => r.method == 'PATCH');
    expect(patch.url.path, '/products/1');
    expect(patch.body, '{"is_available":false}');
    expect(patch.headers['X-Admin-Key'], staffCode);
    expect(backend.products.first['is_available'], false);
  });

  testWidgets('manager adds a product with description and price', (tester) async {
    final backend = FakeBackend();
    await openMenuAdmin(tester, backend);

    await tester.tap(find.text('Ajouter un plat'));
    await tester.pumpAndSettle();

    // Validation: empty form
    await tester.tap(find.text('Ajouter au menu'));
    await tester.pumpAndSettle();
    expect(find.text('Le nom est obligatoire'), findsOneWidget);
    expect(find.text('Prix supérieur à 0'), findsOneWidget);

    await tester.enterText(find.widgetWithText(TextFormField, 'Nom du plat *'), 'Poulet DG');
    await tester.enterText(
        find.widgetWithText(TextFormField, 'Description'), 'Poulet, plantain, légumes');
    await tester.enterText(find.widgetWithText(TextFormField, 'Prix *'), '6500');
    await tester.tap(find.text('Ajouter au menu'));
    await tester.pumpAndSettle();

    final added = backend.products.last;
    expect(added['name'], 'Poulet DG');
    expect(added['description'], 'Poulet, plantain, légumes');
    expect(added['price'], '6500');
    expect(added['category_id'], 1);
    expect(find.text('Poulet DG'), findsOneWidget); // back on the list, reloaded
  });

  testWidgets('manager screens fit a phone screen', (tester) async {
    await openMenuAdmin(tester, FakeBackend());
    tester.view.physicalSize = const Size(360, 740);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Ajouter un plat'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Nouveau plat'), findsOneWidget);
  });

  testWidgets('logout hides the staff space', (tester) async {
    await login(tester, FakeBackend(), staffCode);
    await tester.tap(find.text('Déconnexion'));
    await tester.pumpAndSettle();
    expect(find.text('Voir le menu et commander'), findsOneWidget);
  });
}
