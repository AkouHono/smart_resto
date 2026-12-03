import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../config/api_config.dart';
import '../../models/category.dart';
import '../../models/product.dart';
import '../../services/api_client.dart';
import '../../theme/app_theme.dart';
import '../../theme/category_style.dart';
import '../../utils/format.dart';
import '../../widgets/message_view.dart';
import '../../widgets/product_image.dart';

/// Digital menu: a colourful header, category chips (in the order set by the manager)
/// and the dishes of the selected category as cards with big pictures.
/// Day 3: add "Ajouter au panier" buttons and the cart.
class MenuScreen extends StatefulWidget {
  const MenuScreen({super.key, this.initialCategoryId});

  static const route = '/menu';

  final int? initialCategoryId;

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
  late int? _selectedId = widget.initialCategoryId;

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

  Future<void> _reload() async {
    final future = _load();
    setState(() => _future = future);
    await future.catchError((_) => const _MenuData([], []));
  }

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

        final selected =
            categories.firstWhere((c) => c.id == _selectedId, orElse: () => categories.first);
        final products = data.products.where((p) => p.categoryId == selected.id);
        // Server order (position, name), available dishes first
        final sorted = [
          ...products.where((p) => p.isAvailable),
          ...products.where((p) => !p.isAvailable),
        ];

        return Scaffold(
          body: RefreshIndicator(
            onRefresh: _reload,
            edgeOffset: 200,
            child: CustomScrollView(
              slivers: [
                _Header(
                  categories: categories,
                  selected: selected,
                  onSelect: (c) => setState(() => _selectedId = c.id),
                  onRefresh: _reload,
                ),
                if (selected.description != null)
                  _Centered(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                      child: Text(
                        selected.description!,
                        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                            color: Theme.of(context).colorScheme.onSurfaceVariant),
                      ),
                    ),
                  ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                  sliver: SliverLayoutBuilder(
                    builder: (context, constraints) {
                      final width = constraints.crossAxisExtent;
                      if (width < 600) {
                        return SliverList.separated(
                          itemCount: sorted.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 12),
                          itemBuilder: (_, i) =>
                              ProductCard(product: sorted[i], categoryName: selected.name),
                        );
                      }
                      return SliverGrid.builder(
                        gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                          maxCrossAxisExtent: 340,
                          mainAxisExtent: 340,
                          crossAxisSpacing: 16,
                          mainAxisSpacing: 16,
                        ),
                        itemCount: sorted.length,
                        itemBuilder: (_, i) => ProductCard(
                            product: sorted[i], categoryName: selected.name, vertical: true),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Keeps a box sliver readable on wide screens.
class _Centered extends StatelessWidget {
  const _Centered({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => SliverToBoxAdapter(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1100),
            child: SizedBox(width: double.infinity, child: child),
          ),
        ),
      );
}

class _Header extends StatelessWidget {
  const _Header({
    required this.categories,
    required this.selected,
    required this.onSelect,
    required this.onRefresh,
  });

  final List<Category> categories;
  final Category selected;
  final ValueChanged<Category> onSelect;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SliverAppBar(
      pinned: true,
      expandedHeight: 190,
      backgroundColor: AppColors.cocoa,
      foregroundColor: Colors.white,
      title: Text(ApiConfig.restaurantName,
          style: theme.textTheme.titleLarge
              ?.copyWith(color: Colors.white, fontWeight: FontWeight.w800)),
      actions: [
        IconButton(onPressed: onRefresh, icon: const Icon(Icons.refresh), tooltip: 'Actualiser'),
      ],
      flexibleSpace: FlexibleSpaceBar(
        collapseMode: CollapseMode.pin,
        background: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [AppColors.cocoa, AppColors.brandDark, AppColors.brand],
              stops: [0, 0.65, 1],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: Stack(
            children: [
              Positioned(
                right: -20,
                top: 10,
                child: Icon(CategoryStyle.of(selected.name).icon,
                    size: 160, color: Colors.white.withValues(alpha: 0.08)),
              ),
              Positioned(
                left: 20,
                bottom: 76,
                child: Text('Notre menu',
                    style: theme.textTheme.headlineMedium?.copyWith(color: Colors.white)),
              ),
            ],
          ),
        ),
      ),
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(64),
        child: SizedBox(
          height: 64,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
            itemCount: categories.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (_, i) => _CategoryChip(
              category: categories[i],
              selected: categories[i].id == selected.id,
              onTap: () => onSelect(categories[i]),
            ),
          ),
        ),
      ),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({required this.category, required this.selected, required this.onTap});

  final Category category;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final style = CategoryStyle.of(category.name);
    final fg = selected ? AppColors.brandDark : Colors.white;
    return Material(
      color: selected ? Colors.white : Colors.white.withValues(alpha: 0.14),
      shape: const StadiumBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(style.icon, size: 18, color: selected ? style.gradient.first : fg),
              const SizedBox(width: 6),
              Text(
                category.name,
                style: Theme.of(context)
                    .textTheme
                    .labelLarge
                    ?.copyWith(color: fg, fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One dish. Horizontal on phones, picture on top in the grid (`vertical`).
class ProductCard extends StatelessWidget {
  const ProductCard({
    super.key,
    required this.product,
    this.categoryName,
    this.vertical = false,
  });

  final Product product;
  final String? categoryName;
  final bool vertical;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final available = product.isAvailable;

    final name = Text(product.name,
        maxLines: 2, overflow: TextOverflow.ellipsis, style: theme.textTheme.titleMedium);
    final description = product.description == null
        ? null
        : Text(
            product.description!,
            maxLines: vertical ? 3 : 2,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          );
    final price = Wrap(
      spacing: 8,
      runSpacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: theme.colorScheme.primaryContainer,
            borderRadius: BorderRadius.circular(100),
          ),
          child: Text(
            formatPrice(product.price),
            style: theme.textTheme.titleSmall
                ?.copyWith(color: theme.colorScheme.onPrimaryContainer, fontWeight: FontWeight.w800),
          ),
        ),
        if (!available)
          Text('Indisponible',
              style: theme.textTheme.labelLarge?.copyWith(color: theme.colorScheme.error)),
      ],
    );

    final Widget content;
    if (vertical) {
      content = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: 170,
            width: double.infinity,
            child: ProductImage(url: product.imageUrl, categoryName: categoryName, radius: 0),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  name,
                  if (description != null) ...[const SizedBox(height: 4), description],
                  const Spacer(),
                  price,
                ],
              ),
            ),
          ),
        ],
      );
    } else {
      content = Padding(
        padding: const EdgeInsets.all(10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ProductImage(url: product.imageUrl, categoryName: categoryName, size: 104, radius: 14),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 2),
                  name,
                  if (description != null) ...[const SizedBox(height: 4), description],
                  const SizedBox(height: 10),
                  price,
                ],
              ),
            ),
          ],
        ),
      );
    }

    return Opacity(
      opacity: available ? 1 : 0.55,
      child: Card(clipBehavior: Clip.antiAlias, child: content),
    );
  }
}
