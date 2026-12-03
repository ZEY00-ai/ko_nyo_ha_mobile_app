import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../data/order_model.dart';
import '../../data/order_repository.dart';

final orderRepoProvider = Provider(
  (ref) => OrderRepository(Supabase.instance.client),
);

final ordersProvider = FutureProvider<List<OrderModel>>((ref) {
  return ref.watch(orderRepoProvider).getOrders();
});

Future<void> ubahStatusOrder(WidgetRef ref, String id, String status) async {
  await ref.read(orderRepoProvider).updateStatus(id, status);
  ref.invalidate(ordersProvider);
}