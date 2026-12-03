import 'package:flutter/material.dart';

/// Icon and gradient for a menu category, guessed from its name.
/// Used for category chips and for dishes without a photo.
class CategoryStyle {
  final IconData icon;
  final List<Color> gradient;

  const CategoryStyle(this.icon, this.gradient);

  static const _fallback = CategoryStyle(
    Icons.restaurant,
    [Color(0xFFE4572E), Color(0xFFF6B73C)],
  );

  static const _rules = <(List<String>, CategoryStyle)>[
    (
      ['entrée', 'entree', 'starter', 'salade'],
      CategoryStyle(Icons.eco_rounded, [Color(0xFF2E9E6B), Color(0xFF9BD770)]),
    ),
    (
      ['plat', 'grill', 'braisé', 'main'],
      CategoryStyle(Icons.dinner_dining_rounded, [Color(0xFFC0392B), Color(0xFFE67E22)]),
    ),
    (
      ['boisson', 'jus', 'drink', 'bar', 'cocktail'],
      CategoryStyle(Icons.local_drink_rounded, [Color(0xFF8E2DE2), Color(0xFFE94B8A)]),
    ),
    (
      ['dessert', 'sucré', 'glace', 'pâtisserie'],
      CategoryStyle(Icons.icecream_rounded, [Color(0xFFF06292), Color(0xFFFFB74D)]),
    ),
    (
      ['petit-déjeuner', 'petit dejeuner', 'breakfast', 'café'],
      CategoryStyle(Icons.free_breakfast_rounded, [Color(0xFF795548), Color(0xFFD7A86E)]),
    ),
    (
      ['poisson', 'fruits de mer', 'fish'],
      CategoryStyle(Icons.set_meal_rounded, [Color(0xFF1E88E5), Color(0xFF4DD0E1)]),
    ),
  ];

  static CategoryStyle of(String? categoryName) {
    final name = (categoryName ?? '').toLowerCase();
    for (final (keywords, style) in _rules) {
      if (keywords.any(name.contains)) return style;
    }
    return _fallback;
  }
}
