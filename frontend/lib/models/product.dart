import '../utils/format.dart';

class Product {
  final int id;
  final String name;
  final String? description;
  final double price;
  final int categoryId;
  final bool isAvailable;

  const Product({
    required this.id,
    required this.name,
    this.description,
    required this.price,
    required this.categoryId,
    required this.isAvailable,
  });

  factory Product.fromJson(Map<String, dynamic> json) => Product(
        id: json['id'] as int,
        name: json['name'] as String,
        description: json['description'] as String?,
        price: parseAmount(json['price']),
        categoryId: json['category_id'] as int,
        isAvailable: json['is_available'] as bool,
      );
}
