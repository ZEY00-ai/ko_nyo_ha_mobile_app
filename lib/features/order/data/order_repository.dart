import 'package:supabase_flutter/supabase_flutter.dart';
import 'order_model.dart';

class OrderRepository {
  final SupabaseClient _db;
  OrderRepository(this._db);

  Future<void> checkout({
    required String customerName,
    required int totalPrice,
    required List<OrderItemModel> items,
  }) async {
    final res = await _db
        .from('orders')
        .insert({
          'customer_name': customerName,
          'total_price': totalPrice,
          'status': 'pending',
        })
        .select('id')
        .single();

    final orderId = res['id'].toString();
    await _db.from('order_items').insert(
          items.map((e) => e.toMap(orderId)).toList(),
        );
  }

  Future<List<OrderModel>> getOrders() async {
    final rows = await _db
        .from('orders')
        .select()
        .order('created_at', ascending: false);

    return List<Map<String, dynamic>>.from(rows)
        .map(OrderModel.fromMap)
        .toList();
  }

  Future<void> updateStatus(String orderId, String status) async {
    await _db.from('orders').update({'status': status}).eq('id', orderId);
  }
}