import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/utils/delivery_validator.dart';
import '../../../order/data/order_model.dart';
import '../../../order/presentation/providers/order_provider.dart';
import '../../data/cart_item_model.dart';

class CartState {
  final List<CartItemModel> items;
  final bool isDelivery;
  final bool isSubmitting;

  const CartState({
    this.items = const [],
    this.isDelivery = false,
    this.isSubmitting = false,
  });

  int get totalItems {
    return items.fold(0, (sum, item) => sum + item.quantity);
  }

  double get totalPrice {
    return items.fold(0.0, (sum, item) => sum + item.subtotal);
  }

  bool get isDeliveryEligible =>
      DeliveryValidator.isEligibleForDelivery(totalItems);

  bool get effectiveIsDelivery => isDeliveryEligible ? isDelivery : false;

  CartState copyWith({
    List<CartItemModel>? items,
    bool? isDelivery,
    bool? isSubmitting,
  }) {
    return CartState(
      items: items ?? this.items,
      isDelivery: isDelivery ?? this.isDelivery,
      isSubmitting: isSubmitting ?? this.isSubmitting,
    );
  }
}

class CartNotifier extends StateNotifier<CartState> {
  CartNotifier() : super(const CartState());

  void setDelivery(bool value) {
    if (state.isDeliveryEligible) {
      state = state.copyWith(isDelivery: value);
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
    final updated = [...state.items];
    final existingIndex = updated.indexWhere((item) => item.id == customKey);

    if (existingIndex >= 0) {
      final existing = updated[existingIndex];
      updated[existingIndex] = existing.copyWith(
        quantity: existing.quantity + quantity,
      );
    } else {
      updated.add(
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

    _syncState(updated);
  }

  void incrementQuantity(String id) {
    final updated = state.items.map((item) {
      if (item.id == id) {
        return item.copyWith(quantity: item.quantity + 1);
      }
      return item;
    }).toList();

    _syncState(updated);
  }

  void decrementQuantity(String id) {
    final updated = <CartItemModel>[];
    for (final item in state.items) {
      if (item.id == id) {
        if (item.quantity > 1) {
          updated.add(item.copyWith(quantity: item.quantity - 1));
        }
      } else {
        updated.add(item);
      }
    }

    _syncState(updated);
  }

  void removeItem(String id) {
    final updated = state.items.where((item) => item.id != id).toList();
    _syncState(updated);
  }

  void _syncState(List<CartItemModel> updatedItems) {
    final newTotal = updatedItems.fold(0, (sum, item) => sum + item.quantity);
    final eligible = DeliveryValidator.isEligibleForDelivery(newTotal);

    state = state.copyWith(
      items: updatedItems,
      isDelivery: eligible ? state.isDelivery : false,
    );
  }

  void clearCart() {
    state = const CartState();
  }

  /// Menyelesaikan checkout dan mengirim pesanan ke OrderRepository (Orang 5)
  Future<void> checkout({
    required WidgetRef ref,
    required String customerName,
    required String customerPhone,
    String? deliveryAddress,
  }) async {
    if (state.isSubmitting) {
      throw StateError('Checkout sedang diproses.');
    }
    if (state.items.isEmpty) {
      throw StateError('Keranjang masih kosong.');
    }

    state = state.copyWith(isSubmitting: true);

    try {
      final isDelivery = state.effectiveIsDelivery;
      if (isDelivery &&
          (deliveryAddress == null || deliveryAddress.trim().isEmpty)) {
        throw StateError('Alamat pengantaran wajib diisi.');
      }

      final orderItems = state.items.map((item) {
        final detailParts = <String>[
          '${item.temperature}, ${item.sugarLevel}',
          if (item.note.trim().isNotEmpty) item.note.trim(),
        ];

        return OrderItemModel(
          menuId: item.menuId,
          menuName: item.name,
          qty: item.quantity,
          price: item.price.round(),
          note: detailParts.join(' - '),
        );
      }).toList();

      await ref
          .read(orderRepoProvider)
          .checkout(
            customerName: customerName.trim(),
            customerPhone: customerPhone.trim(),
            orderType: isDelivery ? 'delivery' : 'take_away',
            deliveryAddress: isDelivery ? deliveryAddress?.trim() : null,
            totalPrice: state.totalPrice.round(),
            items: orderItems,
          );

      ref.invalidate(ordersProvider);

      clearCart();
    } finally {
      state = state.copyWith(isSubmitting: false);
    }
  }
}

final cartProvider = StateNotifierProvider<CartNotifier, CartState>((ref) {
  return CartNotifier();
});
