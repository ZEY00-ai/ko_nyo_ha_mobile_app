import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../shared/widgets/loading_widget.dart';
import '../../../auth/presentation/widgets/logout_button.dart';
import '../../data/order_model.dart';
import '../providers/order_provider.dart';
import 'order_history_screen.dart';
import '../../../cart/presentation/providers/cart_provider.dart';
import '../../../menu/presentation/screens/menu_pengunjung_screen.dart';

({String label, IconData icon, Color color}) _statusStyle(String status) {
  return switch (status) {
    'processing' => (
      label: 'Diproses',
      icon: Icons.soup_kitchen_outlined,
      color: AppTheme.primaryMaroon,
    ),
    'delivering' => (
      label: 'Diantar',
      icon: Icons.two_wheeler,
      color: AppTheme.primaryLightMaroon,
    ),
    'completed' => (
      label: 'Selesai',
      icon: Icons.check_circle_outline,
      color: AppTheme.successColor,
    ),
    'cancelled' => (
      label: 'Dibatalkan',
      icon: Icons.cancel_outlined,
      color: AppTheme.errorColor,
    ),
    _ => (
      label: 'Menunggu',
      icon: Icons.schedule,
      color: AppTheme.warningColor,
    ),
  };
}

/// Aksi lanjutan sesuai status dan tipe pesanan. null = tidak ada tombol.
({String status, String label})? _nextAction(OrderModel o) {
  return switch (o.status) {
    'pending' => (status: 'processing', label: 'Proses'),
    'processing' when o.orderType == 'delivery' => (
      status: 'delivering',
      label: 'Diantar',
    ),
    'processing' => (status: 'completed', label: 'Selesai'),
    _ => null,
  };
}

BoxDecoration _cardBox() => BoxDecoration(
  color: AppTheme.surfaceWhite,
  borderRadius: BorderRadius.circular(12),
  border: Border.all(color: AppTheme.borderGrey),
  boxShadow: const [
    BoxShadow(color: Color(0x0F000000), blurRadius: 6, offset: Offset(0, 2)),
  ],
);

/// Ukuran tombol kecil di kartu (lebih ringkas dari default theme).
const _buttonPadding = EdgeInsets.symmetric(horizontal: 14, vertical: 8);
const _buttonText = TextStyle(fontSize: 14, fontWeight: FontWeight.w600);

class KasirDashboardScreen extends ConsumerStatefulWidget {
  const KasirDashboardScreen({super.key});

  @override
  ConsumerState<KasirDashboardScreen> createState() =>
      _KasirDashboardScreenState();
}

class _KasirDashboardScreenState extends ConsumerState<KasirDashboardScreen> {
  static const _filters = [
    ('all', 'Semua'),
    ('pending', 'Menunggu'),
    ('processing', 'Diproses'),
    ('delivering', 'Diantar'),
    ('completed', 'Selesai'),
    ('cancelled', 'Batal'),
  ];

  String _query = '';
  Timer? _refreshTimer;

  @override
  void initState() {
    super.initState();
    // Auto selesai dikerjakan database, timer ini hanya menyegarkan tampilan.
    _refreshTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      final orders = ref.read(ordersProvider).valueOrNull ?? [];
      if (orders.any((o) => o.status == 'delivering')) {
        ref.invalidate(ordersProvider);
      }
    });
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }

  bool _matches(OrderModel o) {
    if (_query.isEmpty) return true;
    final text = [
      o.customerName,
      o.customerPhone ?? '',
      o.orderType,
      ...o.items.map((it) => it.menuName),
    ].join(' ').toLowerCase();
    return text.contains(_query);
  }

  void _snack(String message, {Color? color}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message), backgroundColor: color));
  }

  Future<void> _ubah(String id, String status) async {
    try {
      await ubahStatusOrder(ref, id, status);
      _snack('Status pesanan diubah ke ${_statusStyle(status).label}');
    } catch (e) {
      _snack('Gagal update status: $e', color: AppTheme.errorColor);
    }
  }

  Future<void> _batalkan(OrderModel o) async {
    final yakin = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Batalkan pesanan?'),
        content: Text('Pesanan ${o.customerName} akan dibatalkan.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Tidak'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: TextButton.styleFrom(foregroundColor: AppTheme.errorColor),
            child: const Text('Ya, batalkan'),
          ),
        ],
      ),
    );
    if (yakin == true && mounted) await _ubah(o.id, 'cancelled');
  }

  @override
  Widget build(BuildContext context) {
    final filter = ref.watch(orderStatusFilterProvider);
    final ordersAsync = ref.watch(ordersProvider);
    final allOrders = ordersAsync.valueOrNull ?? [];

    final activeCount = allOrders
        .where(
          (o) =>
              const ['pending', 'processing', 'delivering'].contains(o.status),
        )
        .length;
    final doneTotals = allOrders
        .where((o) => o.status == 'completed')
        .map((o) => o.totalPrice);
    final doneTotal = doneTotals.isEmpty
        ? null
        : doneTotals.reduce((a, b) => a + b);

    return Scaffold(
      appBar: _appBar(),
      floatingActionButton: FloatingActionButton.extended(
        shape: const StadiumBorder(),
        icon: const Icon(Icons.add),
        label: const Text('Order Baru'),
        onPressed: () {
          ref.read(cartProvider.notifier).clearCart();
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const MenuPengunjungScreen()),
          );
        },
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          const maxContentWidth = 1100.0;
          const gap = 12.0;

          // Di layar lebar, konten ditaruh di tengah
          final extra = (constraints.maxWidth - maxContentWidth) / 2;
          final side = extra > 16 ? extra : 16.0;
          final width = constraints.maxWidth - side * 2;

          // HP: 1 kolom, tablet: 2 kolom, desktop: 3 kolom
          final columns = width >= 900
              ? 3
              : width >= 600
              ? 2
              : 1;
          final cardWidth = (width - gap * (columns - 1)) / columns;

          return RefreshIndicator(
            onRefresh: () => ref.refresh(ordersProvider.future),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.fromLTRB(side, 16, side, 96),
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _stat(
                        'Pesanan Aktif',
                        '$activeCount Pesanan',
                        AppTheme.textPrimary,
                      ),
                    ),
                    const SizedBox(width: gap),
                    Expanded(
                      child: _stat(
                        'Total Selesai',
                        doneTotal == null
                            ? 'Rp 0'
                            : CurrencyFormatter.formatRupiah(doneTotal),
                        AppTheme.primaryMaroon,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: gap),
                TextField(
                  onChanged: (v) =>
                      setState(() => _query = v.trim().toLowerCase()),
                  decoration: const InputDecoration(
                    hintText: 'Cari nama pelanggan atau menu...',
                    prefixIcon: Icon(Icons.search, size: 20),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: gap),
                _filterBar(filter),
                const SizedBox(height: gap),
                ...ordersAsync.when(
                  loading: () => const [
                    SizedBox(
                      height: 200,
                      child: LoadingWidget(color: AppTheme.primaryMaroon),
                    ),
                  ],
                  error: (e, _) => [
                    Center(child: Text('Gagal memuat: $e')),
                    TextButton(
                      onPressed: () => ref.invalidate(ordersProvider),
                      child: const Text('Coba lagi'),
                    ),
                  ],
                  data: (data) {
                    final orders = data
                        .where(
                          (o) =>
                              (filter == 'all' || o.status == filter) &&
                              _matches(o),
                        )
                        .toList();
                    if (orders.isEmpty) return [_emptyState()];
                    return [
                      Wrap(
                        spacing: gap,
                        children: [
                          for (final o in orders)
                            SizedBox(width: cardWidth, child: _orderCard(o)),
                        ],
                      ),
                    ];
                  },
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  PreferredSizeWidget _appBar() {
    return AppBar(
      leading: IconButton(
        tooltip: 'Menu kasir',
        icon: const Icon(Icons.menu),
        onPressed: () => _snack('Menu kasir belum tersedia.'),
      ),
      title: const Text('Dashboard Kasir'),
      actions: [
        IconButton(
          tooltip: 'Riwayat',
          visualDensity: VisualDensity.compact,
          icon: const Icon(Icons.history, size: 20),
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const OrderHistoryScreen()),
          ),
        ),
        IconButton(
          tooltip: 'Refresh',
          visualDensity: VisualDensity.compact,
          icon: const Icon(Icons.refresh, size: 20),
          onPressed: () => ref.invalidate(ordersProvider),
        ),
        const LogoutButton(color: AppTheme.pureWhite),
      ],
    );
  }

  Widget _stat(String label, String value, Color valueColor) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: _cardBox(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: AppTheme.textSecondary,
            ),
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: valueColor,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _filterBar(String filter) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final (value, label) in _filters)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: _chip(value, label, filter == value),
            ),
        ],
      ),
    );
  }

  Widget _chip(String value, String label, bool selected) {
    final foreground = selected ? AppTheme.textOnMaroon : AppTheme.textPrimary;
    return Material(
      color: selected ? AppTheme.primaryMaroon : AppTheme.surfaceWhite,
      shape: StadiumBorder(
        side: BorderSide(
          color: selected ? AppTheme.primaryMaroon : AppTheme.borderGrey,
        ),
      ),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: () => ref.read(orderStatusFilterProvider.notifier).state = value,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            children: [
              if (selected) ...[
                Icon(Icons.check, size: 16, color: foreground),
                const SizedBox(width: 4),
              ],
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: foreground,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _badge(String status) {
    final style = _statusStyle(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: style.color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(style.icon, size: 14, color: style.color),
          const SizedBox(width: 4),
          Text(
            style.label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: style.color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _orderCard(OrderModel o) {
    final next = _nextAction(o);
    final typeIcon = o.orderType == 'delivery'
        ? Icons.two_wheeler
        : Icons.restaurant;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: _cardBox(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  o.customerName,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              _badge(o.status),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Icon(typeIcon, size: 15, color: AppTheme.textSecondary),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  '${o.orderType.toUpperCase()}'
                  '${o.customerPhone != null ? ' • ${o.customerPhone}' : ''}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            ],
          ),
          if (o.items.isNotEmpty) ...[
            const Divider(height: 24),
            Text(
              '• ${o.items.map((it) => '${it.qty}x ${it.menuName}').join(', ')}',
            ),
          ],
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Text(
                  CurrencyFormatter.formatRupiah(o.totalPrice),
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.primaryMaroon,
                  ),
                ),
              ),
              OutlinedButton(
                onPressed: () => _showDetail(o),
                style: OutlinedButton.styleFrom(
                  padding: _buttonPadding,
                  textStyle: _buttonText,
                ),
                child: const Text('Detail'),
              ),
              if (next != null) ...[
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: () => _ubah(o.id, next.status),
                  style: ElevatedButton.styleFrom(
                    padding: _buttonPadding,
                    textStyle: _buttonText,
                  ),
                  child: Text(next.label),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  void _showDetail(OrderModel o) {
    final next = _nextAction(o);
    final canCancel = const [
      'pending',
      'processing',
      'delivering',
    ].contains(o.status);

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                o.customerName,
                style: Theme.of(sheetContext).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              Text(
                '${o.orderType.toUpperCase()} • ${_statusStyle(o.status).label}',
              ),
              if (o.customerPhone != null) Text('Telepon: ${o.customerPhone}'),
              if (o.orderType == 'delivery' &&
                  (o.deliveryAddress?.isNotEmpty ?? false))
                Text('Alamat: ${o.deliveryAddress}'),
              const Divider(height: 24),
              for (final it in o.items)
                Text(
                  '• ${it.qty}x ${it.menuName}'
                  '${(it.note?.isNotEmpty ?? false) ? ' (${it.note})' : ''}',
                ),
              const Divider(height: 24),
              Text(
                'Total: ${CurrencyFormatter.formatRupiah(o.totalPrice)}',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.primaryMaroon,
                ),
              ),
              if (o.status == 'delivering') ...[
                const SizedBox(height: 8),
                Text(
                  'Otomatis Selesai sekitar 7 menit setelah diantar.',
                  style: Theme.of(sheetContext).textTheme.bodySmall,
                ),
              ],
              if (next != null) ...[
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () {
                    Navigator.pop(sheetContext);
                    _ubah(o.id, next.status);
                  },
                  child: Text(next.label),
                ),
              ],
              if (canCancel) ...[
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: () {
                    Navigator.pop(sheetContext);
                    _batalkan(o);
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppTheme.errorColor,
                    side: const BorderSide(color: AppTheme.errorColor),
                  ),
                  child: const Text('Batalkan Pesanan'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _emptyState() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: _cardBox(),
      child: const Column(
        children: [
          Icon(Icons.receipt_long, size: 28, color: AppTheme.textSecondary),
          SizedBox(height: 8),
          Text('Belum ada pesanan dengan status ini.'),
        ],
      ),
    );
  }
}
