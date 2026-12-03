import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/category.dart';
import '../../models/product.dart';
import '../../services/api_client.dart';
import '../../services/staff_session.dart';
import '../../utils/format.dart';
import '../../widgets/message_view.dart';
import '../../widgets/product_image.dart';
import 'category_dialog.dart';
import 'product_form_screen.dart';

/// Manager screen: add, edit and remove categories and products.
class MenuAdminScreen extends StatefulWidget {
  const MenuAdminScreen({super.key});

  static const route = '/staff/menu';

  @override
  State<MenuAdminScreen> createState() => _MenuAdminScreenState();
}

class _MenuAdminScreenState extends State<MenuAdminScreen> {
  List<Category> _categories = [];
  List<Product> _products = [];
  bool _loading = true;
  String? _error;
  final Set<int> _busyProducts = {};

  ApiClient get _api => context.read<ApiClient>();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait([_api.getCategories(), _api.getProducts()]);
      if (!mounted) return;
      setState(() {
        _categories = results[0] as List<Category>;
        _products = results[1] as List<Product>;
      });
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  /// Shows the error; logs out when the staff code is no longer valid.
  void _handleError(ApiException e) {
    if (!mounted) return;
    showSnack(context, e.message, error: true);
    if (e.isUnauthorized) context.read<StaffSession>().logout();
  }

  // ---------- Categories ----------

  Future<void> _addCategory() async {
    final nextPosition = _categories.isEmpty
        ? 10
        : _categories.map((c) => c.position).reduce((a, b) => a > b ? a : b) + 10;
    final input = await showCategoryDialog(context, initialPosition: nextPosition);
    if (input == null) return;
    try {
      await _api.createCategory(input);
      if (mounted) showSnack(context, 'Catégorie « ${input.name} » ajoutée');
      await _load();
    } on ApiException catch (e) {
      _handleError(e);
    }
  }

  Future<void> _editCategory(Category category) async {
    final input = await showCategoryDialog(context, category: category);
    if (input == null) return;
    try {
      await _api.updateCategory(category.id, input);
      if (mounted) showSnack(context, 'Catégorie modifiée');
      await _load();
    } on ApiException catch (e) {
      _handleError(e);
    }
  }

  Future<void> _deleteCategory(Category category) async {
    final ok = await confirmDialog(
      context,
      title: 'Supprimer « ${category.name} » ?',
      message: 'La catégorie sera retirée du menu. Cette action est définitive.',
    );
    if (!ok) return;
    try {
      await _api.deleteCategory(category.id);
      if (mounted) showSnack(context, 'Catégorie supprimée');
      await _load();
    } on ApiException catch (e) {
      _handleError(e);
    }
  }

  // ---------- Products ----------

  Future<void> _openProductForm({Product? product, int? categoryId}) async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => ProductFormScreen(
          categories: _categories,
          product: product,
          initialCategoryId: categoryId,
          nextPosition: _nextProductPosition(categoryId ?? product?.categoryId),
        ),
      ),
    );
    if (changed == true) await _load();
  }

  int _nextProductPosition(int? categoryId) {
    final positions =
        _products.where((p) => p.categoryId == categoryId).map((p) => p.position).toList();
    return positions.isEmpty ? 10 : positions.reduce((a, b) => a > b ? a : b) + 10;
  }

  Future<void> _toggleAvailability(Product product, bool available) async {
    setState(() => _busyProducts.add(product.id));
    try {
      final updated = await _api.setProductAvailability(product.id, available);
      if (!mounted) return;
      setState(() {
        _products = [for (final p in _products) p.id == updated.id ? updated : p];
      });
      showSnack(context, '${product.name} : ${available ? 'disponible' : 'indisponible'}');
    } on ApiException catch (e) {
      _handleError(e);
    } finally {
      if (mounted) setState(() => _busyProducts.remove(product.id));
    }
  }

  // ---------- UI ----------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Gestion du menu'),
        actions: [
          IconButton(onPressed: _load, icon: const Icon(Icons.refresh), tooltip: 'Actualiser'),
          IconButton(
            onPressed: _addCategory,
            icon: const Icon(Icons.create_new_folder_outlined),
            tooltip: 'Nouvelle catégorie',
          ),
        ],
      ),
      floatingActionButton: _categories.isEmpty
          ? null
          : FloatingActionButton.extended(
              onPressed: () => _openProductForm(categoryId: _categories.first.id),
              icon: const Icon(Icons.add),
              label: const Text('Ajouter un plat'),
            ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_loading && _categories.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return MessageView(
          icon: Icons.wifi_off, message: _error!, actionLabel: 'Réessayer', onAction: _load);
    }
    if (_categories.isEmpty) {
      return MessageView(
        icon: Icons.menu_book_outlined,
        message: 'Le menu est vide. Commencez par créer une catégorie (Entrées, Plats…).',
        actionLabel: 'Créer une catégorie',
        onAction: _addCategory,
      );
    }

    return RefreshIndicator(
      onRefresh: _load,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
            children: [
              for (final category in _categories) ..._buildSection(category),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _buildSection(Category category) {
    final theme = Theme.of(context);
    final products = _products.where((p) => p.categoryId == category.id).toList();
    return [
      Padding(
        padding: const EdgeInsets.only(top: 16, bottom: 8),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(category.name, style: theme.textTheme.titleLarge),
                  if (category.description != null)
                    Text(category.description!,
                        style: theme.textTheme.bodySmall
                            ?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                ],
              ),
            ),
            Text('ordre ${category.position}', style: theme.textTheme.labelSmall),
            IconButton(
              tooltip: 'Ajouter un plat dans ${category.name}',
              onPressed: () => _openProductForm(categoryId: category.id),
              icon: const Icon(Icons.add_circle_outline),
            ),
            IconButton(
              tooltip: 'Modifier la catégorie',
              onPressed: () => _editCategory(category),
              icon: const Icon(Icons.edit_outlined),
            ),
            IconButton(
              tooltip: products.isEmpty
                  ? 'Supprimer la catégorie'
                  : 'Videz la catégorie pour pouvoir la supprimer',
              onPressed: products.isEmpty ? () => _deleteCategory(category) : null,
              icon: const Icon(Icons.delete_outline),
            ),
          ],
        ),
      ),
      if (products.isEmpty)
        Card(
          child: ListTile(
            leading: const Icon(Icons.info_outline),
            title: const Text('Aucun plat dans cette catégorie'),
            trailing: TextButton(
              onPressed: () => _openProductForm(categoryId: category.id),
              child: const Text('Ajouter'),
            ),
          ),
        ),
      for (final product in products)
        Card(
          clipBehavior: Clip.antiAlias,
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            leading: ProductImage(url: product.imageUrl, categoryName: category.name, size: 52),
            title: Text(product.name,
                style: product.isAvailable
                    ? null
                    : TextStyle(color: theme.colorScheme.onSurfaceVariant)),
            subtitle: Text(
              [
                formatPrice(product.price),
                if (!product.isAvailable) 'Indisponible',
              ].join(' · '),
            ),
            trailing: _busyProducts.contains(product.id)
                ? const SizedBox.square(
                    dimension: 24, child: CircularProgressIndicator(strokeWidth: 2.5))
                : Switch(
                    value: product.isAvailable,
                    onChanged: (v) => _toggleAvailability(product, v),
                  ),
            onTap: () => _openProductForm(product: product),
          ),
        ),
    ];
  }
}

Future<bool> confirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  String confirmLabel = 'Supprimer',
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Annuler')),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: Theme.of(context).colorScheme.error),
          onPressed: () => Navigator.pop(context, true),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return result ?? false;
}
