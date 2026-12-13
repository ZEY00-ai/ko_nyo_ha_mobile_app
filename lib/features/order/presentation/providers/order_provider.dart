import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/supabase_provider.dart';
import '../../data/order_model.dart';
import '../../data/order_repository.dart';

final orderRepoProvider = Provider<OrderRepository>(
  (ref) => OrderRepository(ref.watch(supabaseClientProvider)),
);

final orderStatusFilterProvider = StateProvider<String>((ref) => 'all');

final ordersProvider = StreamProvider<List<OrderModel>>(
  (ref) => ref.watch(orderRepoProvider).watchOrders(),
);

Future<void> ubahStatusOrder(
  WidgetRef ref,
  OrderModel order,
  String nextStatus,
) async {
  final allowedStatuses = switch (order.status) {
    'pending' => const ['processing'],
    'processing' => const ['completed', 'cancelled'],
    _ => const <String>[],
  };
  if (!allowedStatuses.contains(nextStatus)) {
    throw StateError(
      'Transisi status ${order.status} ke $nextStatus tidak diizinkan.',
    );
  }

  await ref
      .read(orderRepoProvider)
      .updateStatus(order.id, nextStatus, expectedStatus: order.status);
}
