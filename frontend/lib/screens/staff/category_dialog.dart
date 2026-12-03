import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../models/category.dart';

/// Create or edit a category. Returns null when cancelled.
Future<CategoryInput?> showCategoryDialog(
  BuildContext context, {
  Category? category,
  int initialPosition = 0,
}) {
  return showDialog<CategoryInput>(
    context: context,
    builder: (_) => _CategoryDialog(category: category, initialPosition: initialPosition),
  );
}

class _CategoryDialog extends StatefulWidget {
  const _CategoryDialog({this.category, required this.initialPosition});

  final Category? category;
  final int initialPosition;

  @override
  State<_CategoryDialog> createState() => _CategoryDialogState();
}

class _CategoryDialogState extends State<_CategoryDialog> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.category?.name);
  late final _description = TextEditingController(text: widget.category?.description);
  late final _position =
      TextEditingController(text: '${widget.category?.position ?? widget.initialPosition}');

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    _position.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_form.currentState!.validate()) return;
    Navigator.pop(
      context,
      CategoryInput(
        name: _name.text,
        description: _description.text,
        position: int.parse(_position.text),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.category != null;
    return AlertDialog(
      title: Text(editing ? 'Modifier la catégorie' : 'Nouvelle catégorie'),
      content: SizedBox(
        width: 420,
        child: Form(
          key: _form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _name,
                autofocus: true,
                maxLength: 100,
                decoration: const InputDecoration(
                    labelText: 'Nom *', hintText: 'Ex. : Entrées', border: OutlineInputBorder()),
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Le nom est obligatoire' : null,
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _description,
                maxLength: 1000,
                maxLines: 2,
                decoration: const InputDecoration(
                    labelText: 'Description (facultatif)', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _position,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: const InputDecoration(
                  labelText: 'Ordre d\'affichage',
                  helperText: 'Plus petit = plus haut dans le menu (10, 20, 30…)',
                  border: OutlineInputBorder(),
                ),
                validator: (v) {
                  final n = int.tryParse(v ?? '');
                  return (n == null || n > 10000) ? 'Nombre entre 0 et 10 000' : null;
                },
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Annuler')),
        FilledButton(onPressed: _submit, child: Text(editing ? 'Enregistrer' : 'Créer')),
      ],
    );
  }
}
