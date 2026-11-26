import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/supabase_provider.dart';
import '../../data/order_model.dart';
import '../../data/order_repository.dart';

final orderRepoProvider = Provider<OrderRepository>(
  (ref) => OrderRepository(ref.watch(supabaseClientProvider)),
);

final orderStatusFilterProvider = StateProvider<String>((ref) => 'all');

final ordersProvider = FutureProvider<List<OrderModel>>(
  (ref) => ref.watch(orderRepoProvider).getOrders(),
);

Future<void> ubahStatusOrder(WidgetRef ref, String id, String status) async {
  await ref.read(orderRepoProvider).updateStatus(id, status);
  ref.invalidate(ordersProvider);
}
