import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../shared/widgets/loading_widget.dart';
import '../../../auth/presentation/widgets/logout_button.dart';
import '../../data/order_model.dart';
import '../providers/order_provider.dart';
import '../widgets/digital_receipt_dialog.dart';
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
    final selectedFilter = ref.watch(orderStatusFilterProvider);
    final ordersAsync = ref.watch(ordersProvider);
    final pendingCount = ordersAsync.maybeWhen(
      data: (orders) =>
          orders.where((order) => order.status == 'pending').length,
      orElse: () => 0,
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard Kasir'),
        actions: [
          IconButton(
            tooltip: 'Riwayat transaksi',
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const OrderHistoryScreen(),
              ),
            ),
            icon: Badge(
              label: Text('$pendingCount'),
              isLabelVisible: true,
              child: const Icon(Icons.receipt_long),
            ),
          ),
          const LogoutButton(),
          const SizedBox(width: 8),
        ],
      ),
      body: Column(
        children: [
          _PendingOrdersBanner(count: pendingCount),
          _buildFilters(context, ref, selectedFilter),
          Expanded(
            child: ordersAsync.when(
              loading: () => const LoadingWidget(color: AppTheme.primaryMaroon),
              error: (error, _) => _OrderListMessage(
                icon: Icons.cloud_off_outlined,
                message: 'Gagal memuat pesanan: $error',
                action: () => ref.invalidate(ordersProvider),
                actionLabel: 'Coba lagi',
              ),
              data: (allOrders) {
                final orders = selectedFilter == 'all'
                    ? allOrders
                    : allOrders
                          .where((order) => order.status == selectedFilter)
                          .toList();

                if (orders.isEmpty) {
                  return RefreshIndicator(
                    onRefresh: () async {
                      await ref
                          .refresh(ordersProvider.future)
                          .then<void>((_) {});
                    },
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: [
                        const SizedBox(height: 100),
                        Icon(
                          Icons.inbox_outlined,
                          size: 52,
                          color: Theme.of(context).colorScheme.outline,
                        ),
                        const SizedBox(height: 12),
                        Center(
                          child: Text(
                            selectedFilter == 'all'
                                ? 'Belum ada pesanan masuk.'
                                : 'Tidak ada pesanan dengan status ${_statusLabel(selectedFilter)}.',
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ],
                    ),
                  );
                }

                return RefreshIndicator(
                  onRefresh: () async {
                    await ref.refresh(ordersProvider.future).then<void>((_) {});
                  },
                  child: ListView.builder(
                    padding: const EdgeInsets.all(12),
                    itemCount: orders.length,
                    itemBuilder: (context, index) =>
                        _buildOrderCard(context, ref, orders[index]),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilters(
    BuildContext context,
    WidgetRef ref,
    String selectedFilter,
  ) {
    return Container(
      color: AppTheme.pureWhite,
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Row(
          children: _filters.map((filter) {
            final selected = selectedFilter == filter.$1;
            return Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(filter.$2),
                selected: selected,
                selectedColor: AppTheme.primaryMaroon,
                labelStyle: TextStyle(
                  color: selected ? AppTheme.pureWhite : AppTheme.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
                onSelected: (_) =>
                    ref.read(orderStatusFilterProvider.notifier).state =
                        filter.$1,
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildOrderCard(
    BuildContext context,
    WidgetRef ref,
    OrderModel order,
  ) {
    final statusColor = switch (order.status) {
      'processing' => AppTheme.warningColor,
      'completed' => AppTheme.successColor,
      'cancelled' => AppTheme.errorColor,
      _ => AppTheme.primaryMaroon,
    };

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    order.customerName,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                const SizedBox(width: 8),
                Chip(
                  label: Text(
                    _statusLabel(order.status),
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
              'Transaksi #${_shortId(order.id)}'
              '${order.customerPhone != null ? ' • ${order.customerPhone}' : ''}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                '${_orderTypeLabel(order.orderType)}'
                '${order.createdAt == null ? '' : ' • ${_formatDate(order.createdAt!)}'}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
            if (order.orderType == 'delivery' &&
                order.deliveryAddress != null &&
                order.deliveryAddress!.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.location_on_outlined, size: 18),
                    const SizedBox(width: 6),
                    Expanded(child: Text(order.deliveryAddress!)),
                  ],
                ),
              ),
            const Divider(height: 18),
            if (order.items.isNotEmpty)
              ...order.items.map(
                (item) => Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text(
                    '• ${item.qty} × ${item.menuName}'
                    '${item.note == null || item.note!.isEmpty ? '' : ' (${item.note})'}',
                    softWrap: true,
                  ),
                ),
              )
            else
              Text(
                'Rincian item belum tersedia.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            const Divider(height: 18),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              runSpacing: 8,
              children: [
                Text(
                  CurrencyFormatter.formatRupiah(order.totalPrice),
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: AppTheme.primaryMaroon,
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: () => _showReceipt(context, order),
                  icon: const Icon(Icons.receipt_long, size: 18),
                  label: const Text('Detail / struk'),
                ),
              ],
            ),
            if (order.status == 'pending' || order.status == 'processing')
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Wrap(
                  alignment: WrapAlignment.end,
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if (order.status == 'processing')
                      OutlinedButton(
                        onPressed: () =>
                            _confirmStatusChange(context, ref, order),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppTheme.errorColor,
                          side: const BorderSide(color: AppTheme.errorColor),
                        ),
                        child: const Text('Batalkan'),
                      ),
                    ElevatedButton(
                      onPressed: () => _updateStatus(
                        context,
                        ref,
                        order,
                        order.status == 'pending' ? 'processing' : 'completed',
                      ),
                      child: Text(
                        order.status == 'pending'
                            ? 'Proses pesanan'
                            : 'Selesaikan',
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmStatusChange(
    BuildContext context,
    WidgetRef ref,
    OrderModel order,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Batalkan pesanan?'),
        content: const Text(
          'Pesanan yang dibatalkan tidak dapat diproses lagi.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Kembali'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Batalkan'),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      await _updateStatus(context, ref, order, 'cancelled');
    }
  }

  Future<void> _updateStatus(
    BuildContext context,
    WidgetRef ref,
    OrderModel order,
    String nextStatus,
  ) async {
    try {
      await ubahStatusOrder(ref, order, nextStatus);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Status pesanan: ${_statusLabel(nextStatus)}')),
      );
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal memperbarui status: $error'),
          backgroundColor: AppTheme.errorColor,
        ),
      );
    }
  }

  void _showReceipt(BuildContext context, OrderModel order) {
    final receiptOrder = <String, dynamic>{
      'id': order.id,
      'customer_name': order.customerName,
      'customer_phone': order.customerPhone,
      'order_type': order.orderType,
      'delivery_address': order.deliveryAddress,
      'total_items': order.items.fold<int>(0, (sum, item) => sum + item.qty),
      'total_price': order.totalPrice,
      'status': order.status,
      'created_at': order.createdAt?.toIso8601String(),
    };
    final receiptItems = order.items
        .map(
          (item) => <String, dynamic>{
            'menu_name': item.menuName,
            'quantity': item.qty,
            'price': item.price,
            'subtotal': item.subtotal,
            'customization': item.note,
          },
        )
        .toList();

    showDialog<void>(
      context: context,
      builder: (_) =>
          DigitalReceiptDialog(order: receiptOrder, items: receiptItems),
    );
  }
}

class _PendingOrdersBanner extends StatelessWidget {
  const _PendingOrdersBanner({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(12, 12, 12, 0),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppTheme.primaryMaroon.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.notifications_active_outlined,
            color: AppTheme.primaryMaroon,
          ),
          const SizedBox(width: 10),
          const Expanded(child: Text('Pesanan menunggu diproses')),
          Badge(
            label: Text('$count'),
            isLabelVisible: true,
            child: const Icon(Icons.receipt_long),
          ),
        ],
      ),
    );
  }
}

class _OrderListMessage extends StatelessWidget {
  const _OrderListMessage({
    required this.icon,
    required this.message,
    required this.action,
    required this.actionLabel,
  });

  final IconData icon;
  final String message;
  final VoidCallback action;
  final String actionLabel;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48, color: Theme.of(context).colorScheme.outline),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 14),
            OutlinedButton(onPressed: action, child: Text(actionLabel)),
          ],
        ),
      ),
    );
  }
}

String _statusLabel(String status) {
  switch (status) {
    case 'pending':
      return 'Menunggu';
    case 'processing':
      return 'Diproses';
    case 'completed':
      return 'Selesai';
    case 'cancelled':
      return 'Dibatalkan';
    default:
      return status;
  }
}

String _orderTypeLabel(String orderType) {
  switch (orderType) {
    case 'dine_in':
      return 'Makan di tempat';
    case 'take_away':
      return 'Bawa pulang';
    case 'delivery':
      return 'Pengantaran';
    default:
      return orderType;
  }
}

String _shortId(String id) => id.length > 8 ? id.substring(0, 8) : id;

String _formatDate(DateTime date) {
  final localDate = date.toLocal();
  final day = localDate.day.toString().padLeft(2, '0');
  final month = localDate.month.toString().padLeft(2, '0');
  final hour = localDate.hour.toString().padLeft(2, '0');
  final minute = localDate.minute.toString().padLeft(2, '0');
  return '$day/$month/${localDate.year} $hour:$minute';
}
