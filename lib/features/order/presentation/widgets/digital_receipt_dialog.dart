import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:ko_nyo_ha_mobile_app/core/utils/currency_formatter.dart';

class DigitalReceiptDialog extends StatelessWidget {
  const DigitalReceiptDialog({
    required this.order,
    required this.items,
    super.key,
  });

  final Map<String, dynamic> order;
  final List<Map<String, dynamic>> items;

  @override
  Widget build(BuildContext context) {
    final orderId = '${order['id'] ?? '-'}';

    return AlertDialog(
      titlePadding: const EdgeInsets.fromLTRB(24, 22, 16, 8),
      contentPadding: const EdgeInsets.fromLTRB(24, 8, 24, 12),
      title: Row(
        children: [
          Icon(
            Icons.receipt_long,
            color: Theme.of(context).colorScheme.primary,
          ),
          const SizedBox(width: 10),
          const Expanded(child: Text('Struk Pembayaran')),
          IconButton(
            tooltip: 'Tutup',
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.close),
          ),
        ],
      ),
      content: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 460,
          maxHeight: MediaQuery.sizeOf(context).height * 0.65,
        ),
        child: SizedBox(
          width: MediaQuery.sizeOf(context).width * 0.75,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const _ReceiptBrand(),
                const SizedBox(height: 18),
                _TransactionStatusBadge(status: '${order['status'] ?? ''}'),
                const SizedBox(height: 16),
                _ReceiptInfoRow(label: 'Nomor transaksi', value: orderId),
                _ReceiptInfoRow(
                  label: 'Tanggal',
                  value: _formatDate(order['created_at']),
                ),
                _ReceiptInfoRow(
                  label: 'Pelanggan',
                  value: '${order['customer_name'] ?? 'Pelanggan'}',
                ),
                if (_hasValue(order['customer_phone']))
                  _ReceiptInfoRow(
                    label: 'Telepon',
                    value: '${order['customer_phone']}',
                  ),
                _ReceiptInfoRow(
                  label: 'Jenis pesanan',
                  value: _orderTypeLabel(order['order_type']),
                ),
                if (_hasValue(order['payment_method']))
                  _ReceiptInfoRow(
                    label: 'Metode pembayaran',
                    value: _humanize('${order['payment_method']}'),
                  ),
                if (_hasValue(order['cashier_name']) ||
                    _hasValue(order['staff_name']))
                  _ReceiptInfoRow(
                    label: 'Kasir',
                    value: '${order['cashier_name'] ?? order['staff_name']}',
                  ),
                if (_hasValue(order['delivery_address'])) ...[
                  const SizedBox(height: 8),
                  _ReceiptInfoRow(
                    label: 'Alamat pengantaran',
                    value: '${order['delivery_address']}',
                    alignValueTop: true,
                  ),
                ],
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 14),
                  child: Divider(height: 1),
                ),
                Text(
                  'Rincian pesanan',
                  style: Theme.of(context).textTheme.titleSmall
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 10),
                if (items.isEmpty)
                  Text(
                    'Rincian item tidak tersedia untuk transaksi ini.',
                    style: Theme.of(context).textTheme.bodySmall,
                  )
                else
                  ...items.map((item) => _ReceiptItem(item: item)),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Divider(height: 1),
                ),
                _ReceiptInfoRow(
                  label: 'Jumlah item',
                  value: '${order['total_items'] ?? _totalQuantity(items)}',
                ),
                _ReceiptInfoRow(
                  label: 'Total pembayaran',
                  value: CurrencyFormatter.formatRupiah(
                    _asDouble(order['total_price']),
                  ),
                  emphasized: true,
                ),
                if (_hasValue(order['notes'])) ...[
                  const SizedBox(height: 12),
                  _ReceiptInfoRow(
                    label: 'Catatan pesanan',
                    value: '${order['notes']}',
                    alignValueTop: true,
                  ),
                ],
                const SizedBox(height: 18),
                const Divider(height: 1),
                const SizedBox(height: 14),
                Text(
                  'Terima kasih telah berkunjung ke Ko Nyo Ha Cafe!',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        FilledButton.icon(
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(Icons.check),
          label: const Text('Selesai'),
        ),
      ],
    );
  }
}

class _ReceiptBrand extends StatelessWidget {
  const _ReceiptBrand();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        CircleAvatar(
          radius: 25,
          backgroundColor: Theme.of(context).colorScheme.primaryContainer,
          child: Icon(
            Icons.local_cafe_outlined,
            color: Theme.of(context).colorScheme.onPrimaryContainer,
            size: 28,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Ko Nyo Ha Cafe',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.titleLarge
              ?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 2),
        Text(
          'Bukti pembayaran digital',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}

class _TransactionStatusBadge extends StatelessWidget {
  const _TransactionStatusBadge({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme;
    final normalizedStatus = status.toLowerCase();
    final isCancelled = normalizedStatus == 'cancelled';
    final isCompleted = normalizedStatus == 'completed';
    final backgroundColor = isCancelled
        ? color.errorContainer
        : isCompleted
        ? color.primaryContainer
        : color.secondaryContainer;
    final foregroundColor = isCancelled
        ? color.onErrorContainer
        : isCompleted
        ? color.onPrimaryContainer
        : color.onSecondaryContainer;
    final label = switch (normalizedStatus) {
      'completed' => 'PEMBAYARAN LUNAS',
      'processing' => 'PESANAN DIPROSES',
      'pending' => 'MENUNGGU PEMBAYARAN',
      'cancelled' => 'TRANSAKSI DIBATALKAN',
      _ => status.isEmpty ? 'STATUS TIDAK DIKETAHUI' : status.toUpperCase(),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            isCompleted ? Icons.check_circle : Icons.info_outline,
            size: 18,
            color: foregroundColor,
          ),
          const SizedBox(width: 7),
          Flexible(
            child: Text(
              label,
              textAlign: TextAlign.center,
              softWrap: true,
              style: TextStyle(
                color: foregroundColor,
                fontWeight: FontWeight.bold,
                letterSpacing: 0.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ReceiptInfoRow extends StatelessWidget {
  const _ReceiptInfoRow({
    required this.label,
    required this.value,
    this.emphasized = false,
    this.alignValueTop = false,
  });

  final String label;
  final String value;
  final bool emphasized;
  final bool alignValueTop;

  @override
  Widget build(BuildContext context) {
    final valueStyle = emphasized
        ? Theme.of(context).textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.bold,
            color: Theme.of(context).colorScheme.primary,
          )
        : Theme.of(context).textTheme.bodyMedium;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: alignValueTop
            ? CrossAxisAlignment.start
            : CrossAxisAlignment.center,
        children: [
          Expanded(
            flex: 4,
            child: Text(label, style: Theme.of(context).textTheme.bodySmall),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 6,
            child: Text(value, textAlign: TextAlign.right, style: valueStyle),
          ),
        ],
      ),
    );
  }
}

class _ReceiptItem extends StatelessWidget {
  const _ReceiptItem({required this.item});

  final Map<String, dynamic> item;

  @override
  Widget build(BuildContext context) {
    final quantity = _asInt(item['quantity'], fallback: 1);
    final name = _itemName(item);
    final subtotal = _asDouble(
      item['subtotal'] ?? (_asDouble(item['price']) * quantity),
    );
    final customizations = _customizationLines(item['customization']);
    final note = item['note'] ?? item['notes'];

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  '$quantity × $name',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  CurrencyFormatter.formatRupiah(subtotal),
                  textAlign: TextAlign.right,
                  softWrap: true,
                ),
              ),
            ],
          ),
          if (customizations.isNotEmpty) ...[
            const SizedBox(height: 4),
            ...customizations.map(
              (line) => Padding(
                padding: const EdgeInsets.only(left: 12, top: 2),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('• '),
                    Expanded(
                      child: Text(
                        line,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
          if (_hasValue(note)) ...[
            const SizedBox(height: 3),
            Padding(
              padding: const EdgeInsets.only(left: 12),
              child: Text(
                'Catatan: $note',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

String _itemName(Map<String, dynamic> item) {
  final menu = item['menus'];
  if (menu is Map && _hasValue(menu['name'])) return '${menu['name']}';
  return '${item['menu_name'] ?? item['name'] ?? 'Item menu'}';
}

List<String> _customizationLines(dynamic value) {
  if (value == null) return [];

  dynamic decoded = value;
  if (value is String) {
    try {
      decoded = jsonDecode(value);
    } on FormatException {
      final text = value.trim();
      return text.isEmpty ? [] : [text];
    }
  }

  if (decoded is Map) {
    return decoded.entries
        .where(
          (entry) => entry.value != null && '${entry.value}'.trim().isNotEmpty,
        )
        .map((entry) => '${_humanize('${entry.key}')}: ${entry.value}')
        .toList();
  }
  if (decoded is List) {
    return decoded
        .where((entry) => entry != null && '$entry'.trim().isNotEmpty)
        .map((entry) => '$entry')
        .toList();
  }

  final text = '$decoded'.trim();
  return text.isEmpty ? [] : [text];
}

String _orderTypeLabel(dynamic value) {
  switch ('$value'.toLowerCase()) {
    case 'dine_in':
    case 'dine-in':
      return 'Makan di tempat';
    case 'take_away':
    case 'takeaway':
    case 'take-away':
      return 'Bawa pulang';
    case 'delivery':
      return 'Pengantaran';
    case 'null':
    case '':
      return '-';
    default:
      return _humanize('$value');
  }
}

String _humanize(String value) {
  return value
      .replaceAll('_', ' ')
      .replaceAll('-', ' ')
      .split(' ')
      .where((part) => part.isNotEmpty)
      .map((part) => '${part[0].toUpperCase()}${part.substring(1)}')
      .join(' ');
}

bool _hasValue(dynamic value) => value != null && '$value'.trim().isNotEmpty;

int _asInt(dynamic value, {required int fallback}) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse('$value') ?? fallback;
}

double _asDouble(dynamic value) {
  if (value is num) return value.toDouble();
  return double.tryParse('$value') ?? 0;
}

int _totalQuantity(List<Map<String, dynamic>> items) {
  return items.fold(
    0,
    (total, item) => total + _asInt(item['quantity'], fallback: 1),
  );
}

String _formatDate(dynamic value) {
  final date = DateTime.tryParse('$value')?.toLocal();
  if (date == null) return '-';
  return '${_twoDigits(date.day)}/${_twoDigits(date.month)}/${date.year} '
      '${_twoDigits(date.hour)}:${_twoDigits(date.minute)}';
}

String _twoDigits(int value) => value.toString().padLeft(2, '0');
