import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/category.dart';
import '../../models/product.dart';
import '../../services/api_client.dart';
import '../../utils/format.dart';
import '../../widgets/message_view.dart';
import '../../widgets/product_image.dart';

/// Digital menu: categories as tabs (in the order set by the manager), products below.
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

  Scaffold _simple(Widget body) =>
      Scaffold(appBar: AppBar(title: const Text('Menu')), body: body);

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<_MenuData>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return _simple(const Center(child: CircularProgressIndicator()));
        }
        if (snapshot.hasError) {
          return _simple(MessageView(
            icon: Icons.wifi_off,
            message: snapshot.error.toString(),
            actionLabel: 'Réessayer',
            onAction: _reload,
          ));
        }

        final data = snapshot.data!;
        final categories =
            data.categories.where((c) => data.products.any((p) => p.categoryId == c.id)).toList();
        if (categories.isEmpty) {
          return _simple(MessageView(
            icon: Icons.no_food_outlined,
            message: 'Le menu est vide pour le moment.',
            actionLabel: 'Actualiser',
            onAction: _reload,
          ));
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
                    category: c,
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
  const _ProductList({required this.category, required this.products, required this.onRefresh});

  final Category category;
  final List<Product> products;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    // Server order (position, name), available products first
    final sorted = [
      ...products.where((p) => p.isAvailable),
      ...products.where((p) => !p.isAvailable),
    ];
    final theme = Theme.of(context);
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (category.description != null) ...[
                Text(category.description!,
                    style: theme.textTheme.bodyMedium
                        ?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                const SizedBox(height: 12),
              ],
              for (final p in sorted) ...[
                ProductCard(product: p),
                const SizedBox(height: 12),
              ],
            ],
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
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ProductImage(url: product.imageUrl),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(product.name, style: theme.textTheme.titleMedium),
                    if (product.description != null) ...[
                      const SizedBox(height: 4),
                      Text(product.description!, style: theme.textTheme.bodyMedium),
                    ],
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 12,
                      runSpacing: 4,
                      children: [
                        Text(
                          formatPrice(product.price),
                          style: theme.textTheme.titleSmall
                              ?.copyWith(color: theme.colorScheme.primary),
                        ),
                        if (!available)
                          Text('Indisponible',
                              style: theme.textTheme.labelLarge
                                  ?.copyWith(color: theme.colorScheme.error)),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
