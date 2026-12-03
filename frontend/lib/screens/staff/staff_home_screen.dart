import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../services/staff_session.dart';
import '../dashboard/dashboard_screen.dart';
import '../home_screen.dart';
import 'menu_admin_screen.dart';

class StaffHomeScreen extends StatelessWidget {
  const StaffHomeScreen({super.key});

  static const route = '/staff';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Espace personnel'),
        actions: [
          TextButton.icon(
            onPressed: () {
              context.read<StaffSession>().logout();
              Navigator.pushNamedAndRemoveUntil(context, HomeScreen.route, (_) => false);
            },
            icon: const Icon(Icons.logout),
            label: const Text('Déconnexion'),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: const [
              _Entry(
                icon: Icons.receipt_long,
                title: 'Commandes',
                subtitle: 'Suivre les commandes et changer leur statut',
                route: DashboardScreen.route,
              ),
              SizedBox(height: 12),
              _Entry(
                icon: Icons.restaurant_menu,
                title: 'Gestion du menu',
                subtitle: 'Catégories, plats, prix, descriptions, photos, disponibilité',
                route: MenuAdminScreen.route,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Entry extends StatelessWidget {
  const _Entry({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.route,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String route;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        leading: Icon(icon, size: 32),
        title: Text(title, style: Theme.of(context).textTheme.titleMedium),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => Navigator.pushNamed(context, route),
      ),
    );
  }
}
