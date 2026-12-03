import 'package:flutter/material.dart';

import 'config/api_config.dart';
import 'screens/dashboard/dashboard_screen.dart';
import 'screens/home_screen.dart';
import 'screens/menu/menu_screen.dart';
import 'screens/staff/menu_admin_screen.dart';
import 'screens/staff/staff_home_screen.dart';
import 'screens/staff/staff_login_screen.dart';
import 'theme/app_theme.dart';

class SmartRestaurantApp extends StatelessWidget {
  const SmartRestaurantApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: ApiConfig.restaurantName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      initialRoute: HomeScreen.route,
      routes: {
        HomeScreen.route: (_) => const HomeScreen(),
        // Optional argument: id of the category to open first.
        MenuScreen.route: (context) => MenuScreen(
            initialCategoryId: ModalRoute.of(context)?.settings.arguments as int?),
        StaffLoginScreen.route: (_) => const StaffLoginScreen(),
        StaffHomeScreen.route: (_) => const StaffGuard(child: StaffHomeScreen()),
        MenuAdminScreen.route: (_) => const StaffGuard(child: MenuAdminScreen()),
        DashboardScreen.route: (_) => const StaffGuard(child: DashboardScreen()),
      },
    );
  }
}
