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

  CartItemModel copyWith({
    String? id,
    String? menuId,
    String? name,
    double? price,
    String? imageUrl,
    String? temperature,
    String? sugarLevel,
    String? note,
    int? quantity,
  }) {
    return CartItemModel(
      id: id ?? this.id,
      menuId: menuId ?? this.menuId,
      name: name ?? this.name,
      price: price ?? this.price,
      imageUrl: imageUrl ?? this.imageUrl,
      temperature: temperature ?? this.temperature,
      sugarLevel: sugarLevel ?? this.sugarLevel,
      note: note ?? this.note,
      quantity: quantity ?? this.quantity,
    );
  }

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
