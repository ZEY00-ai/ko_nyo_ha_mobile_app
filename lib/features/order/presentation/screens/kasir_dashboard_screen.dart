import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../shared/widgets/loading_widget.dart';
import '../../../auth/presentation/widgets/logout_button.dart';
import '../../data/order_model.dart';
import '../providers/order_provider.dart';
import 'order_history_screen.dart';

class KasirDashboardScreen extends ConsumerWidget {
  const KasirDashboardScreen({super.key});

  static const _filters = [
    ('all', 'Semua'),
    ('pending', 'Menunggu'),
    ('processing', 'Diproses'),
    ('completed', 'Selesai'),
    ('cancelled', 'Batal'),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filter = ref.watch(orderStatusFilterProvider);
    final ordersAsync = ref.watch(ordersProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard Kasir'),
        actions: [
          IconButton(
            tooltip: 'Riwayat',
            icon: const Icon(Icons.history),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const OrderHistoryScreen()),
            ),
          ),
          IconButton(
            tooltip: 'Refresh',
            icon: const Icon(Icons.refresh),
            onPressed: () => ref.invalidate(ordersProvider),
          ),
          const LogoutButton(),
        ],
      ),
      body: Column(
        children: [
          // Filter status
          Container(
            color: AppTheme.pureWhite,
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                children: _filters.map((item) {
                  final selected = filter == item.$1;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(item.$2),
                      selected: selected,
                      selectedColor: AppTheme.primaryMaroon,
                      labelStyle: TextStyle(
                        color: selected
                            ? AppTheme.pureWhite
                            : AppTheme.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                      onSelected: (_) =>
                          ref.read(orderStatusFilterProvider.notifier).state =
                              item.$1,
                    ),
                  );
                }).toList(),
              ),
            ),
          ),

          // Daftar pesanan
          Expanded(
            child: ordersAsync.when(
              loading: () => const LoadingWidget(color: AppTheme.primaryMaroon),
              error: (e, _) => Center(child: Text('Gagal memuat: $e')),
              data: (allOrders) {
                final orders = filter == 'all'
                    ? allOrders
                    : allOrders.where((o) => o.status == filter).toList();

                if (orders.isEmpty) {
                  return const Center(
                    child: Text('Belum ada pesanan pada kategori ini.'),
                  );
                }

                return RefreshIndicator(
                  onRefresh: () => ref.refresh(ordersProvider.future),
                  child: ListView.builder(
                    padding: const EdgeInsets.all(12),
                    itemCount: orders.length,
                    itemBuilder: (context, i) =>
                        _buildOrderCard(context, ref, orders[i]),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOrderCard(BuildContext context, WidgetRef ref, OrderModel o) {
    final statusColor = switch (o.status) {
      'processing' => AppTheme.warningColor,
      'completed' => AppTheme.successColor,
      'cancelled' => AppTheme.errorColor,
      _ => AppTheme.primaryMaroon,
    };

    final statusLabel = switch (o.status) {
      'processing' => 'Diproses',
      'completed' => 'Selesai',
      'cancelled' => 'Dibatalkan',
      _ => 'Menunggu',
    };

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    o.customerName,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                Chip(
                  label: Text(
                    statusLabel,
                    style: TextStyle(color: statusColor, fontSize: 12),
                  ),
                  backgroundColor: statusColor.withValues(alpha: 0.12),
                  side: BorderSide.none,
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              '${o.orderType.toUpperCase()}'
              '${o.customerPhone != null ? ' • ${o.customerPhone}' : ''}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            if (o.orderType == 'delivery' &&
                o.deliveryAddress != null &&
                o.deliveryAddress!.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  'Alamat: ${o.deliveryAddress}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            if (o.items.isNotEmpty) ...[
              const Divider(height: 16),
              ...o.items.map(
                (it) => Text(
                  '• ${it.qty}x ${it.menuName}'
                  '${it.note != null && it.note!.isNotEmpty ? ' (${it.note})' : ''}',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ),
            ],
            const Divider(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  CurrencyFormatter.formatRupiah(o.totalPrice),
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: AppTheme.primaryMaroon,
                  ),
                ),
                if (o.status == 'pending' || o.status == 'processing')
                  Row(
                    children: [
                      OutlinedButton(
                        onPressed: () => _ubah(context, ref, o.id, 'cancelled'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppTheme.errorColor,
                          side: const BorderSide(color: AppTheme.errorColor),
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                        ),
                        child: const Text('Batal'),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton(
                        onPressed: () => _ubah(
                          context,
                          ref,
                          o.id,
                          o.status == 'pending' ? 'processing' : 'completed',
                        ),
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                        ),
                        child: Text(
                          o.status == 'pending' ? 'Proses' : 'Selesai',
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _ubah(
    BuildContext context,
    WidgetRef ref,
    String id,
    String status,
  ) async {
    try {
      await ubahStatusOrder(ref, id, status);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Status pesanan diubah ke $status')),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal update status: $e'),
          backgroundColor: AppTheme.errorColor,
        ),
      );
    }
  }
}
