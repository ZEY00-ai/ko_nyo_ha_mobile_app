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
    final qty = (map['quantity'] ?? map['qty'] as num?)?.toInt() ?? 1;
    final sub = (map['subtotal'] as num?)?.toInt();
    final price =
        (map['price'] as num?)?.toInt() ??
        (sub != null && qty > 0 ? sub ~/ qty : 0);

    return OrderItemModel(
      menuId: map['menu_id']?.toString(),
      menuName: name,
      qty: qty,
      price: price,
      note: map['notes']?.toString(),
    );
  }

  Map<String, dynamic> toMap(String orderId) => {
    'order_id': int.tryParse(orderId) ?? orderId,
    if (menuId != null && menuId!.isNotEmpty)
      'menu_id': int.tryParse(menuId!) ?? menuId,
    'quantity': qty,
    if (note != null && note!.trim().isNotEmpty) 'notes': note!.trim(),
    'subtotal': subtotal,
  };
}

class OrderModel {
  final String id;
  final String customerName;
  final String? customerPhone;
  final String orderType; // dine_in, take_away, delivery
  final String? deliveryAddress;
  final String? paymentMethod; // qris, bank_transfer, cod (hanya delivery)
  final int totalPrice;
  final String status; // pending, processing, delivering, completed, cancelled
  final DateTime? createdAt;
  final List<OrderItemModel> items;

  const OrderModel({
    required this.id,
    required this.customerName,
    this.customerPhone,
    this.orderType = 'dine_in',
    this.deliveryAddress,
    this.paymentMethod,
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
      paymentMethod: map['payment_method']?.toString(),
      totalPrice: (map['total_price'] as num?)?.toInt() ?? 0,
      status: (map['status'] ?? 'pending').toString(),
      createdAt: DateTime.tryParse('${map['created_at'] ?? ''}')?.toLocal(),
      items: rawItems
          .whereType<Map>()
          .map((e) => OrderItemModel.fromMap(Map<String, dynamic>.from(e)))
          .toList(),
    );
  }
}