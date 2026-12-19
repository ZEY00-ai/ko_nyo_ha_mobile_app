import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/utils/delivery_validator.dart';
import '../../../order/data/order_model.dart';
import '../../../order/data/payment_method.dart';
import '../../../order/presentation/providers/order_provider.dart';
import '../../data/cart_item_model.dart';

class CartState {
  final List<CartItemModel> items;
  final bool isDelivery;
  final bool isSubmitting;
  final PaymentMethod paymentMethod;

  const CartState({
    this.items = const [],
    this.isDelivery = false,
    this.isSubmitting = false,
    this.paymentMethod = PaymentMethod.defaultMethod,
  });

  int get totalItems {
    return items.fold(0, (sum, item) => sum + item.quantity);
  }

  double get totalPrice {
    return items.fold(0.0, (sum, item) => sum + item.subtotal);
  }

  bool get isDeliveryEligible =>
      DeliveryValidator.isEligibleForDelivery(totalItems);

  bool get effectiveIsDelivery => isDeliveryEligible && isDelivery;

  CartState copyWith({
    List<CartItemModel>? items,
    bool? isDelivery,
    bool? isSubmitting,
    PaymentMethod? paymentMethod,
  }) {
    return CartState(
      items: items ?? this.items,
      isDelivery: isDelivery ?? this.isDelivery,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      paymentMethod: paymentMethod ?? this.paymentMethod,
    );
  }
}

/// Ringkasan pesanan untuk dialog sukses.
/// Disalin sebelum keranjang dikosongkan.
class CheckoutSummary {
  final String customerName;
  final String customerPhone;
  final String? deliveryAddress; // null berarti Pickup
  final PaymentMethod? paymentMethod; // null berarti Pickup
  final List<CartItemModel> items;
  final int totalItems;
  final double totalPrice;

  const CheckoutSummary({
    required this.customerName,
    required this.customerPhone,
    required this.deliveryAddress,
    this.paymentMethod,
    required this.items,
    required this.totalItems,
    required this.totalPrice,
  });

  bool get isDelivery => deliveryAddress != null;
}

class CartNotifier extends StateNotifier<CartState> {
  CartNotifier() : super(const CartState());

  /// ID unik: menu yang sama dengan kustomisasi sama akan digabung
  String _buildId(
    String menuId,
    String temperature,
    String sugarLevel,
    String note,
  ) {
    return '${menuId}_${temperature}_${sugarLevel}_${note.trim()}';
  }

  void setDelivery(bool value) {
    if (state.isSubmitting) return;
    if (state.isDeliveryEligible) {
      state = state.copyWith(isDelivery: value);
    }
  }

  /// Memilih metode pembayaran (hanya relevan untuk pesanan Delivery).
  void setPaymentMethod(PaymentMethod method) {
    if (state.isSubmitting) return;
    state = state.copyWith(paymentMethod: method);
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
    // Keranjang dikunci selama checkout agar item baru tidak ikut terhapus
    if (state.isSubmitting || quantity <= 0) return;

    final customKey = _buildId(menuId, temperature, sugarLevel, note);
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

  /// Mengubah catatan/kustomisasi item. Jika hasilnya sama dengan item lain,
  /// keduanya digabung.
  void updateCustomization(
    String id, {
    String? temperature,
    String? sugarLevel,
    String? note,
  }) {
    if (state.isSubmitting) return;

    final index = state.items.indexWhere((item) => item.id == id);
    if (index < 0) return;

    final old = state.items[index];
    final newNote = (note ?? old.note).trim();
    final newTemperature = temperature ?? old.temperature;
    final newSugarLevel = sugarLevel ?? old.sugarLevel;
    final newId = _buildId(old.menuId, newTemperature, newSugarLevel, newNote);

    final edited = old.copyWith(
      id: newId,
      temperature: newTemperature,
      sugarLevel: newSugarLevel,
      note: newNote,
    );

    final updated = [...state.items];
    final twinIndex = updated.indexWhere((item) => item.id == newId);

    if (twinIndex >= 0 && twinIndex != index) {
      final twin = updated[twinIndex];
      updated[twinIndex] = twin.copyWith(
        quantity: twin.quantity + old.quantity,
      );
      updated.removeAt(index);
    } else {
      updated[index] = edited;
    }

    _syncState(updated);
  }

  void incrementQuantity(String id) {
    if (state.isSubmitting) return;

    final updated = state.items.map((item) {
      if (item.id == id) {
        return item.copyWith(quantity: item.quantity + 1);
      }
      return item;
    }).toList();

    _syncState(updated);
  }

  void decrementQuantity(String id) {
    if (state.isSubmitting) return;

    final updated = <CartItemModel>[];
    for (final item in state.items) {
      if (item.id != id) {
        updated.add(item);
      } else if (item.quantity > 1) {
        updated.add(item.copyWith(quantity: item.quantity - 1));
      }
    }

    _syncState(updated);
  }

  void removeItem(String id) {
    if (state.isSubmitting) return;

    final updated = state.items.where((item) => item.id != id).toList();
    _syncState(updated);
  }

  /// Satu-satunya pintu perubahan item: di sinilah delivery di-reset
  /// otomatis jika total turun menjadi <= 8.
  void _syncState(List<CartItemModel> updatedItems) {
    final newTotal = updatedItems.fold(0, (sum, item) => sum + item.quantity);
    final eligible = DeliveryValidator.isEligibleForDelivery(newTotal);

    state = state.copyWith(
      items: updatedItems,
      isDelivery: eligible && state.isDelivery,
    );
  }

  void clearCart() {
    state = const CartState();
  }

  /// Mengirim pesanan ke OrderRepository.
  /// Mengembalikan null jika keranjang kosong atau checkout masih berjalan.
  Future<CheckoutSummary?> checkout({
    required WidgetRef ref,
    required String customerName,
    required String customerPhone,
    String? deliveryAddress,
  }) async {
    // Penjaga double-submit
    if (state.items.isEmpty || state.isSubmitting) return null;

    state = state.copyWith(isSubmitting: true);

    try {
      final isDelivery = state.effectiveIsDelivery;
      final summary = CheckoutSummary(
        customerName: customerName.trim(),
        customerPhone: DeliveryValidator.cleanPhone(customerPhone),
        deliveryAddress: isDelivery ? (deliveryAddress?.trim() ?? '-') : null,
        // Metode pembayaran hanya berlaku untuk delivery
        paymentMethod: isDelivery ? state.paymentMethod : null,
        items: List.unmodifiable(state.items),
        totalItems: state.totalItems,
        totalPrice: state.totalPrice,
      );

      final orderItems = summary.items.map((item) {
        final detailParts = <String>[
          '${item.temperature}, ${item.sugarLevel}',
          if (item.note.trim().isNotEmpty) item.note.trim(),
        ];

        return OrderItemModel(
          // 'm1', 'm2', dst. = menu contoh bawaan, tidak ada di database
          menuId: item.menuId.startsWith('m') ? null : item.menuId,
          menuName: item.name,
          qty: item.quantity,
          price: item.price.toInt(),
          note: detailParts.join(' - '),
        );
      }).toList();

      await ref
          .read(orderRepoProvider)
          .checkout(
            customerName: summary.customerName,
            customerPhone: summary.customerPhone,
            orderType: summary.isDelivery ? 'delivery' : 'take_away',
            deliveryAddress: summary.deliveryAddress,
            paymentMethod: summary.paymentMethod?.value,
            totalPrice: summary.totalPrice.toInt(),
            items: orderItems,
          );

      // Kosongkan dulu: pesanan sudah tersimpan, jangan sampai bisa terkirim lagi
      clearCart();

      // Refresh data pesanan agar dashboard kasir ter-update
      ref.invalidate(ordersProvider);

      return summary;
    } finally {
      state = state.copyWith(isSubmitting: false);
    }
  }
}

final cartProvider = StateNotifierProvider<CartNotifier, CartState>((ref) {
  return CartNotifier();
});