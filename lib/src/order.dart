class OrderItem {
  final String name;
  final int quantity;
  final String unit;

  OrderItem({
    required this.name,
    required this.quantity,
    required this.unit,
  });

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'quantity': quantity,
      'unit': unit,
    };
  }
}

class Order {
  final String id;
  final int orderIndex;
  final String vessel;
  final String port;
  final String notes;
  final String status;
  final String createdBy;
  final DateTime createdAt;
  final List<OrderItem> items;

  Order({
    required this.id,
    required this.orderIndex,
    required this.vessel,
    required this.port,
    required this.notes,
    required this.status,
    required this.createdBy,
    required this.createdAt,
    required this.items,
  });

  Map<String, dynamic> toMap() {
    return {
      'orderIndex': orderIndex,
      'vessel': vessel,
      'port': port,
      'notes': notes,
      'status': status,
      'createdBy': createdBy,
      'createdAt': createdAt,
      'items': items.map((e) => e.toMap()).toList(),
    };
  }
}
