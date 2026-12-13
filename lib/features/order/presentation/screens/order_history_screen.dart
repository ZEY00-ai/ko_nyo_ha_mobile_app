import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ko_nyo_ha_mobile_app/core/utils/currency_formatter.dart';

import '../providers/order_provider.dart';
import '../widgets/digital_receipt_dialog.dart';

class OrderHistoryScreen extends ConsumerStatefulWidget {
  const OrderHistoryScreen({super.key});

  @override
  ConsumerState<OrderHistoryScreen> createState() => _OrderHistoryScreenState();
}

class _OrderHistoryScreenState extends ConsumerState<OrderHistoryScreen> {
  final TextEditingController _searchController = TextEditingController();

  List<Map<String, dynamic>> _orders = [];
  List<Map<String, dynamic>> _orderItems = [];
  bool _isLoading = true;
  String? _errorMessage;
  String _searchQuery = '';
  String? _selectedStatus;
  DateTimeRange? _selectedDateRange;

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
      ref.invalidate(ordersProvider);
      final orderModels = await ref.read(ordersProvider.future);
      final orders = orderModels.map((order) {
        return <String, dynamic>{
          'id': order.id,
          'customer_name': order.customerName,
          'customer_phone': order.customerPhone,
          'order_type': order.orderType,
          'delivery_address': order.deliveryAddress,
          'total_items': order.items.fold<int>(
            0,
            (total, item) => total + item.qty,
          ),
          'total_price': order.totalPrice,
          'status': order.status,
          'created_at': order.createdAt?.toIso8601String(),
        };
      }).toList();
      final items = <Map<String, dynamic>>[
        for (final order in orderModels)
          for (final item in order.items)
            {
              'order_id': order.id,
              'menu_name': item.menuName,
              'quantity': item.qty,
              'price': item.price,
              'subtotal': item.subtotal,
              'customization': item.note,
            },
      ];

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
    return _orders.where((order) {
      final matchesSearch =
          query.isEmpty ||
          '${order['id'] ?? ''}'.toLowerCase().contains(query) ||
          '${order['customer_name'] ?? ''}'.toLowerCase().contains(query) ||
          '${order['customer_phone'] ?? ''}'.toLowerCase().contains(query);
      final matchesStatus =
          _selectedStatus == null ||
          '${order['status'] ?? ''}'.toLowerCase() ==
              _selectedStatus!.toLowerCase();
      final orderDate = DateTime.tryParse('${order['created_at'] ?? ''}');
      final range = _selectedDateRange;
      final matchesDate =
          range == null ||
          (orderDate != null &&
              !orderDate.isBefore(
                DateTime(range.start.year, range.start.month, range.start.day),
              ) &&
              !orderDate.isAfter(
                DateTime(
                  range.end.year,
                  range.end.month,
                  range.end.day,
                  23,
                  59,
                  59,
                  999,
                ),
              ));
      return matchesSearch && matchesStatus && matchesDate;
    }).toList();
  }

  Future<void> _selectDateRange() async {
    final today = DateTime.now();
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: DateTime(today.year + 10),
      initialDateRange: _selectedDateRange,
      helpText: 'Pilih rentang tanggal transaksi',
      cancelText: 'Batal',
      confirmText: 'Terapkan',
      saveText: 'Terapkan',
    );
    if (range != null && mounted) {
      setState(() => _selectedDateRange = range);
    }
  }

  String get _dateRangeLabel {
    final range = _selectedDateRange;
    if (range == null) return 'Semua tanggal';
    return '${_formatShortDate(range.start)} - ${_formatShortDate(range.end)}';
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
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: Wrap(
              spacing: 10,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                SizedBox(
                  width: 190,
                  child: DropdownButtonFormField<String?>(
                    initialValue: _selectedStatus,
                    decoration: const InputDecoration(
                      labelText: 'Status',
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      border: OutlineInputBorder(),
                    ),
                    items: [
                      const DropdownMenuItem<String?>(
                        value: null,
                        child: Text('Semua status'),
                      ),
                      ..._statusOptions.map(
                        (status) => DropdownMenuItem<String?>(
                          value: status,
                          child: Text(_statusLabel(status)),
                        ),
                      ),
                    ],
                    onChanged: (status) =>
                        setState(() => _selectedStatus = status),
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: _selectDateRange,
                  icon: const Icon(Icons.date_range),
                  label: Text(_dateRangeLabel),
                ),
                if (_selectedStatus != null || _selectedDateRange != null)
                  TextButton(
                    onPressed: () => setState(() {
                      _selectedStatus = null;
                      _selectedDateRange = null;
                    }),
                    child: const Text('Hapus filter'),
                  ),
              ],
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
        message: _orders.isEmpty ? 'Belum ada transaksi.' : 'Tidak ditemukan transaksi yang cocok dengan pencarian atau filter.',
        actionLabel: _orders.isEmpty ? 'Muat ulang' : null,
        onAction: _orders.isEmpty ? _loadHistory : null,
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
    final rawTotal = order['total_price'];
    final total = rawTotal is num ? rawTotal : num.tryParse('$rawTotal') ?? 0;
    final createdAt = _formatDate(order['created_at']);
    final status = '${order['status'] ?? 'unknown'}';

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
                  Chip(
                    avatar: Icon(_statusIcon(status), size: 16),
                    label: Text(_statusLabel(status)),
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
                    CurrencyFormatter.formatRupiah(total),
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

String _shortId(String id) => id.length > 8 ? id.substring(0, 8) : id;

String _formatDate(dynamic value) {
  final date = DateTime.tryParse('$value')?.toLocal();
  if (date == null) return '-';
  return '${_twoDigits(date.day)}/${_twoDigits(date.month)}/${date.year} '
      '${_twoDigits(date.hour)}:${_twoDigits(date.minute)}';
}

String _twoDigits(int value) => value.toString().padLeft(2, '0');

const _statusOptions = ['pending', 'processing', 'completed', 'cancelled'];

String _statusLabel(String status) {
  switch (status.toLowerCase()) {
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
  switch (status.toLowerCase()) {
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

String _formatShortDate(DateTime date) =>
    '${_twoDigits(date.day)}/${_twoDigits(date.month)}/${date.year}';
