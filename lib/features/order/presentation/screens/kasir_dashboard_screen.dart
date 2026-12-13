import 'package:flutter/material.dart';
import 'package:ko_nyo_ha_mobile_app/core/utils/currency_formatter.dart';
import 'package:ko_nyo_ha_mobile_app/features/order/presentation/providers/order_provider.dart';
import 'package:ko_nyo_ha_mobile_app/features/order/presentation/screens/order_history_screen.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class KasirDashboardScreen extends StatefulWidget {
  const KasirDashboardScreen({super.key});

  @override
  State<KasirDashboardScreen> createState() => _KasirDashboardScreenState();
}

class _KasirDashboardScreenState extends State<KasirDashboardScreen> {
  final Set<String> _updatingOrderIds = {};
  late Stream<List<Map<String, dynamic>>> _ordersStream;
  bool _isSignedOut = false;

  @override
  void initState() {
    super.initState();
    _ordersStream = ordersProvider();
  }

  Future<void> _refreshStream() async {
    setState(() => _ordersStream = ordersProvider());
    await Future<void>.delayed(const Duration(milliseconds: 300));
  }

  Future<void> _updateStatus(
    Map<String, dynamic> order,
    String nextStatus,
  ) async {
    final orderId = order['id'];
    if (orderId == null) {
      _showMessage('Transaksi tidak memiliki ID yang valid.');
      return;
    }

    final currentStatus = '${order['status'] ?? ''}'.toLowerCase();
    final allowedNextStatuses = switch (currentStatus) {
      'pending' => const ['processing'],
      'processing' => const ['completed', 'cancelled'],
      _ => const <String>[],
    };
    if (!allowedNextStatuses.contains(nextStatus)) {
      _showMessage('Perubahan status transaksi tidak diizinkan.');
      return;
    }

    final id = orderId.toString();
    setState(() => _updatingOrderIds.add(id));
    try {
      final updatedOrder = await Supabase.instance.client
          .from('orders')
          .update({'status': nextStatus})
          .eq('id', orderId)
          .eq('status', currentStatus)
          .select('id')
          .maybeSingle();
      if (updatedOrder == null) {
        _showMessage(
          'Status transaksi sudah berubah. Daftar pesanan diperbarui otomatis.',
        );
        return;
      }
      _showMessage('Status transaksi diperbarui: ${_statusLabel(nextStatus)}.');
    } on PostgrestException catch (error) {
      _showMessage('Status gagal diperbarui: ${error.message}');
    } catch (error) {
      _showMessage('Status gagal diperbarui: $error');
    } finally {
      if (mounted) {
        setState(() => _updatingOrderIds.remove(id));
      }
    }
  }

  Future<void> _confirmCancellation(Map<String, dynamic> order) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Batalkan transaksi?'),
        content: const Text(
          'Transaksi yang dibatalkan tidak dapat diproses kembali.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Kembali'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Batalkan transaksi'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      await _updateStatus(order, 'cancelled');
    }
  }

  Future<void> _logout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Keluar dari akun?'),
        content: const Text('Anda akan keluar dari sesi kasir ini.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    try {
      await Supabase.instance.client.auth.signOut();
      if (!mounted) return;
      setState(() => _isSignedOut = true);
      Navigator.of(context).popUntil((route) => route.isFirst);
    } on AuthException catch (error) {
      _showMessage('Gagal keluar: ${error.message}');
    } catch (error) {
      _showMessage('Gagal keluar: $error');
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard Kasir'),
        actions: [
          IconButton(
            tooltip: 'Riwayat transaksi',
            onPressed: _isSignedOut
                ? null
                : () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const OrderHistoryScreen(),
                    ),
                  ),
            icon: const Icon(Icons.receipt_long),
          ),
          IconButton(
            tooltip: 'Keluar',
            onPressed: _isSignedOut ? null : _logout,
            icon: const Icon(Icons.logout),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: _isSignedOut
          ? const Center(
              child: Text('Anda telah keluar. Silakan masuk kembali.'),
            )
          : StreamBuilder<List<Map<String, dynamic>>>(
              stream: _ordersStream,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return _StreamMessage(
                    icon: Icons.cloud_off_outlined,
                    message: 'Pesanan gagal dimuat: ${snapshot.error}',
                    actionLabel: 'Coba lagi',
                    onAction: _refreshStream,
                  );
                }
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                final orders = snapshot.data!;
                final pendingCount = orders
                    .where(
                      (order) =>
                          '${order['status'] ?? ''}'.toLowerCase() == 'pending',
                    )
                    .length;
                return RefreshIndicator(
                  onRefresh: _refreshStream,
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      _PendingSummary(count: pendingCount),
                      const SizedBox(height: 12),
                      if (orders.isEmpty)
                        const Padding(
                          padding: EdgeInsets.only(top: 80),
                          child: Column(
                            children: [
                              Icon(Icons.inbox_outlined, size: 52),
                              SizedBox(height: 12),
                              Text('Belum ada pesanan masuk.'),
                            ],
                          ),
                        )
                      else
                        for (final order in orders)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: _OrderCard(
                              order: order,
                              isUpdating: _updatingOrderIds.contains(
                                order['id']?.toString(),
                              ),
                              onSetProcessing: () =>
                                  _updateStatus(order, 'processing'),
                              onComplete: () =>
                                  _updateStatus(order, 'completed'),
                              onCancel: () => _confirmCancellation(order),
                            ),
                          ),
                    ],
                  ),
                );
              },
            ),
    );
  }
}

class _PendingSummary extends StatelessWidget {
  const _PendingSummary({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Card(
      color: colorScheme.secondaryContainer,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Icon(
              Icons.notifications_active_outlined,
              color: colorScheme.onSecondaryContainer,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Pesanan menunggu',
                style: TextStyle(color: colorScheme.onSecondaryContainer),
              ),
            ),
            Badge(
              label: Text('$count'),
              isLabelVisible: true,
              child: const Icon(Icons.receipt_long),
            ),
          ],
        ),
      ),
    );
  }
}

class _OrderCard extends StatelessWidget {
  const _OrderCard({
    required this.order,
    required this.isUpdating,
    required this.onSetProcessing,
    required this.onComplete,
    required this.onCancel,
  });

  final Map<String, dynamic> order;
  final bool isUpdating;
  final VoidCallback onSetProcessing;
  final VoidCallback onComplete;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final status = '${order['status'] ?? 'unknown'}'.toLowerCase();
    final isDelivery =
        '${order['order_type'] ?? ''}'.toLowerCase() == 'delivery';
    final orderId = '${order['id'] ?? '-'}';
    final totalValue = order['total_price'];
    final total = totalValue is num
        ? totalValue
        : num.tryParse('$totalValue') ?? 0;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    '${order['customer_name'] ?? 'Pelanggan'}',
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w600),
                  ),
                ),
                const SizedBox(width: 8),
                Chip(
                  avatar: Icon(_statusIcon(status), size: 16),
                  label: Text(_statusLabel(status)),
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
            Text(
              'Transaksi #${orderId.length > 8 ? orderId.substring(0, 8) : orderId}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            if (order['customer_phone'] != null)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text('Telepon: ${order['customer_phone']}'),
              ),
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                '${_orderTypeLabel(order['order_type'])} • ${_formatDate(order['created_at'])}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
            if (isDelivery && '${order['delivery_address'] ?? ''}'.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.location_on_outlined, size: 18),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        '${order['delivery_address']}',
                        softWrap: true,
                      ),
                    ),
                  ],
                ),
              ),
            const Divider(height: 24),
            Row(
              children: [
                const Expanded(child: Text('Total')),
                Text(
                  formatRupiah(total),
                  style: Theme.of(context).textTheme.titleSmall
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
              ],
            ),
            if (status == 'pending' || status == 'processing') ...[
              const SizedBox(height: 12),
              Wrap(
                alignment: WrapAlignment.end,
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (status == 'pending')
                    FilledButton.icon(
                      onPressed: isUpdating ? null : onSetProcessing,
                      icon: const Icon(Icons.play_arrow),
                      label: const Text('Proses pesanan'),
                    ),
                  if (status == 'processing') ...[
                    OutlinedButton.icon(
                      onPressed: isUpdating ? null : onCancel,
                      icon: const Icon(Icons.cancel_outlined),
                      label: const Text('Batalkan'),
                    ),
                    FilledButton.icon(
                      onPressed: isUpdating ? null : onComplete,
                      icon: const Icon(Icons.check),
                      label: const Text('Selesaikan'),
                    ),
                  ],
                ],
              ),
              if (isUpdating)
                const Padding(
                  padding: EdgeInsets.only(top: 8),
                  child: LinearProgressIndicator(),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _StreamMessage extends StatelessWidget {
  const _StreamMessage({
    required this.icon,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 16),
              OutlinedButton(onPressed: onAction, child: Text(actionLabel!)),
            ],
          ],
        ),
      ),
    );
  }
}

String _statusLabel(String status) {
  switch (status) {
    case 'pending':
      return 'Menunggu pembayaran';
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

IconData _statusIcon(String status) {
  switch (status) {
    case 'pending':
      return Icons.hourglass_top;
    case 'processing':
      return Icons.autorenew;
    case 'completed':
      return Icons.check_circle;
    case 'cancelled':
      return Icons.cancel;
    default:
      return Icons.help_outline;
  }
}

String _orderTypeLabel(dynamic value) {
  switch ('$value'.toLowerCase()) {
    case 'dine_in':
      return 'Makan di tempat';
    case 'take_away':
      return 'Bawa pulang';
    case 'delivery':
      return 'Pengantaran';
    default:
      return '$value';
  }
}

String _formatDate(dynamic value) {
  final date = DateTime.tryParse('$value')?.toLocal();
  if (date == null) return '-';
  final day = date.day.toString().padLeft(2, '0');
  final month = date.month.toString().padLeft(2, '0');
  final hour = date.hour.toString().padLeft(2, '0');
  final minute = date.minute.toString().padLeft(2, '0');
  return '$day/$month/${date.year} $hour:$minute';
}
