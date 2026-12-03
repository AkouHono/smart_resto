import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../config/api_config.dart';
import '../models/category.dart';
import '../models/product.dart';
import '../services/api_client.dart';
import '../theme/app_theme.dart';
import '../theme/category_style.dart';
import '../utils/format.dart';
import '../widgets/product_image.dart';
import 'menu/menu_screen.dart';
import 'staff/staff_login_screen.dart';

/// Landing page: big welcoming hero, category shortcuts, featured dishes, how it works.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  static const route = '/';

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeData {
  final List<Category> categories;
  final List<Product> products;
  const _HomeData(this.categories, this.products);
}

class _HomeScreenState extends State<HomeScreen> {
  late final Future<_HomeData> _future = _load();

  Future<_HomeData> _load() async {
    final api = context.read<ApiClient>();
    final results = await Future.wait([api.getCategories(), api.getProducts()]);
    return _HomeData(results[0] as List<Category>, results[1] as List<Product>);
  }

  void _openMenu([int? categoryId]) =>
      Navigator.pushNamed(context, MenuScreen.route, arguments: categoryId);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: FutureBuilder<_HomeData>(
        future: _future,
        builder: (context, snapshot) {
          // The hero always works; the sections only appear once the menu is loaded.
          final data = snapshot.data;
          final categories = data == null
              ? const <Category>[]
              : data.categories
                  .where((c) => data.products.any((p) => p.categoryId == c.id))
                  .toList();
          final featured = data == null ? const <Product>[] : _featured(data);
          final categoryNames = {for (final c in categories) c.id: c.name};

          return CustomScrollView(
            slivers: [
              SliverToBoxAdapter(child: _Hero(onOrder: _openMenu)),
              if (categories.isNotEmpty)
                _Section(
                  title: 'Nos catégories',
                  child: SizedBox(
                    height: 112,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      itemCount: categories.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 12),
                      itemBuilder: (_, i) => _CategoryTile(
                        category: categories[i],
                        onTap: () => _openMenu(categories[i].id),
                      ),
                    ),
                  ),
                ),
              if (featured.isNotEmpty)
                _Section(
                  title: 'Les incontournables',
                  action: TextButton(onPressed: _openMenu, child: const Text('Tout voir')),
                  child: SizedBox(
                    height: 248,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      itemCount: featured.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 14),
                      itemBuilder: (_, i) => _FeaturedCard(
                        product: featured[i],
                        categoryName: categoryNames[featured[i].categoryId],
                        onTap: () => _openMenu(featured[i].categoryId),
                      ),
                    ),
                  ),
                ),
              const _Section(title: 'Comment ça marche', child: _Steps()),
              const SliverToBoxAdapter(child: _Footer()),
            ],
          );
        },
      ),
    );
  }

  /// Up to 8 available dishes, those with a photo first, one or two per category.
  List<Product> _featured(_HomeData data) {
    final available = data.products.where((p) => p.isAvailable).toList();
    final withPhoto = available.where((p) => p.imageUrl != null);
    final withoutPhoto = available.where((p) => p.imageUrl == null);
    final perCategory = <int, int>{};
    final result = <Product>[];
    for (final p in [...withPhoto, ...withoutPhoto]) {
      final count = perCategory[p.categoryId] ?? 0;
      if (count >= 2) continue;
      perCategory[p.categoryId] = count + 1;
      result.add(p);
      if (result.length == 8) break;
    }
    return result;
  }
}

class _Hero extends StatelessWidget {
  const _Hero({required this.onOrder});

  final VoidCallback onOrder;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final wide = MediaQuery.sizeOf(context).width > 720;
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.cocoa, AppColors.brandDark, AppColors.brand],
          stops: [0, 0.6, 1],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          // Decorative food icons in the background
          const Positioned(right: -30, top: 30, child: _BigIcon(Icons.ramen_dining, 200)),
          const Positioned(right: 140, bottom: -40, child: _BigIcon(Icons.local_pizza, 120)),
          const Positioned(left: -24, bottom: 40, child: _BigIcon(Icons.local_cafe, 90)),
          SafeArea(
            bottom: false,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 960),
                child: Padding(
                  padding: EdgeInsets.fromLTRB(24, 8, 24, wide ? 64 : 40),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(Icons.restaurant_menu, color: Colors.white),
                          ),
                          const SizedBox(width: 12),
                          Flexible(
                            child: TextButton.icon(
                              onPressed: () =>
                                  Navigator.pushNamed(context, StaffLoginScreen.route),
                              style: TextButton.styleFrom(foregroundColor: Colors.white70),
                              icon: const Icon(Icons.lock_outline, size: 18),
                              label: const Text('Espace personnel',
                                  maxLines: 1, overflow: TextOverflow.ellipsis),
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: wide ? 56 : 32),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: AppColors.gold.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(100),
                        ),
                        child: Text('Bienvenue',
                            style: theme.textTheme.labelLarge?.copyWith(color: AppColors.gold)),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        ApiConfig.restaurantName,
                        style: (wide ? theme.textTheme.displayMedium : theme.textTheme.displaySmall)
                            ?.copyWith(color: Colors.white, fontWeight: FontWeight.w900),
                      ),
                      const SizedBox(height: 12),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 520),
                        child: Text(
                          'Des plats savoureux, préparés avec soin. Commandez depuis votre table, '
                          'on s\'occupe du reste.',
                          style: theme.textTheme.titleMedium?.copyWith(
                              color: Colors.white.withValues(alpha: 0.85),
                              fontWeight: FontWeight.w400,
                              height: 1.4),
                        ),
                      ),
                      const SizedBox(height: 28),
                      FilledButton.icon(
                        onPressed: onOrder,
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: AppColors.brandDark,
                          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 20),
                          elevation: 6,
                          shadowColor: Colors.black45,
                        ),
                        icon: const Icon(Icons.restaurant),
                        label: const Text('Voir le menu et commander'),
                      ),
                      const SizedBox(height: 20),
                      const Wrap(
                        spacing: 18,
                        runSpacing: 8,
                        children: [
                          _Perk(Icons.bolt, 'Rapide'),
                          _Perk(Icons.table_restaurant, 'Servi à votre table'),
                          _Perk(Icons.chat, 'Suivi par WhatsApp'),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BigIcon extends StatelessWidget {
  const _BigIcon(this.icon, this.size);

  final IconData icon;
  final double size;

  @override
  Widget build(BuildContext context) =>
      Icon(icon, size: size, color: Colors.white.withValues(alpha: 0.07));
}

class _Perk extends StatelessWidget {
  const _Perk(this.icon, this.label);

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 18, color: AppColors.gold),
        const SizedBox(width: 6),
        Text(label,
            style: Theme.of(context)
                .textTheme
                .bodyMedium
                ?.copyWith(color: Colors.white.withValues(alpha: 0.9))),
      ],
    );
  }
}

/// Section title + content, centred with a max width on large screens.
class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child, this.action});

  final String title;
  final Widget child;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return SliverToBoxAdapter(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1000),
          child: Padding(
            padding: const EdgeInsets.only(top: 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 12, 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(title, style: Theme.of(context).textTheme.headlineSmall),
                      ),
                      ?action,
                    ],
                  ),
                ),
                child,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CategoryTile extends StatelessWidget {
  const _CategoryTile({required this.category, required this.onTap});

  final Category category;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final style = CategoryStyle.of(category.name);
    return Material(
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: Ink(
        width: 132,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: style.gradient,
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(style.icon, color: Colors.white, size: 34),
                const Spacer(),
                Text(
                  category.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(color: Colors.white, fontWeight: FontWeight.w800),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FeaturedCard extends StatelessWidget {
  const _FeaturedCard({required this.product, required this.categoryName, required this.onTap});

  final Product product;
  final String? categoryName;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SizedBox(
      width: 210,
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                height: 140,
                width: double.infinity,
                child: ProductImage(url: product.imageUrl, categoryName: categoryName, radius: 0),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 0),
                child: Text(product.name,
                    maxLines: 1, overflow: TextOverflow.ellipsis, style: theme.textTheme.titleMedium),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 2, 14, 0),
                child: Text(
                  product.description ?? categoryName ?? '',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall
                      ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                ),
              ),
              const Spacer(),
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
                child: Text(formatPrice(product.price),
                    style: theme.textTheme.titleMedium?.copyWith(color: theme.colorScheme.primary)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Steps extends StatelessWidget {
  const _Steps();

  static const _steps = [
    (Icons.menu_book_rounded, 'Choisissez', 'Parcourez le menu et ajoutez vos plats préférés.'),
    (Icons.send_rounded, 'Commandez', 'Indiquez votre table, la cuisine reçoit tout de suite.'),
    (Icons.room_service_rounded, 'Savourez', 'Vous êtes prévenu dès que c\'est prêt.'),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cards = [
      for (final (i, (icon, title, text)) in _steps.indexed)
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  radius: 24,
                  backgroundColor: theme.colorScheme.primaryContainer,
                  foregroundColor: theme.colorScheme.onPrimaryContainer,
                  child: Icon(icon),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${i + 1}. $title', style: theme.textTheme.titleMedium),
                      const SizedBox(height: 4),
                      Text(text,
                          style: theme.textTheme.bodyMedium
                              ?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
    ];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth < 720) {
            return Column(
              children: [
                for (final c in cards) Padding(padding: const EdgeInsets.only(bottom: 12), child: c),
              ],
            );
          }
          return IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (i, c) in cards.indexed) ...[
                  if (i > 0) const SizedBox(width: 12),
                  Expanded(child: c),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}

class _Footer extends StatelessWidget {
  const _Footer();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
      child: Text(
        'Bon appétit !',
        textAlign: TextAlign.center,
        style: theme.textTheme.titleMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
      ),
    );
  }
}
