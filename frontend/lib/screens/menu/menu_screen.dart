import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/category.dart';
import '../../models/product.dart';
import '../../services/api_client.dart';
import '../../utils/format.dart';

/// Digital menu: categories as tabs, products below.
/// Day 3: add "Ajouter au panier" buttons and the cart.
class MenuScreen extends StatefulWidget {
  const MenuScreen({super.key});

  static const route = '/menu';

  @override
  State<MenuScreen> createState() => _MenuScreenState();
}

class _MenuData {
  final List<Category> categories;
  final List<Product> products;
  const _MenuData(this.categories, this.products);
}

class _MenuScreenState extends State<MenuScreen> {
  late Future<_MenuData> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<_MenuData> _load() async {
    final api = context.read<ApiClient>();
    final results = await Future.wait([api.getCategories(), api.getProducts()]);
    return _MenuData(results[0] as List<Category>, results[1] as List<Product>);
  }

  void _reload() => setState(() => _future = _load());

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<_MenuData>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return Scaffold(
            appBar: AppBar(title: const Text('Menu')),
            body: const Center(child: CircularProgressIndicator()),
          );
        }
        if (snapshot.hasError) {
          return Scaffold(
            appBar: AppBar(title: const Text('Menu')),
            body: _MessageView(
              icon: Icons.wifi_off,
              message: snapshot.error.toString(),
              actionLabel: 'Réessayer',
              onAction: _reload,
            ),
          );
        }

        final data = snapshot.data!;
        final categories =
            data.categories.where((c) => data.products.any((p) => p.categoryId == c.id)).toList();
        if (categories.isEmpty) {
          return Scaffold(
            appBar: AppBar(title: const Text('Menu')),
            body: _MessageView(
              icon: Icons.no_food_outlined,
              message: 'Le menu est vide pour le moment.',
              actionLabel: 'Actualiser',
              onAction: _reload,
            ),
          );
        }

        return DefaultTabController(
          length: categories.length,
          child: Scaffold(
            appBar: AppBar(
              title: const Text('Menu'),
              actions: [
                IconButton(
                    onPressed: _reload, icon: const Icon(Icons.refresh), tooltip: 'Actualiser'),
              ],
              bottom: TabBar(
                isScrollable: true,
                tabAlignment: TabAlignment.start,
                tabs: [for (final c in categories) Tab(text: c.name)],
              ),
            ),
            body: TabBarView(
              children: [
                for (final c in categories)
                  _ProductList(
                    products: data.products.where((p) => p.categoryId == c.id).toList(),
                    onRefresh: () async => _reload(),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _ProductList extends StatelessWidget {
  const _ProductList({required this.products, required this.onRefresh});

  final List<Product> products;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    // Available products first
    final sorted = [...products]
      ..sort((a, b) => (b.isAvailable ? 1 : 0).compareTo(a.isAvailable ? 1 : 0));
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: sorted.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (_, i) => ProductCard(product: sorted[i]),
          ),
        ),
      ),
    );
  }
}

class ProductCard extends StatelessWidget {
  const ProductCard({super.key, required this.product});

  final Product product;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final available = product.isAvailable;
    return Opacity(
      opacity: available ? 1 : 0.5,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(product.name, style: theme.textTheme.titleMedium),
                    if (product.description != null) ...[
                      const SizedBox(height: 4),
                      Text(product.description!, style: theme.textTheme.bodyMedium),
                    ],
                    if (!available) ...[
                      const SizedBox(height: 8),
                      Text('Indisponible',
                          style: theme.textTheme.labelLarge
                              ?.copyWith(color: theme.colorScheme.error)),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Text(
                formatPrice(product.price),
                style: theme.textTheme.titleMedium?.copyWith(color: theme.colorScheme.primary),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MessageView extends StatelessWidget {
  const _MessageView({
    required this.icon,
    required this.message,
    required this.actionLabel,
    required this.onAction,
  });

  final IconData icon;
  final String message;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            FilledButton.tonal(onPressed: onAction, child: Text(actionLabel)),
          ],
        ),
      ),
    );
  }
}
