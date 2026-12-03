import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';

import 'app.dart';
import 'services/api_client.dart';
import 'services/staff_session.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('fr_FR');

  final api = ApiClient();
  runApp(
    MultiProvider(
      providers: [
        Provider<ApiClient>.value(value: api),
        ChangeNotifierProvider<StaffSession>(create: (_) => StaffSession(api)),
        // Day 3: ChangeNotifierProvider<CartProvider>(create: (_) => CartProvider()),
      ],
      child: const SmartRestaurantApp(),
    ),
  );
}
