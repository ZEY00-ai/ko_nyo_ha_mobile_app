class OrderItemModel {
  final String menuName;
  final int qty;
  final int price;
  final String? note;

  const OrderItemModel({
    required this.menuName,
    required this.qty,
    required this.price,
    this.note,
  });

  Map<String, dynamic> toMap(String orderId) => {
        'order_id': orderId,
        'menu_name': menuName,
        'qty': qty,
        'price': price,
        'note': note,
      };
}

class OrderModel {
  final String id;
  final String customerName;
  final int totalPrice;
  final String status; // pending, diproses, selesai
  final List<OrderItemModel> items;

  const OrderModel({
    required this.id,
    required this.customerName,
    required this.totalPrice,
    required this.status,
    this.items = const [],
  });

  factory OrderModel.fromMap(Map<String, dynamic> map) => OrderModel(
        id: map['id'].toString(),
        customerName: map['customer_name'] ?? 'Pengunjung',
        totalPrice: (map['total_price'] as num?)?.toInt() ?? 0,
        status: map['status'] ?? 'pending',
      );
}