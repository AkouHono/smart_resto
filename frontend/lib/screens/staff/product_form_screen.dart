import 'package:flutter/foundation.dart' show Uint8List, kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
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
  // An https link pasted by the manager (a photo uploaded to the API is kept in _uploadedUrl).
  late final _imageUrl = TextEditingController(
      text: _isLocal(widget.product?.imageUrl) ? null : widget.product?.imageUrl);
  late String? _uploadedUrl =
      _isLocal(widget.product?.imageUrl) ? widget.product!.imageUrl : null;
  Uint8List? _pickedBytes;
  String? _pickedName;
  late final _position =
      TextEditingController(text: '${widget.product?.position ?? widget.nextPosition}');
  late int _categoryId =
      widget.product?.categoryId ?? widget.initialCategoryId ?? widget.categories.first.id;
  late bool _available = widget.product?.isAvailable ?? true;
  bool _saving = false;

  bool get _editing => widget.product != null;

  static bool _isLocal(String? url) => url != null && url.startsWith('/media/');

  /// URL saved with the form: a pasted link wins over the previously uploaded photo.
  String? get _savedUrl {
    final link = _imageUrl.text.trim();
    return link.isNotEmpty ? link : _uploadedUrl;
  }

  Future<void> _pick(ImageSource source) async {
    try {
      final file = await ImagePicker().pickImage(
        source: source,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 85,
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      setState(() {
        _pickedBytes = bytes;
        _pickedName = file.name.isEmpty ? 'photo.jpg' : file.name;
        _imageUrl.clear();
      });
    } catch (_) {
      if (mounted) showSnack(context, 'Impossible d\'ouvrir la photo.', error: true);
    }
  }

  void _removePhoto() => setState(() {
        _pickedBytes = null;
        _pickedName = null;
        _uploadedUrl = null;
        _imageUrl.clear();
      });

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
      imageUrl: _savedUrl,
      position: int.parse(_position.text),
    );
    setState(() => _saving = true);
    final api = context.read<ApiClient>();
    try {
      final product = _editing
          ? await api.updateProduct(widget.product!.id, input)
          : await api.createProduct(input);
      if (_pickedBytes != null) {
        try {
          await api.uploadProductImage(product.id, _pickedBytes!, _pickedName!);
        } on ApiException catch (e) {
          // The dish itself is saved; only the photo failed.
          if (!mounted) return;
          showSnack(context, 'Plat enregistré, mais la photo n\'a pas été envoyée : ${e.message}',
              error: true);
          Navigator.pop(context, true);
          return;
        }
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
                _PhotoSection(
                  pickedBytes: _pickedBytes,
                  url: _savedUrl,
                  categoryName: widget.categories
                      .where((c) => c.id == _categoryId)
                      .map((c) => c.name)
                      .firstOrNull,
                  onGallery: _saving ? null : () => _pick(ImageSource.gallery),
                  onCamera: _saving ? null : () => _pick(ImageSource.camera),
                  onRemove: (_saving || (_pickedBytes == null && _savedUrl == null))
                      ? null
                      : _removePhoto,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _imageUrl,
                  keyboardType: TextInputType.url,
                  decoration: const InputDecoration(
                    labelText: 'Ou coller le lien d\'une photo (facultatif)',
                    hintText: 'https://…',
                    prefixIcon: Icon(Icons.link),
                  ),
                  onChanged: (_) => setState(() {
                    _pickedBytes = null;
                    _pickedName = null;
                  }),
                  validator: (v) {
                    final value = v?.trim() ?? '';
                    if (value.isEmpty) return null;
                    final ok = RegExp(r'^https?://\S+$').hasMatch(value);
                    return ok ? null : 'Lien invalide (doit commencer par https://)';
                  },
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

/// Big preview of the dish photo with the choose / take / remove buttons.
class _PhotoSection extends StatelessWidget {
  const _PhotoSection({
    required this.pickedBytes,
    required this.url,
    required this.categoryName,
    required this.onGallery,
    required this.onCamera,
    required this.onRemove,
  });

  final Uint8List? pickedBytes;
  final String? url;
  final String? categoryName;
  final VoidCallback? onGallery;
  final VoidCallback? onCamera;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Photo du plat', style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        AspectRatio(
          aspectRatio: 16 / 9,
          child: pickedBytes != null
              ? ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Image.memory(pickedBytes!, fit: BoxFit.cover),
                )
              : ProductImage(url: url, categoryName: categoryName),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            FilledButton.tonalIcon(
              onPressed: onGallery,
              icon: const Icon(Icons.photo_library_outlined),
              label: const Text('Choisir une photo'),
            ),
            // The camera is only offered on phones (on the web the picker opens files anyway).
            if (!kIsWeb)
              FilledButton.tonalIcon(
                onPressed: onCamera,
                icon: const Icon(Icons.photo_camera_outlined),
                label: const Text('Prendre une photo'),
              ),
            TextButton.icon(
              onPressed: onRemove,
              icon: const Icon(Icons.hide_image_outlined),
              label: const Text('Retirer la photo'),
            ),
          ],
        ),
        if (pickedBytes != null)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text('La photo sera envoyée à l\'enregistrement.',
                style: theme.textTheme.bodySmall),
          ),
      ],
    );
  }
}
