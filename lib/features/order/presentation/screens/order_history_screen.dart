import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../auth/presentation/widgets/logout_button.dart';
import '../widgets/digital_receipt_dialog.dart';

class OrderHistoryScreen extends StatefulWidget {
  const OrderHistoryScreen({super.key});

  @override
  State<OrderHistoryScreen> createState() => _OrderHistoryScreenState();
}

class _OrderHistoryScreenState extends State<OrderHistoryScreen> {
  final SupabaseClient _client = Supabase.instance.client;
  final TextEditingController _searchController = TextEditingController();

  List<Map<String, dynamic>> _orders = [];
  List<Map<String, dynamic>> _orderItems = [];
  bool _isLoading = true;
  String? _errorMessage;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadHistory() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final orderRows = await _client
          .from('orders')
          .select()
          .eq('status', 'completed')
          .order('created_at', ascending: false);
      final orders = orderRows
          .map((row) => Map<String, dynamic>.from(row))
          .toList();

      List<Map<String, dynamic>> items = [];
      final orderIds = orders
          .map((order) => order['id'])
          .where((id) => id != null)
          .toList();
      if (orderIds.isNotEmpty) {
        final itemRows = await _client
            .from('order_items')
            .select('*, menus(name)')
            .inFilter('order_id', orderIds);
        items = itemRows.map((row) => Map<String, dynamic>.from(row)).toList();
      }

      if (!mounted) return;
      setState(() {
        _orders = orders;
        _orderItems = items;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Riwayat transaksi gagal dimuat: $error';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  List<Map<String, dynamic>> get _visibleOrders {
    final query = _searchQuery.trim().toLowerCase();
    if (query.isEmpty) return _orders;

    return _orders.where((order) {
      final id = '${order['id'] ?? ''}'.toLowerCase();
      final customer = '${order['customer_name'] ?? ''}'.toLowerCase();
      return id.contains(query) || customer.contains(query);
    }).toList();
  }

  List<Map<String, dynamic>> _itemsForOrder(Map<String, dynamic> order) {
    return _orderItems
        .where(
          (item) => item['order_id']?.toString() == order['id']?.toString(),
        )
        .toList();
  }

  Future<void> _showReceipt(Map<String, dynamic> order) {
    return showDialog<void>(
      context: context,
      builder: (context) =>
          DigitalReceiptDialog(order: order, items: _itemsForOrder(order)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final visibleOrders = _visibleOrders;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Riwayat Transaksi'),
        actions: [
          IconButton(
            tooltip: 'Muat ulang',
            onPressed: _isLoading ? null : _loadHistory,
            icon: const Icon(Icons.refresh),
          ),
          const LogoutButton(),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              controller: _searchController,
              onChanged: (value) => setState(() => _searchQuery = value),
              decoration: InputDecoration(
                hintText: 'Cari nama pelanggan atau nomor transaksi',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchQuery.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Hapus pencarian',
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _searchQuery = '');
                        },
                        icon: const Icon(Icons.close),
                      ),
                border: const OutlineInputBorder(),
              ),
            ),
          ),
          if (_errorMessage != null && _orders.isNotEmpty)
            MaterialBanner(
              content: Text(_errorMessage!),
              leading: const Icon(Icons.error_outline),
              actions: [
                TextButton(
                  onPressed: _isLoading ? null : _loadHistory,
                  child: const Text('Coba lagi'),
                ),
              ],
            ),
          Expanded(child: _buildHistoryContent(visibleOrders)),
        ],
      ),
    );
  }

  Widget _buildHistoryContent(List<Map<String, dynamic>> visibleOrders) {
    if (_isLoading && _orders.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_errorMessage != null && _orders.isEmpty) {
      return _MessageState(
        icon: Icons.cloud_off_outlined,
        message: _errorMessage!,
        actionLabel: 'Coba lagi',
        onAction: _loadHistory,
      );
    }
    if (visibleOrders.isEmpty) {
      return _MessageState(
        icon: Icons.receipt_long_outlined,
        message: _searchQuery.isEmpty
            ? 'Belum ada transaksi yang selesai.'
            : 'Tidak ditemukan transaksi yang cocok.',
        actionLabel: _searchQuery.isEmpty ? 'Muat ulang' : null,
        onAction: _searchQuery.isEmpty ? _loadHistory : null,
      );
    }

    return RefreshIndicator(
      onRefresh: _loadHistory,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        itemCount: visibleOrders.length,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          final order = visibleOrders[index];
          return _OrderHistoryCard(
            order: order,
            onTap: () => _showReceipt(order),
          );
        },
      ),
    );
  }
}

class _OrderHistoryCard extends StatelessWidget {
  const _OrderHistoryCard({required this.order, required this.onTap});

  final Map<String, dynamic> order;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final id = '${order['id'] ?? '-'}';
    final customerName = '${order['customer_name'] ?? 'Pelanggan'}';
    final total = _asDouble(order['total_price']);
    final createdAt = _formatDate(order['created_at']);

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const CircleAvatar(child: Icon(Icons.receipt_long_outlined)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          customerName,
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'Transaksi #${_shortId(id)}',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  const Chip(
                    avatar: Icon(Icons.check_circle, size: 16),
                    label: Text('Selesai'),
                    visualDensity: VisualDensity.compact,
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  const Icon(Icons.schedule, size: 16),
                  const SizedBox(width: 6),
                  Expanded(child: Text(createdAt)),
                  Text(
                    _formatRupiah(total),
                    style: Theme.of(context).textTheme.titleSmall
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerRight,
                child: Text(
                  'Lihat struk  ›',
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MessageState extends StatelessWidget {
  const _MessageState({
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
            Icon(icon, size: 48, color: Theme.of(context).colorScheme.outline),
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

double _asDouble(dynamic value) {
  if (value is num) return value.toDouble();
  return double.tryParse('$value') ?? 0;
}

String _shortId(String id) => id.length > 8 ? id.substring(0, 8) : id;

String _formatDate(dynamic value) {
  final date = DateTime.tryParse('$value')?.toLocal();
  if (date == null) return '-';
  return '${_twoDigits(date.day)}/${_twoDigits(date.month)}/${date.year} '
      '${_twoDigits(date.hour)}:${_twoDigits(date.minute)}';
}

String _formatRupiah(double value) {
  final amount = value.round().toString();
  final formatted = amount.replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
    (_) => '.',
  );
  return 'Rp $formatted';
}

String _twoDigits(int value) => value.toString().padLeft(2, '0');
