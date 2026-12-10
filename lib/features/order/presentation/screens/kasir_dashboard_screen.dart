import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../presentation/providers/order_provider.dart';
import '../../../auth/presentation/widgets/logout_button.dart';

class KasirDashboardScreen extends ConsumerWidget {
  const KasirDashboardScreen({super.key});

  String _nextStatus(String status) {
    if (status == 'pending') return 'diproses';
    if (status == 'diproses') return 'selesai';
    return 'selesai';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ordersAsync = ref.watch(ordersProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Kasir - Pesanan'),
        actions: const [LogoutButton()],
      ),
      body: ordersAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (orders) => ListView.builder(
          itemCount: orders.length,
          itemBuilder: (context, i) {
            final order = orders[i];
            return ListTile(
              title: Text('${order.customerName} • Rp ${order.totalPrice}'),
              subtitle: Text('Status: ${order.status}'),
              trailing: order.status == 'selesai'
                  ? const Text('Selesai')
                  : ElevatedButton(
                      onPressed: () => ubahStatusOrder(
                        ref,
                        order.id,
                        _nextStatus(order.status),
                      ),
                      child: Text('Ke ${_nextStatus(order.status)}'),
                    ),
            );
          },
        ),
      ),
    );
  }
}
