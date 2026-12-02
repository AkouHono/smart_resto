class RestaurantTable {
  final int id;
  final int tableNumber;
  final int capacity;
  final bool isAvailable;

  const RestaurantTable({
    required this.id,
    required this.tableNumber,
    required this.capacity,
    required this.isAvailable,
  });

  factory RestaurantTable.fromJson(Map<String, dynamic> json) => RestaurantTable(
        id: json['id'] as int,
        tableNumber: json['table_number'] as int,
        capacity: json['capacity'] as int,
        isAvailable: json['is_available'] as bool,
      );
}
