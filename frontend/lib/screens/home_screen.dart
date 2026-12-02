import 'package:flutter/material.dart';

import 'dashboard/dashboard_screen.dart';
import 'menu/menu_screen.dart';

/// Entry point: choose the client journey or the staff dashboard.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  static const route = '/';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Icon(Icons.restaurant_menu, size: 64, color: theme.colorScheme.primary),
                  const SizedBox(height: 16),
                  Text('Smart Restaurant',
                      textAlign: TextAlign.center, style: theme.textTheme.headlineMedium),
                  const SizedBox(height: 8),
                  Text('Commandez simplement depuis votre table',
                      textAlign: TextAlign.center, style: theme.textTheme.bodyLarge),
                  const SizedBox(height: 40),
                  FilledButton.icon(
                    onPressed: () => Navigator.pushNamed(context, MenuScreen.route),
                    icon: const Icon(Icons.menu_book),
                    label: const Text('Voir le menu et commander'),
                    style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56)),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () => Navigator.pushNamed(context, DashboardScreen.route),
                    icon: const Icon(Icons.dashboard_outlined),
                    label: const Text('Espace personnel'),
                    style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(56)),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
