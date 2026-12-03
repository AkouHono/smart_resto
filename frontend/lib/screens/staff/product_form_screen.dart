import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../models/category.dart';
import '../../models/product.dart';
import '../../services/api_client.dart';
import '../../services/staff_session.dart';
import '../../widgets/message_view.dart';
import '../../widgets/product_image.dart';
import 'menu_admin_screen.dart';

/// Create or edit a product. Pops `true` when something changed.
class ProductFormScreen extends StatefulWidget {
  const ProductFormScreen({
    super.key,
    required this.categories,
    this.product,
    this.initialCategoryId,
    this.nextPosition = 10,
  });

  final List<Category> categories;
  final Product? product;
  final int? initialCategoryId;
  final int nextPosition;

  @override
  State<ProductFormScreen> createState() => _ProductFormScreenState();
}

class _ProductFormScreenState extends State<ProductFormScreen> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.product?.name);
  late final _description = TextEditingController(text: widget.product?.description);
  late final _price = TextEditingController(
      text: widget.product == null ? '' : widget.product!.price.round().toString());
  late final _imageUrl = TextEditingController(text: widget.product?.imageUrl);
  late final _position =
      TextEditingController(text: '${widget.product?.position ?? widget.nextPosition}');
  late int _categoryId =
      widget.product?.categoryId ?? widget.initialCategoryId ?? widget.categories.first.id;
  late bool _available = widget.product?.isAvailable ?? true;
  bool _saving = false;

  bool get _editing => widget.product != null;

  @override
  void dispose() {
    for (final c in [_name, _description, _price, _imageUrl, _position]) {
      c.dispose();
    }
    super.dispose();
  }

  void _handleError(ApiException e) {
    if (!mounted) return;
    showSnack(context, e.message, error: true);
    if (e.isUnauthorized) {
      context.read<StaffSession>().logout();
      Navigator.pop(context);
    }
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final input = ProductInput(
      name: _name.text,
      description: _description.text,
      price: int.parse(_price.text),
      categoryId: _categoryId,
      isAvailable: _available,
      imageUrl: _imageUrl.text,
      position: int.parse(_position.text),
    );
    setState(() => _saving = true);
    final api = context.read<ApiClient>();
    try {
      if (_editing) {
        await api.updateProduct(widget.product!.id, input);
      } else {
        await api.createProduct(input);
      }
      if (!mounted) return;
      showSnack(context, _editing ? '« ${input.name} » enregistré' : '« ${input.name} » ajouté au menu');
      Navigator.pop(context, true);
    } on ApiException catch (e) {
      _handleError(e);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _delete() async {
    final product = widget.product!;
    final ok = await confirmDialog(
      context,
      title: 'Supprimer « ${product.name} » ?',
      message: 'Le plat sera retiré du menu. Cette action est définitive.\n\n'
          'Pour le retirer temporairement, rendez-le plutôt indisponible.',
    );
    if (!ok || !mounted) return;
    setState(() => _saving = true);
    try {
      await context.read<ApiClient>().deleteProduct(product.id);
      if (!mounted) return;
      showSnack(context, '« ${product.name} » supprimé');
      Navigator.pop(context, true);
    } on ApiException catch (e) {
      _handleError(e);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    const gap = SizedBox(height: 16);
    return Scaffold(
      appBar: AppBar(
        title: Text(_editing ? 'Modifier le plat' : 'Nouveau plat'),
        actions: [
          if (_editing)
            IconButton(
              tooltip: 'Supprimer',
              onPressed: _saving ? null : _delete,
              icon: const Icon(Icons.delete_outline),
            ),
        ],
      ),
      body: Form(
        key: _form,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                TextFormField(
                  controller: _name,
                  maxLength: 150,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                      labelText: 'Nom du plat *', border: OutlineInputBorder()),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Le nom est obligatoire' : null,
                ),
                gap,
                TextFormField(
                  controller: _description,
                  maxLength: 2000,
                  minLines: 3,
                  maxLines: 6,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Description',
                    hintText: 'Ingrédients, accompagnement, quantité, allergènes…',
                    alignLabelWithHint: true,
                    border: OutlineInputBorder(),
                  ),
                ),
                gap,
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _price,
                        keyboardType: TextInputType.number,
                        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                        decoration: const InputDecoration(
                            labelText: 'Prix *', suffixText: 'FCFA', border: OutlineInputBorder()),
                        validator: (v) {
                          final n = int.tryParse(v ?? '');
                          if (n == null || n <= 0) return 'Prix supérieur à 0';
                          if (n > 99999999) return 'Prix trop élevé';
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: DropdownButtonFormField<int>(
                        initialValue: _categoryId,
                        isExpanded: true,
                        decoration: const InputDecoration(
                            labelText: 'Catégorie *', border: OutlineInputBorder()),
                        items: [
                          for (final c in widget.categories)
                            DropdownMenuItem(value: c.id, child: Text(c.name)),
                        ],
                        onChanged: (v) => setState(() => _categoryId = v!),
                      ),
                    ),
                  ],
                ),
                gap,
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _imageUrl,
                        keyboardType: TextInputType.url,
                        decoration: const InputDecoration(
                          labelText: 'Lien de la photo (facultatif)',
                          hintText: 'https://…',
                          border: OutlineInputBorder(),
                        ),
                        onChanged: (_) => setState(() {}),
                        validator: (v) {
                          final value = v?.trim() ?? '';
                          if (value.isEmpty) return null;
                          final ok = RegExp(r'^https?://\S+$').hasMatch(value);
                          return ok ? null : 'Lien invalide (doit commencer par https://)';
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    ProductImage(url: _imageUrl.text.trim(), size: 56),
                  ],
                ),
                gap,
                TextFormField(
                  controller: _position,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: const InputDecoration(
                    labelText: 'Ordre dans la catégorie',
                    helperText: 'Plus petit = plus haut (10, 20, 30…)',
                    border: OutlineInputBorder(),
                  ),
                  validator: (v) {
                    final n = int.tryParse(v ?? '');
                    return (n == null || n > 10000) ? 'Nombre entre 0 et 10 000' : null;
                  },
                ),
                gap,
                SwitchListTile(
                  value: _available,
                  onChanged: (v) => setState(() => _available = v),
                  title: const Text('Disponible à la commande'),
                  subtitle: const Text('Désactivez quand le plat est épuisé'),
                  contentPadding: EdgeInsets.zero,
                ),
                const SizedBox(height: 24),
                FilledButton.icon(
                  onPressed: _saving ? null : _save,
                  style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                  icon: _saving
                      ? const SizedBox.square(
                          dimension: 20, child: CircularProgressIndicator(strokeWidth: 2.5))
                      : const Icon(Icons.save_outlined),
                  label: Text(_editing ? 'Enregistrer' : 'Ajouter au menu'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
