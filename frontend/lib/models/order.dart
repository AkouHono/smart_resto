import '../utils/format.dart';

/// Same values as the backend (pending -> preparing -> ready -> completed).
enum OrderStatus {
  pending('pending', 'En attente'),
  preparing('preparing', 'En préparation'),
  ready('ready', 'Prête'),
  completed('completed', 'Terminée');

  final String value;
  final String label;
  const OrderStatus(this.value, this.label);

  static OrderStatus fromValue(String value) =>
      OrderStatus.values.firstWhere((s) => s.value == value);

  /// Next allowed status, or null when the order is completed.
  OrderStatus? get next {
    final i = OrderStatus.values.indexOf(this);
    return i + 1 < OrderStatus.values.length ? OrderStatus.values[i + 1] : null;
  }
}

class Customer {
  final int id;
  final String name;
  final String phone;
  final String? email;

  const Customer({required this.id, required this.name, required this.phone, this.email});

  factory Customer.fromJson(Map<String, dynamic> json) => Customer(
        id: json['id'] as int,
        name: json['name'] as String,
        phone: json['phone'] as String,
        email: json['email'] as String?,
      );
}

class OrderItem {
  final int id;
  final int productId;
  final String productName;
  final int quantity;
  final double unitPrice;
  final double subtotal;

  const OrderItem({
    required this.id,
    required this.productId,
    required this.productName,
    required this.quantity,
    required this.unitPrice,
    required this.subtotal,
  });

  factory OrderItem.fromJson(Map<String, dynamic> json) => OrderItem(
        id: json['id'] as int,
        productId: json['product_id'] as int,
        productName: json['product_name'] as String,
        quantity: json['quantity'] as int,
        unitPrice: parseAmount(json['unit_price']),
        subtotal: parseAmount(json['subtotal']),
      );
}

class Order {
  final int id;
  final OrderStatus status;
  final double totalAmount;
  final DateTime createdAt;
  final DateTime updatedAt;
  final Customer customer;
  final int? tableId;
  final int? tableNumber;
  final List<OrderItem> items;

  const Order({
    required this.id,
    required this.status,
    required this.totalAmount,
    required this.createdAt,
    required this.updatedAt,
    required this.customer,
    this.tableId,
    this.tableNumber,
    required this.items,
  });

  factory Order.fromJson(Map<String, dynamic> json) => Order(
        id: json['id'] as int,
        status: OrderStatus.fromValue(json['status'] as String),
        totalAmount: parseAmount(json['total_amount']),
        createdAt: DateTime.parse(json['created_at'] as String).toLocal(),
        updatedAt: DateTime.parse(json['updated_at'] as String).toLocal(),
        customer: Customer.fromJson(json['customer'] as Map<String, dynamic>),
        tableId: json['table_id'] as int?,
        tableNumber: json['table_number'] as int?,
        items: (json['items'] as List)
            .map((e) => OrderItem.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

/// What the app sends to POST /orders/. No price: the backend computes everything.
class OrderRequest {
  final String customerName;
  final String customerPhone;
  final String? customerEmail;
  final int? tableId;
  final Map<int, int> quantities; // productId -> quantity

  const OrderRequest({
    required this.customerName,
    required this.customerPhone,
    this.customerEmail,
    this.tableId,
    required this.quantities,
  });

  Map<String, dynamic> toJson() => {
        'customer': {
          'name': customerName,
          'phone': customerPhone,
          if (customerEmail != null && customerEmail!.isNotEmpty) 'email': customerEmail,
        },
        if (tableId != null) 'table_id': tableId,
        'items': [
          for (final e in quantities.entries) {'product_id': e.key, 'quantity': e.value},
        ],
      };
}
