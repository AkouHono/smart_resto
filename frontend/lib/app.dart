import 'package:flutter/material.dart';

import 'screens/dashboard/dashboard_screen.dart';
import 'screens/home_screen.dart';
import 'screens/menu/menu_screen.dart';

class SmartRestaurantApp extends StatelessWidget {
  const SmartRestaurantApp({super.key});

  static const seed = Color(0xFF0F7B6C);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Smart Restaurant',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: seed),
        useMaterial3: true,
      ),
      darkTheme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: seed, brightness: Brightness.dark),
        useMaterial3: true,
      ),
      initialRoute: HomeScreen.route,
      routes: {
        HomeScreen.route: (_) => const HomeScreen(),
        MenuScreen.route: (_) => const MenuScreen(),
        DashboardScreen.route: (_) => const DashboardScreen(),
      },
    );
  }
}
