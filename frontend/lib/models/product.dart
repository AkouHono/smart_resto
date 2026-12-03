import '../utils/format.dart';

class Product {
  final int id;
  final String name;
  final String? description;
  final double price;
  final int categoryId;
  final bool isAvailable;
  final String? imageUrl;
  final int position;

  const Product({
    required this.id,
    required this.name,
    this.description,
    required this.price,
    required this.categoryId,
    required this.isAvailable,
    this.imageUrl,
    this.position = 0,
  });

  factory Product.fromJson(Map<String, dynamic> json) => Product(
        id: json['id'] as int,
        name: json['name'] as String,
        description: json['description'] as String?,
        price: parseAmount(json['price']),
        categoryId: json['category_id'] as int,
        isAvailable: json['is_available'] as bool,
        imageUrl: json['image_url'] as String?,
        position: (json['position'] as int?) ?? 0,
      );
}

/// Data sent by the manager to create or update a product.
class ProductInput {
  final String name;
  final String? description;
  final int price; // FCFA, whole number
  final int categoryId;
  final bool isAvailable;
  final String? imageUrl;
  final int position;

  const ProductInput({
    required this.name,
    this.description,
    required this.price,
    required this.categoryId,
    this.isAvailable = true,
    this.imageUrl,
    this.position = 0,
  });

  Map<String, dynamic> toJson() => {
        'name': name.trim(),
        'description': _emptyToNull(description),
        'price': '$price',
        'category_id': categoryId,
        'is_available': isAvailable,
        'image_url': _emptyToNull(imageUrl),
        'position': position,
      };
}

String? _emptyToNull(String? value) {
  final v = value?.trim();
  return (v == null || v.isEmpty) ? null : v;
}
