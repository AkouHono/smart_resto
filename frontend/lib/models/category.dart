class Category {
  final int id;
  final String name;
  final String? description;
  final int position;

  const Category({
    required this.id,
    required this.name,
    this.description,
    this.position = 0,
  });

  factory Category.fromJson(Map<String, dynamic> json) => Category(
        id: json['id'] as int,
        name: json['name'] as String,
        description: json['description'] as String?,
        position: (json['position'] as int?) ?? 0,
      );
}

/// Data sent to create or update a category.
class CategoryInput {
  final String name;
  final String? description;
  final int position;

  const CategoryInput({required this.name, this.description, this.position = 0});

  Map<String, dynamic> toJson() => {
        'name': name.trim(),
        'description': _emptyToNull(description),
        'position': position,
      };
}

String? _emptyToNull(String? value) {
  final v = value?.trim();
  return (v == null || v.isEmpty) ? null : v;
}
