import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:ko_nyo_ha_mobile_app/core/constants/supabase_constants.dart';
import 'package:ko_nyo_ha_mobile_app/core/theme/app_theme.dart';
import 'package:ko_nyo_ha_mobile_app/core/theme/owner_palette.dart';
import 'package:ko_nyo_ha_mobile_app/core/utils/currency_formatter.dart';
import 'package:ko_nyo_ha_mobile_app/core/utils/text_formatter.dart';
import 'package:ko_nyo_ha_mobile_app/shared/widgets/loading_widget.dart';
import 'package:ko_nyo_ha_mobile_app/shared/widgets/owner_widgets.dart';

/// Dashboard Owner. Header "KoNyoHa / Owner" + Logout ada di OwnerMainScreen,
/// jadi layar ini langsung dimulai dari banner.
///
/// Tabel yang dibaca:
/// - orders      : id, created_at, status, order_type, total_price
/// - order_items : order_id, menu_id, quantity, subtotal (relasi ke menus)
/// - menus       : name, category, image_url, price
class OwnerDashboardScreen extends StatefulWidget {
  /// Nama owner untuk sapaan. Kalau kosong, diambil dari akun yang login.
  final String? ownerName;

  // Dua parameter di bawah tidak dipakai lagi; dipertahankan agar
  // pemanggil lama tidak error.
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

/// Hasil agregasi penjualan per menu.
class _TopMenu {
  final String name;
  final String image;
  final String category;
  int qty = 0;
  int revenue = 0;

  _TopMenu(this.name, this.image, this.category);
}

class _OwnerDashboardScreenState extends State<OwnerDashboardScreen> {
  // ---------------------------------------------------------------- konstanta
  static const Color _maroon = OwnerPalette.deepMaroon;
  static const Color _blush = OwnerPalette.softBlush;
  static const Color _border = AppTheme.borderGrey;

  static const _tabs = ['Hari Ini', 'Minggu Ini', 'Bulan Ini', 'Custom'];
  static const _omsetTitles = [
    'OMSET HARI INI',
    'OMSET MINGGU INI',
    'OMSET BULAN INI',
    'OMSET CUSTOM',
  ];
  static const _prevLabels = [
    'Kemarin',
    'Minggu lalu',
    'Bulan lalu',
    'Periode sebelumnya',
  ];
  static const _months = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];
  static const _monthsShort = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];

  /// Jumlah order_id per query, supaya URL tidak terlalu panjang.
  static const int _idsPerQuery = 80;

  // ---------------------------------------------------------------- state
  SupabaseClient get _client => Supabase.instance.client;

  int _tab = 0;
  int _reqId = 0;
  DateTimeRange? _custom;
  bool _loading = true;

  List<Map<String, dynamic>> _orders = [];
  List<Map<String, dynamic>> _prevOrders = [];
  List<Map<String, dynamic>> _items = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  // ---------------------------------------------------------------- periode
  DateTimeRange _range() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    switch (_tab) {
      case 1:
        final monday = today.subtract(Duration(days: today.weekday - 1));
        return DateTimeRange(
          start: monday,
          end: monday.add(const Duration(days: 7)),
        );
      case 2:
        return DateTimeRange(
          start: DateTime(now.year, now.month, 1),
          end: DateTime(now.year, now.month + 1, 1),
        );
      case 3:
        final c = _custom ?? DateTimeRange(start: today, end: today);
        return DateTimeRange(
          start: c.start,
          end: c.end.add(const Duration(days: 1)),
        );
      default:
        return DateTimeRange(
          start: today,
          end: today.add(const Duration(days: 1)),
        );
    }
  }

  /// Periode pembanding (kemarin / minggu lalu / bulan lalu / sebelumnya).
  DateTimeRange _prevRange(DateTimeRange r) {
    if (_tab == 2) {
      return DateTimeRange(
        start: DateTime(r.start.year, r.start.month - 1, 1),
        end: r.start,
      );
    }
    final span = r.end.difference(r.start);
    return DateTimeRange(start: r.start.subtract(span), end: r.start);
  }

  // ---------------------------------------------------------------- data
  String _pgError(Object e) {
    if (e is PostgrestException) return '${e.message} (kode ${e.code})';
    return e.toString();
  }

  Future<List<Map<String, dynamic>>> _fetchItems(List<dynamic> ids) async {
    final out = <Map<String, dynamic>>[];
    for (var i = 0; i < ids.length; i += _idsPerQuery) {
      final end = i + _idsPerQuery > ids.length ? ids.length : i + _idsPerQuery;
      out.addAll(await _fetchItemsChunk(ids.sublist(i, end)));
    }
    return out;
  }

  /// Ambil item pesanan. Kalau relasi order_items -> menus belum ada di
  /// database, ambil data menu secara terpisah supaya dashboard tetap jalan.
  Future<List<Map<String, dynamic>>> _fetchItemsChunk(List<dynamic> ids) async {
    try {
      final r = await _client
          .from(SupabaseConstants.orderItemsTable)
          .select(
            '*, ${SupabaseConstants.menusTable}(name, category, image_url, price)',
          )
          .inFilter('order_id', ids);
      return List<Map<String, dynamic>>.from(r);
    } on PostgrestException catch (e) {
      // PGRST200/201 = relasi (foreign key) tidak ditemukan -> pakai cara lain
      if (e.code != 'PGRST200' && e.code != 'PGRST201') rethrow;
    }

    final r = await _client
        .from(SupabaseConstants.orderItemsTable)
        .select()
        .inFilter('order_id', ids);
    final items = List<Map<String, dynamic>>.from(r);

    final menuIds = items
        .map((i) => i['menu_id'])
        .where((v) => v != null)
        .toSet()
        .toList();
    if (menuIds.isNotEmpty) {
      final rm = await _client
          .from(SupabaseConstants.menusTable)
          .select('id, name, category, image_url, price')
          .inFilter('id', menuIds);
      final byId = {
        for (final m in List<Map<String, dynamic>>.from(rm))
          m['id'].toString(): m,
      };
      for (final i in items) {
        i['menus'] = byId[i['menu_id']?.toString()];
      }
    }
    return items;
  }

  Future<void> _load() async {
    final reqId = ++_reqId;
    setState(() => _loading = true);

    final r = _range();
    final p = _prevRange(r);

    try {
      final res = await _client
          .from(SupabaseConstants.ordersTable)
          .select('id, created_at, status, order_type, total_price')
          .gte('created_at', p.start.toUtc().toIso8601String())
          .lt('created_at', r.end.toUtc().toIso8601String());
      final all = List<Map<String, dynamic>>.from(res)
          .where((o) => !_isCancelled(o))
          .toList();

      // pisahkan periode ini dan periode pembanding
      final cur = <Map<String, dynamic>>[];
      final prev = <Map<String, dynamic>>[];
      for (final o in all) {
        final t = _created(o);
        if (t == null) continue;
        (t.isBefore(r.start) ? prev : cur).add(o);
      }

      // item pesanan (kalau gagal, dashboard tetap tampil + ada peringatan)
      var items = <Map<String, dynamic>>[];
      String? warning;
      try {
        items = await _fetchItems(cur.map((o) => o['id']).toList());
      } catch (e) {
        warning = 'order_items: ${_pgError(e)}';
      }

      if (!mounted || reqId != _reqId) return;
      setState(() {
        _orders = cur;
        _prevOrders = prev;
        _items = items;
        _loading = false;
      });
      if (warning != null) _snack('Sebagian data gagal dimuat -> $warning');
    } catch (e) {
      if (!mounted || reqId != _reqId) return;
      setState(() => _loading = false);
      _snack('Gagal memuat orders: ${_pgError(e)}');
    }
  }

  Future<void> _pickCustom() async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(now.year - 2),
      lastDate: now,
      initialDateRange: _custom,
    );
    if (picked == null || !mounted) return;
    setState(() {
      _custom = picked;
      _tab = 3;
    });
    _load();
  }

  void _snack(String t) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t)));
  }

  // ---------------------------------------------------------------- helper
  int _int(dynamic v) {
    if (v is int) return v;
    if (v is num) return v.toInt();
    return int.tryParse(v?.toString() ?? '') ?? 0;
  }

  bool _isCancelled(Map<String, dynamic> o) {
    final s = (o['status'] ?? '').toString().toLowerCase();
    return s == 'cancelled' || s == 'dibatalkan' || s == 'batal';
  }

  DateTime? _created(Map<String, dynamic> o) {
    final v = o['created_at'];
    if (v == null) return null;
    return DateTime.tryParse(v.toString())?.toLocal();
  }

  int _countType(String type) =>
      _orders.where((o) => (o['order_type'] ?? '').toString() == type).length;

  String _fmtDate(DateTime d) =>
      '${d.day} ${_monthsShort[d.month - 1]} ${d.year}';

  String get _name {
    if (widget.ownerName != null && widget.ownerName!.isNotEmpty) {
      return widget.ownerName!;
    }
    final u = _client.auth.currentUser;
    final meta = u?.userMetadata?['name'] ?? u?.userMetadata?['full_name'];
    if (meta != null) return meta.toString();
    final email = u?.email;
    if (email != null && email.contains('@')) return email.split('@').first;
    return 'Owner';
  }

  String get _dateLabel {
    final n = DateTime.now();
    return '${n.day} ${_months[n.month - 1]} ${n.year}';
  }

  String _compareText(int revenue, int prevRevenue) {
    if (prevRevenue > 0) {
      return '${_prevLabels[_tab]}: ${CurrencyFormatter.formatRupiah(prevRevenue)}';
    }
    return revenue == 0
        ? 'Menunggu transaksi'
        : '${_prevLabels[_tab]}: belum ada transaksi';
  }

  // ---------------------------------------------------------------- build
  @override
  Widget build(BuildContext context) {
    final revenue = _orders.fold<int>(0, (s, o) => s + _int(o['total_price']));
    final prevRevenue = _prevOrders.fold<int>(
      0,
      (s, o) => s + _int(o['total_price']),
    );
    final count = _orders.length;
    final avg = count == 0 ? 0 : (revenue / count).round();

    return Scaffold(
      backgroundColor: OwnerPalette.warmOffWhite,
      body: SafeArea(
        bottom: false,
        child: Stack(
          children: [
            RefreshIndicator(
              color: _maroon,
              onRefresh: _load,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.fromLTRB(
                  16,
                  6,
                  16,
                  MediaQuery.paddingOf(context).bottom + 24,
                ),
                children: [
                  _banner(),
                  const SizedBox(height: 14),
                  _periodChips(),
                  const SizedBox(height: 14),
                  IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: _metricCard(
                            icon: Icons.account_balance_wallet_outlined,
                            title: _omsetTitles[_tab],
                            value: CurrencyFormatter.formatRupiah(revenue),
                            sub: _compareText(revenue, prevRevenue),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _metricCard(
                            icon: Icons.receipt_long_outlined,
                            title: 'TOTAL TRANSAKSI',
                            value: '$count Pesanan',
                            sub:
                                'Rata-rata ${CurrencyFormatter.formatRupiah(avg)}/order',
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  _serviceCard(),
                  const SizedBox(height: 18),
                  _topMenuSection(),
                ],
              ),
            ),
            if (_loading) const LoadingWidget(),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------- banner & filter
  Widget _banner() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _maroon,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.18),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.circle, size: 7, color: Color(0xFF4ADE80)),
                    SizedBox(width: 6),
                    Text(
                      'TOKO BUKA',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.5,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
              Flexible(
                child: Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: Text(
                    _dateLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 11, color: Colors.white70),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            'Selamat Datang, $_name',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.w900,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Pantau Usaha • KONYOHA Indonesian Culinary',
            style: TextStyle(fontSize: 11.5, color: Colors.white70),
          ),
        ],
      ),
    );
  }

  Widget _periodChips() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 36,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: _tabs.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (_, i) {
              final sel = _tab == i;
              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  if (i == 3) {
                    _pickCustom();
                  } else if (_tab != i) {
                    setState(() => _tab = i);
                    _load();
                  }
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: sel ? _maroon : Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: sel ? _maroon : _border),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (i == 3) ...[
                        Icon(
                          Icons.date_range,
                          size: 14,
                          color: sel ? Colors.white : _maroon,
                        ),
                        const SizedBox(width: 5),
                      ],
                      Text(
                        _tabs[i],
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: sel ? Colors.white : AppTheme.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        if (_tab == 3 && _custom != null)
          Padding(
            padding: const EdgeInsets.only(top: 8, left: 4),
            child: Text(
              '${_fmtDate(_custom!.start)} – ${_fmtDate(_custom!.end)}',
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: AppTheme.textSecondary,
              ),
            ),
          ),
      ],
    );
  }

  // ---------------------------------------------------------------- kartu metrik
  Widget _metricCard({
    required IconData icon,
    required String title,
    required String value,
    required String sub,
  }) {
    return OwnerCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          OwnerIconBox(icon),
          const SizedBox(height: 10),
          Text(
            title,
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.4,
              color: AppTheme.textSecondary,
            ),
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w900,
                color: _maroon,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            sub,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 10.5,
              color: AppTheme.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------- tipe layanan
  Widget _serviceCard() {
    final total = _orders.length;
    return OwnerCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Ringkasan Tipe Layanan',
            style: TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w800,
              color: AppTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 2),
          const Text(
            'Jumlah pesanan berdasarkan tipe layanan',
            style: TextStyle(fontSize: 10.5, color: AppTheme.textSecondary),
          ),
          const SizedBox(height: 14),
          _serviceRow(
            Icons.restaurant_outlined,
            'Dine-In',
            _countType('dine_in'),
            total,
          ),
          const SizedBox(height: 12),
          _serviceRow(
            Icons.takeout_dining_outlined,
            'Take-Away',
            _countType('take_away'),
            total,
          ),
          const SizedBox(height: 12),
          _serviceRow(
            Icons.delivery_dining_outlined,
            'Delivery (>8 item)',
            _countType('delivery'),
            total,
          ),
        ],
      ),
    );
  }

  Widget _serviceRow(IconData icon, String label, int count, int total) {
    return Row(
      children: [
        OwnerIconBox(icon, size: 30),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textPrimary,
                ),
              ),
              const SizedBox(height: 5),
              OwnerBar(value: total == 0 ? 0 : count / total),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Text(
          '$count Pesanan',
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w800,
            color: _maroon,
          ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------- top menu
  List<_TopMenu> _topMenus() {
    final agg = <String, _TopMenu>{};
    for (final it in _items) {
      final key = it['menu_id']?.toString();
      if (key == null || key.isEmpty) continue;

      final Map menu = it['menus'] is Map ? it['menus'] as Map : const {};
      final qty = _int(it['quantity'] ?? 1);
      var sub = _int(it['subtotal']);
      if (sub == 0) sub = qty * _int(menu['price']);

      final entry = agg.putIfAbsent(
        key,
        () => _TopMenu(
          TextFormatter.titleCase((menu['name'] ?? 'Menu').toString()),
          (menu['image_url'] ?? '').toString(),
          (menu['category'] ?? '').toString().trim().toLowerCase(),
        ),
      );
      entry.qty += qty;
      entry.revenue += sub;
    }
    final list = agg.values.toList()
      ..sort((a, b) {
        final c = b.qty.compareTo(a.qty);
        return c != 0 ? c : b.revenue.compareTo(a.revenue);
      });
    return list.take(3).toList();
  }

  Widget _topMenuSection() {
    final top = _topMenus();
    final maxQty = top.isEmpty ? 1 : top.first.qty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Top Menu Terlaris',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w800,
            color: AppTheme.textPrimary,
          ),
        ),
        const SizedBox(height: 10),
        if (top.isEmpty) _emptyTopMenu(),
        for (var i = 0; i < top.length; i++) _topMenuRow(i + 1, top[i], maxQty),
      ],
    );
  }

  Widget _emptyTopMenu() {
    return const OwnerCard(
      padding: EdgeInsets.symmetric(vertical: 26, horizontal: 20),
      child: SizedBox(
        width: double.infinity,
        child: Column(
          children: [
            OwnerIconBox(Icons.local_fire_department_outlined, size: 44),
            SizedBox(height: 12),
            Text(
              'Belum ada menu terlaris',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: AppTheme.textPrimary,
              ),
            ),
            SizedBox(height: 4),
            Text(
              'Peringkat menu akan muncul di sini setelah ada pesanan pada periode ini.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11,
                height: 1.4,
                color: AppTheme.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _topMenuRow(int rank, _TopMenu m, int maxQty) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: OwnerCard(
        padding: const EdgeInsets.all(10),
        child: Row(
          children: [
            Container(
              width: 30,
              height: 30,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: _blush,
                borderRadius: BorderRadius.circular(9),
              ),
              child: Text(
                '#$rank',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                  color: _maroon,
                ),
              ),
            ),
            const SizedBox(width: 10),
            MenuThumb(imageUrl: m.image, category: m.category, size: 48),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    m.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    CurrencyFormatter.formatRupiah(m.revenue),
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  OwnerBar(value: m.qty / maxQty, height: 5),
                ],
              ),
            ),
            const SizedBox(width: 10),
            OwnerPill(
              '${m.qty} terjual',
              background: _blush,
              foreground: _maroon,
            ),
          ],
        ),
      ),
    );
  }
}
