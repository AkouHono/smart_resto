import 'package:flutter/material.dart';

/// Staff dashboard. Day 4: list orders, details, status buttons, auto-refresh.
class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  static const route = '/dashboard';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Espace personnel')),
      body: const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Tableau de bord des commandes : à venir.',
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }
}
