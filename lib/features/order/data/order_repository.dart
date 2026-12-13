import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/constants/supabase_constants.dart';
import 'order_model.dart';

class OrderRepository {
  final SupabaseClient _db;
  OrderRepository(this._db);

  Future<void> checkout({
    required String customerName,
    String? customerPhone,
    String orderType = 'dine_in',
    String? deliveryAddress,
    required int totalPrice,
    required List<OrderItemModel> items,
  }) async {
    final totalItems = items.fold<int>(0, (sum, e) => sum + e.qty);

    final res = await _db
        .from(SupabaseConstants.ordersTable)
        .insert({
          'customer_name': customerName.trim(),
          if (customerPhone != null && customerPhone.trim().isNotEmpty)
            'customer_phone': customerPhone.trim(),
          'order_type': orderType,
          if (orderType == 'delivery' &&
              deliveryAddress != null &&
              deliveryAddress.trim().isNotEmpty)
            'delivery_address': deliveryAddress.trim(),
          'total_items': totalItems,
          'total_price': totalPrice,
          'status': 'pending',
        })
        .select('id')
        .single();

    final orderId = res['id'].toString();
    if (items.isNotEmpty) {
      await _db
          .from(SupabaseConstants.orderItemsTable)
          .insert(items.map((e) => e.toMap(orderId)).toList());
    }
  }

  Future<List<OrderModel>> getOrders() async {
    List<dynamic> rows;
    try {
      rows = await _db
          .from(SupabaseConstants.ordersTable)
          .select('*, ${SupabaseConstants.orderItemsTable}(*, menus(name))')
          .order('created_at', ascending: false);
    } on PostgrestException {
      rows = await _db
          .from(SupabaseConstants.ordersTable)
          .select('*, ${SupabaseConstants.orderItemsTable}(*)')
          .order('created_at', ascending: false);
    }

    return List<Map<String, dynamic>>.from(rows)
        .map(OrderModel.fromMap)
        .toList();
  }

  Stream<List<OrderModel>> watchOrders() {
    return _db
        .from(SupabaseConstants.ordersTable)
        .stream(primaryKey: ['id'])
        .order('created_at', ascending: false)
        .asyncMap((_) => getOrders());
  }

  Future<void> updateStatus(
    String orderId,
    String status, {
    required String expectedStatus,
  }) async {
    final allowedStatuses = switch (expectedStatus) {
      'pending' => const ['processing'],
      'processing' => const ['completed', 'cancelled'],
      _ => const <String>[],
    };
    if (!allowedStatuses.contains(status)) {
      throw StateError(
        'Transisi status $expectedStatus ke $status tidak diizinkan.',
      );
    }

    final updatedOrder = await _db
        .from(SupabaseConstants.ordersTable)
        .update({'status': status})
        .eq('id', int.tryParse(orderId) ?? orderId)
        .eq('status', expectedStatus)
        .select('id')
        .maybeSingle();
    if (updatedOrder == null) {
      throw StateError(
        'Status transaksi berubah atau transaksi tidak dapat diperbarui.',
      );
    }
  }
}
