import 'package:flutter/material.dart';
import 'package:ko_nyo_ha_mobile_app/core/theme/app_theme.dart';
import 'package:ko_nyo_ha_mobile_app/shared/widgets/loading_widget.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../widgets/owner/dashboard_common.dart';
import '../widgets/owner/dashboard_header.dart';
import '../widgets/owner/hourly_sales_chart.dart';
import '../widgets/owner/kpi_section.dart';
import '../widgets/owner/top_menu_section.dart';
import 'owner_notification_screen.dart';

/// Dashboard Omset Owner. Membaca tabel orders, order_items, dan menus.
class OwnerDashboardScreen extends StatefulWidget {
  /// Nama owner untuk sapaan. Kalau kosong, diambil dari akun yang login.
  final String? ownerName;
  final VoidCallback? onOpenManageMenu;
  final VoidCallback? onNotificationTap;

  const OwnerDashboardScreen({
    super.key,
    this.ownerName,
    this.onOpenManageMenu,
    this.onNotificationTap,
  });

  @override
  State<OwnerDashboardScreen> createState() => _OwnerDashboardScreenState();
}

class _OwnerDashboardScreenState extends State<OwnerDashboardScreen> {
  static const _comparisonLabels = [
    'vs kemarin',
    'vs minggu lalu',
    'vs bulan lalu',
    'vs periode sebelumnya',
  ];

  SupabaseClient get _client => Supabase.instance.client;

  int _tab = 0;
  DateTimeRange? _custom;
  bool _loading = true;

  List<Map<String, dynamic>> _orders = [];
  List<Map<String, dynamic>> _previousOrders = [];
  List<Map<String, dynamic>> _items = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  DateTimeRange _range() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    const day = Duration(days: 1);

    switch (_tab) {
      case 1:
        final monday = today.subtract(Duration(days: today.weekday - 1));
        return DateTimeRange(
          start: monday,
          end: monday.add(const Duration(days: 7)),
        );
      case 2:
        return DateTimeRange(
          start: DateTime(now.year, now.month),
          end: DateTime(now.year, now.month + 1),
        );
      case 3:
        return DateTimeRange(
          start: _custom?.start ?? today,
          end: (_custom?.end ?? today).add(day),
        );
      default:
        return DateTimeRange(start: today, end: today.add(day));
    }
  }

  /// Ambil item pesanan, lalu pasangkan foto menu berdasarkan nama menu.
  Future<List<Map<String, dynamic>>> _fetchItems(List<dynamic> ids) async {
    if (ids.isEmpty) return [];
    final items = await _client
        .from('order_items')
        .select()
        .inFilter('order_id', ids);
    final names = items.map((i) => i['menu_name']).nonNulls.toSet().toList();
    if (names.isEmpty) return items;

    final menus = await _client
        .from('menus')
        .select('name, image_url')
        .inFilter('name', names);
    final images = {for (final m in menus) m['name']: m['image_url']};
    for (final item in items) {
      item['image_url'] = images[item['menu_name']];
    }
    return items;
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final range = _range();
    final previousStart = range.start.subtract(range.duration);

    try {
      final rows = await _client
          .from('orders')
          .select()
          .gte('created_at', previousStart.toUtc().toIso8601String())
          .lt('created_at', range.end.toUtc().toIso8601String());

      // buang yang batal, lalu pisahkan periode ini dan sebelumnya
      final current = <Map<String, dynamic>>[];
      final previous = <Map<String, dynamic>>[];
      for (final order in rows) {
        final status = (order['status'] ?? '').toString().toLowerCase();
        if (const ['dibatalkan', 'batal', 'cancelled'].contains(status))
          continue;
        final date = orderDate(order);
        if (date == null) continue;
        (date.isBefore(range.start) ? previous : current).add(order);
      }

      // kalau item gagal dimuat, dashboard tetap tampil + ada peringatan
      var items = <Map<String, dynamic>>[];
      String? warning;
      try {
        items = await _fetchItems(current.map((o) => o['id']).toList());
      } catch (e) {
        warning = 'order_items: ${_errorText(e)}';
      }

      if (!mounted) return;
      setState(() {
        _orders = current;
        _previousOrders = previous;
        _items = items;
        _loading = false;
      });
      if (warning != null) _snack('Sebagian data gagal dimuat -> $warning');
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      _snack('Gagal memuat orders: ${_errorText(e)}');
    }
  }

  String _errorText(Object e) =>
      e is PostgrestException ? '${e.message} (kode ${e.code})' : e.toString();

  void _snack(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  void _notReady() => _snack('Halaman belum tersedia');

  void _openNotifications() => Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => const OwnerNotificationScreen()),
  );

  Future<void> _selectPeriod(int index) async {
    if (index == 3) {
      final now = DateTime.now();
      final picked = await showDateRangePicker(
        context: context,
        firstDate: DateTime(now.year - 2),
        lastDate: now,
        initialDateRange: _custom,
      );
      if (picked == null || !mounted) return;
      _custom = picked;
    }
    setState(() => _tab = index);
    _load();
  }

  String get _name {
    if (widget.ownerName?.isNotEmpty ?? false) return widget.ownerName!;
    final user = _client.auth.currentUser;
    final meta =
        user?.userMetadata?['name'] ?? user?.userMetadata?['full_name'];
    if (meta != null) return meta.toString();
    final email = user?.email;
    if (email != null && email.contains('@')) return email.split('@').first;
    return 'Owner';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundWhite,
      body: SafeArea(
        child: Stack(
          children: [
            RefreshIndicator(
              color: AppTheme.primaryMaroon,
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
                children: [
                  DashboardBanner(
                    name: _name,
                    onOpenManageMenu: widget.onOpenManageMenu ?? _notReady,
                    onNotificationTap:
                        widget.onNotificationTap ?? _openNotifications,
                  ),
                  const SizedBox(height: 12),
                  PeriodFilter(selected: _tab, onSelected: _selectPeriod),
                  const SizedBox(height: 12),
                  KpiSection(
                    orders: _orders,
                    previousOrders: _previousOrders,
                    periodLabel: periodLabels[_tab],
                    comparisonLabel: _comparisonLabels[_tab],
                  ),
                  const SizedBox(height: 12),
                  HourlySalesChart(orders: _orders),
                  const SizedBox(height: 12),
                  TopMenuSection(items: _items),
                ],
              ),
            ),
            if (_loading) const LoadingWidget(),
          ],
        ),
      ),
    );
  }
}
