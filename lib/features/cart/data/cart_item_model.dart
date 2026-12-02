class CartItemModel {
  final String id;
  final String menuId;
  final String name;
  final double price;
  final String? imageUrl;
  final String temperature;
  final String sugarLevel;
  final String note;
  int quantity;

  CartItemModel({
    required this.id,
    required this.menuId,
    required this.name,
    required this.price,
    this.imageUrl,
    required this.temperature,
    required this.sugarLevel,
    this.note = '',
    this.quantity = 1,
  });

  double get subtotal => price * quantity;

  Map<String, dynamic> toOrderItemMap() {
    return {
      'menu_id': menuId,
      'menu_name': name,
      'price': price,
      'quantity': quantity,
      'temperature': temperature,
      'sugar_level': sugarLevel,
      'note': note,
      'subtotal': subtotal,
    };
  }
}
