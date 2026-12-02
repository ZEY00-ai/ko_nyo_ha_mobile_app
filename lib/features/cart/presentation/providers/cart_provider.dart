import 'package:flutter/material.dart';

import '../../data/cart_item_model.dart';
import '../../../../core/utils/delivery_validator.dart';

class CartProvider extends ChangeNotifier {
  final List<CartItemModel> _items = [];
  bool _isDelivery = false;

  List<CartItemModel> get items => List.unmodifiable(_items);

  int get totalItems {
    return _items.fold(0, (sum, item) => sum + item.quantity);
  }

  double get totalPrice {
    return _items.fold(0.0, (sum, item) => sum + item.subtotal);
  }

  // Menggunakan validator dari core/utils/delivery_validator.dart (totalItems > 8)
  bool get isDeliveryEligible =>
      DeliveryValidator.isEligibleForDelivery(totalItems);

  bool get isDelivery => isDeliveryEligible ? _isDelivery : false;

  void setDelivery(bool value) {
    if (isDeliveryEligible) {
      _isDelivery = value;
      notifyListeners();
    }
  }

  void addItem({
    required String menuId,
    required String name,
    required double price,
    String? imageUrl,
    required String temperature,
    required String sugarLevel,
    String note = '',
    int quantity = 1,
  }) {
    final customKey = '${menuId}_${temperature}_${sugarLevel}_${note.trim()}';
    final existingIndex = _items.indexWhere((item) => item.id == customKey);

    if (existingIndex >= 0) {
      _items[existingIndex].quantity += quantity;
    } else {
      _items.add(
        CartItemModel(
          id: customKey,
          menuId: menuId,
          name: name,
          price: price,
          imageUrl: imageUrl,
          temperature: temperature,
          sugarLevel: sugarLevel,
          note: note.trim(),
          quantity: quantity,
        ),
      );
    }
    notifyListeners();
  }

  void incrementQuantity(String id) {
    final index = _items.indexWhere((item) => item.id == id);
    if (index >= 0) {
      _items[index].quantity++;
      notifyListeners();
    }
  }

  void decrementQuantity(String id) {
    final index = _items.indexWhere((item) => item.id == id);
    if (index >= 0) {
      if (_items[index].quantity > 1) {
        _items[index].quantity--;
      } else {
        _items.removeAt(index);
      }
      if (!isDeliveryEligible) {
        _isDelivery = false;
      }
      notifyListeners();
    }
  }

  void removeItem(String id) {
    _items.removeWhere((item) => item.id == id);
    if (!isDeliveryEligible) {
      _isDelivery = false;
    }
    notifyListeners();
  }

  void clearCart() {
    _items.clear();
    _isDelivery = false;
    notifyListeners();
  }
}
