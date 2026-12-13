class OrderItemModel {
  final String? menuId;
  final String menuName;
  final int qty;
  final int price;
  final String? note;

  const OrderItemModel({
    this.menuId,
    required this.menuName,
    required this.qty,
    required this.price,
    this.note,
  });

  int get subtotal => price * qty;

  factory OrderItemModel.fromMap(Map<String, dynamic> map) {
    final menu = map['menus'];
    final name = menu is Map && menu['name'] != null
        ? menu['name'].toString()
        : (map['menu_name'] ?? 'Item').toString();
    final rawQuantity = map['quantity'] ?? map['qty'];
    final qty = rawQuantity is num
        ? rawQuantity.toInt()
        : int.tryParse('$rawQuantity') ?? 1;
    final rawSubtotal = map['subtotal'];
    final sub = rawSubtotal is num
        ? rawSubtotal.toInt()
        : int.tryParse('$rawSubtotal');
    final rawPrice = map['price'];
    final price =
        (rawPrice is num ? rawPrice.toInt() : int.tryParse('$rawPrice')) ??
        (sub != null && qty > 0 ? sub ~/ qty : 0);

    return OrderItemModel(
      menuId: map['menu_id']?.toString(),
      menuName: name,
      qty: qty,
      price: price,
      note: (map['customization'] ?? map['note'])?.toString(),
    );
  }

  Map<String, dynamic> toMap(String orderId) => {
    'order_id': int.tryParse(orderId) ?? orderId,
    if (menuId != null && menuId!.isNotEmpty)
      'menu_id': int.tryParse(menuId!) ?? menuId,
    'quantity': qty,
    if (note != null && note!.trim().isNotEmpty) 'customization': note!.trim(),
    'subtotal': subtotal,
  };
}

class OrderModel {
  final String id;
  final String customerName;
  final String? customerPhone;
  final String orderType; // dine_in, take_away, delivery
  final String? deliveryAddress;
  final int totalPrice;
  final String status; // pending, processing, completed, cancelled
  final DateTime? createdAt;
  final List<OrderItemModel> items;

  const OrderModel({
    required this.id,
    required this.customerName,
    this.customerPhone,
    this.orderType = 'dine_in',
    this.deliveryAddress,
    required this.totalPrice,
    required this.status,
    this.createdAt,
    this.items = const [],
  });

  factory OrderModel.fromMap(Map<String, dynamic> map) {
    final rawItems = map['order_items'] as List? ?? [];
    return OrderModel(
      id: map['id'].toString(),
      customerName: (map['customer_name'] ?? 'Pengunjung').toString(),
      customerPhone: map['customer_phone']?.toString(),
      orderType: (map['order_type'] ?? 'dine_in').toString(),
      deliveryAddress: map['delivery_address']?.toString(),
      totalPrice: _asInt(map['total_price']) ?? 0,
      status: (map['status'] ?? 'pending').toString(),
      createdAt: DateTime.tryParse('${map['created_at'] ?? ''}')?.toLocal(),
      items: rawItems
          .whereType<Map>()
          .map((e) => OrderItemModel.fromMap(Map<String, dynamic>.from(e)))
          .toList(),
    );
  }

  static int? _asInt(dynamic value) {
    if (value is num) return value.toInt();
    return int.tryParse('$value');
  }
}
