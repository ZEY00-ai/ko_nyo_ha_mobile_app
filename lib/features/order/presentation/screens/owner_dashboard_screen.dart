import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

// ====== KOMPONEN TIM (sesuaikan path/nama jika berbeda) ======
import 'package:ko_nyo_ha_mobile_app/core/theme/app_theme.dart';
import 'package:ko_nyo_ha_mobile_app/features/auth/presentation/widgets/logout_button.dart';
import 'package:ko_nyo_ha_mobile_app/shared/widgets/loading_widget.dart'; // LoadingWidget()

/// Dashboard Omset Owner.
///
/// Tabel yang dibaca:
/// - orders      : id, created_at, status, payment_method, total_price
///                 (total juga dicari di total_amount / total / grand_total)
/// - order_items : order_id, menu_id, quantity (atau qty), relasi ke menus
/// - menus       : id, name, price, image_url, is_available
class OwnerDashboardScreen extends StatefulWidget {
  /// Nama owner untuk sapaan. Kalau kosong, diambil dari akun yang login.
  final String? ownerName;
  final VoidCallback? onOpenManageMenu;
  final VoidCallback? onNotificationTap;
  final bool showLogout;

  const OwnerDashboardScreen({
    super.key,
    this.ownerName,
    this.onOpenManageMenu,
    this.onNotificationTap,
    this.showLogout = true,
  });

  @override
  State<OwnerDashboardScreen> createState() => _OwnerDashboardScreenState();
}

class _OwnerDashboardScreenState extends State<OwnerDashboardScreen> {
  static const Color _mintSoft = Color(0xFFEAF7F0);
  static const Color _dangerSoft = Color(0xFFFEE2E2);
  static const Color _orange = Color(0xFFF59E0B);
  static const Color _border = AppTheme.borderGrey;

  static const double _costRatio = 0.42; // estimasi HPP = 42% dari harga jual
  static const int _firstHour = 9;
  static const int _lastHour = 21;

  static const _tabs = ['Hari Ini', 'Minggu Ini', 'Bulan Ini', 'Custom'];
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

  SupabaseClient get _client => Supabase.instance.client;

  int _tab = 0;
  DateTimeRange? _custom;
  bool _loading = true;

  List<Map<String, dynamic>> _orders = [];
  List<Map<String, dynamic>> _prevOrders = [];
  List<Map<String, dynamic>> _items = [];
  List<Map<String, dynamic>> _outMenus = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  // ---------------------------------------------------------------- range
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

  // ---------------------------------------------------------------- data
  String _pgError(Object e) {
    if (e is PostgrestException) return '${e.message} (kode ${e.code})';
    return e.toString();
  }

  /// Ambil item pesanan. Kalau relasi order_items -> menus belum ada di
  /// database, ambil data menu secara terpisah supaya dashboard tetap jalan.
  Future<List<Map<String, dynamic>>> _fetchItems(List<dynamic> ids) async {
    if (ids.isEmpty) return [];
    try {
      final r = await _client
          .from('order_items')
          .select('*, menus(name, image_url, price)')
          .inFilter('order_id', ids);
      return List<Map<String, dynamic>>.from(r);
    } on PostgrestException catch (e) {
      // PGRST200/201 = relasi (foreign key) tidak ditemukan -> pakai cara lain
      if (e.code != 'PGRST200' && e.code != 'PGRST201') rethrow;
    }

    final r = await _client
        .from('order_items')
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
          .from('menus')
          .select('id, name, image_url, price')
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
    setState(() => _loading = true);
    final r = _range();
    final len = r.end.difference(r.start);
    final prevStart = r.start.subtract(len);
    final warnings = <String>[];

    try {
      final res = await _client
          .from('orders')
          .select()
          .gte('created_at', prevStart.toUtc().toIso8601String())
          .lt('created_at', r.end.toUtc().toIso8601String());
      final all = List<Map<String, dynamic>>.from(res)
          .where((o) => !_isCancelled(o))
          .toList();

      final cur = <Map<String, dynamic>>[];
      final prev = <Map<String, dynamic>>[];
      for (final o in all) {
        final t = _created(o);
        if (t == null) continue;
        if (!t.isBefore(r.start)) {
          cur.add(o);
        } else {
          prev.add(o);
        }
      }

      // item pesanan (kalau gagal, dashboard tetap tampil + ada peringatan)
      var items = <Map<String, dynamic>>[];
      try {
        items = await _fetchItems(cur.map((o) => o['id']).toList());
      } catch (e) {
        warnings.add('order_items: ${_pgError(e)}');
      }

      var out = <Map<String, dynamic>>[];
      try {
        final rm = await _client
            .from('menus')
            .select('id, name, image_url, category')
            .eq('is_available', false)
            .limit(5);
        out = List<Map<String, dynamic>>.from(rm);
      } catch (e) {
        warnings.add('menus: ${_pgError(e)}');
      }

      if (!mounted) return;
      setState(() {
        _orders = cur;
        _prevOrders = prev;
        _items = items;
        _outMenus = out;
        _loading = false;
      });
      if (warnings.isNotEmpty) {
        _snack('Sebagian data gagal dimuat -> ${warnings.join(' | ')}');
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      _snack('Gagal memuat orders: ${_pgError(e)}');
    }
  }

  Future<void> _restock(Map<String, dynamic> menu) async {
    try {
      final res = await _client
          .from('menus')
          .update({'is_available': true})
          .eq('id', menu['id'])
          .select();
      if (res.isEmpty) {
        throw 'Tidak ada baris yang berubah (cek policy RLS)';
      }
      if (!mounted) return;
      _snack('${menu['name']} tersedia kembali di kasir');
      await _load();
    } catch (e) {
      if (!mounted) return;
      _snack('Gagal restock: ${_pgError(e)}');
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

  int _total(Map<String, dynamic> o) => _int(
    o['total_price'] ?? o['total_amount'] ?? o['total'] ?? o['grand_total'],
  );

  bool _isCancelled(Map<String, dynamic> o) {
    final s = (o['status'] ?? '').toString().toLowerCase();
    return s == 'dibatalkan' || s == 'batal' || s == 'cancelled';
  }

  DateTime? _created(Map<String, dynamic> o) {
    final v = o['created_at'];
    if (v == null) return null;
    return DateTime.tryParse(v.toString())?.toLocal();
  }

  String _rupiah(int amount) {
    final digits = amount.abs().toString();
    final buf = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) buf.write('.');
      buf.write(digits[i]);
    }
    return '${amount < 0 ? '-' : ''}Rp ${buf.toString()}';
  }

  String _shortRp(num v) {
    if (v >= 1000000) return 'Rp ${(v / 1000000).toStringAsFixed(1)}jt';
    if (v >= 1000) return 'Rp ${(v / 1000).round()}rb';
    return 'Rp ${v.round()}';
  }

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

  String get _shift {
    final h = DateTime.now().hour;
    if (h < 11) return 'PAGI';
    if (h < 15) return 'SIANG';
    if (h < 18) return 'SORE';
    return 'MALAM';
  }

  String get _dateLabel {
    final n = DateTime.now();
    return '${n.day} ${_months[n.month - 1]} ${n.year}';
  }

  String get _vsLabel {
    switch (_tab) {
      case 1:
        return 'vs minggu lalu';
      case 2:
        return 'vs bulan lalu';
      case 3:
        return 'vs periode sebelumnya';
      default:
        return 'vs kemarin';
    }
  }

  // ---------------------------------------------------------------- build
  @override
  Widget build(BuildContext context) {
    final revenue = _orders.fold<int>(0, (s, o) => s + _total(o));
    final prevRevenue = _prevOrders.fold<int>(0, (s, o) => s + _total(o));
    final growth = prevRevenue > 0
        ? (revenue - prevRevenue) / prevRevenue * 100
        : null;
    final count = _orders.length;
    final avg = count == 0 ? 0 : (revenue / count).round();
    final profit = (revenue * (1 - _costRatio)).round();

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
                  _banner(),
                  const SizedBox(height: 12),
                  _tabRow(),
                  const SizedBox(height: 12),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: _statCard(
                          icon: Icons.account_balance_wallet_outlined,
                          title: 'OMSET ${_tabs[_tab].toUpperCase()}',
                          value: _rupiah(revenue),
                          sub: growth == null
                              ? _vsLabel
                              : '$_vsLabel ${_rupiah(prevRevenue)}',
                          badge: growth == null
                              ? null
                              : '${growth >= 0 ? '↗' : '↘'} ${growth.abs().toStringAsFixed(1)}%',
                          badgeGood: (growth ?? 0) >= 0,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _statCard(
                          icon: Icons.receipt_long_outlined,
                          title: 'TOTAL TRANSAKSI',
                          value: '$count Pesanan',
                          sub: 'Rata-rata ${_rupiah(avg)}/order',
                          badge: '$count Struk',
                          neutralBadge: true,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: _statCard(
                          icon: Icons.savings_outlined,
                          title: 'LABA KOTOR EST.',
                          value: _rupiah(profit),
                          sub: 'HPP Bahan: ${_rupiah(revenue - profit)}',
                          badge: 'Margin ${((1 - _costRatio) * 100).round()}%',
                          badgeGood: true,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(child: _paymentCard()),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _hourlyCard(),
                  // const SizedBox(height: 12),
                  // _stockCard(),
                  const SizedBox(height: 12),
                  _topMenuCard(),
                ],
              ),
            ),
            if (_loading) const LoadingWidget(),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------- header
  Widget _banner() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppTheme.primaryMaroon, AppTheme.primaryDarkMaroon],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.18),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  'TOKO BUKA • SHIFT $_shift',
                  style: const TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    _dateLabel,
                    style: const TextStyle(fontSize: 10, color: Colors.white70),
                  ),
                  if (widget.showLogout) ...[
                    const SizedBox(width: 4),
                    const LogoutButton(color: Colors.white),
                  ],
                ],
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            'Selamat Datang, $_name',
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w900,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 2),
          const Text(
            'Pantau Usaha • KONYOHA Indonesian Culinery',
            style: TextStyle(fontSize: 11, color: Colors.white70),
          ),
          const SizedBox(height: 12),
          const Row(
            children: [
              Icon(Icons.verified_outlined, size: 15, color: Colors.white),
              SizedBox(width: 6),
              Text(
                'Performa Kasir & Dapur Optimal',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _tabRow() {
    return SizedBox(
      height: 34,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _tabs.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          final sel = _tab == i;
          return InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: () {
              if (i == 3) {
                _pickCustom();
              } else {
                setState(() => _tab = i);
                _load();
              }
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: sel ? AppTheme.primaryMaroon : Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: sel ? AppTheme.primaryMaroon : _border,
                ),
              ),
              child: Text(
                _tabs[i],
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: sel ? Colors.white : AppTheme.textPrimary,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  // ---------------------------------------------------------------- cards
  BoxDecoration _box({Color? color, Color? border}) => BoxDecoration(
    color: color ?? Colors.white,
    borderRadius: BorderRadius.circular(14),
    border: Border.all(color: border ?? _border),
  );

  Widget _statCard({
    required IconData icon,
    required String title,
    required String value,
    required String sub,
    String? badge,
    bool badgeGood = true,
    bool neutralBadge = false,
  }) {
    final badgeBg = neutralBadge
        ? const Color(0xFFEEF2FF)
        : (badgeGood ? _mintSoft : _dangerSoft);
    final badgeFg = neutralBadge
        ? const Color(0xFF4F46E5)
        : (badgeGood ? AppTheme.successColor : AppTheme.errorColor);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: _box(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  color: AppTheme.primaryMaroon.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(7),
                ),
                child: Icon(icon, size: 15, color: AppTheme.primaryMaroon),
              ),
              if (badge != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: badgeBg,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    badge,
                    style: TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.w800,
                      color: badgeFg,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            title,
            style: const TextStyle(
              fontSize: 9,
              fontWeight: FontWeight.w800,
              color: AppTheme.textSecondary,
            ),
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w900,
                color: AppTheme.primaryMaroon,
              ),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            sub,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 9.5,
              color: AppTheme.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _paymentCard() {
    final total = _orders.length;
    final qris = _orders
        .where(
          (o) => (o['payment_method'] ?? '').toString().toLowerCase().contains(
            'qris',
          ),
        )
        .length;
    final qrisPct = total == 0 ? 0 : (qris / total * 100).round();
    final cashPct = total == 0 ? 0 : 100 - qrisPct;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: _box(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  color: AppTheme.primaryMaroon.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(7),
                ),
                child: const Icon(
                  Icons.qr_code_2,
                  size: 15,
                  color: AppTheme.primaryMaroon,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: const Color(0xFFEEF2FF),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Text(
                  'Non-Tunai Dominan',
                  style: TextStyle(
                    fontSize: 8,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF4F46E5),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const Text(
            'METODE BAYAR',
            style: TextStyle(
              fontSize: 9,
              fontWeight: FontWeight.w800,
              color: AppTheme.textSecondary,
            ),
          ),
          const SizedBox(height: 2),
          Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: 'QRIS $qrisPct%',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                    color: AppTheme.primaryMaroon,
                  ),
                ),
                TextSpan(
                  text: '  •  Tunai $cashPct%',
                  style: const TextStyle(
                    fontSize: 10,
                    color: AppTheme.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: total == 0 ? 0 : qrisPct / 100,
              minHeight: 6,
              backgroundColor: const Color(0xFFE5E7EB),
              color: AppTheme.primaryMaroon,
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------- chart
  Widget _hourlyCard() {
    const n = _lastHour - _firstHour + 1;
    final byHour = List<double>.filled(n, 0);
    for (final o in _orders) {
      final t = _created(o);
      if (t == null || t.hour < _firstHour || t.hour > _lastHour) continue;
      byHour[t.hour - _firstHour] += _total(o).toDouble();
    }
    final maxV = byHour.fold<double>(0, (a, b) => b > a ? b : a);

    // cari puncak pertama & kedua
    final idx = List<int>.generate(n, (i) => i)
      ..sort((a, b) => byHour[b].compareTo(byHour[a]));
    final peak = maxV > 0 ? idx[0] : -1;
    final second = (maxV > 0 && byHour[idx[1]] > 0) ? idx[1] : -1;

    const chartH = 86.0;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: _box(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Tren Penjualan per Jam',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  Text(
                    'Jam operasional 09.00 - 21.00 WIB',
                    style: TextStyle(
                      fontSize: 10,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: _dangerSoft,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  peak >= 0
                      ? '${_firstHour + peak}:00 Sibuk'
                      : 'Belum ada data',
                  style: const TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.errorColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (peak >= 0)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppTheme.primaryMaroon.withOpacity(0.06),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                'Peak pkl ${_firstHour + peak}:00: ${_shortRp(byHour[peak])}'
                '${second >= 0 ? '  •  Puncak ke-2 pkl ${_firstHour + second}:00: ${_shortRp(byHour[second])}' : ''}',
                style: const TextStyle(
                  fontSize: 10,
                  color: AppTheme.textPrimary,
                ),
              ),
            ),
          const SizedBox(height: 10),
          SizedBox(
            height: chartH + 18,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: List.generate(n, (i) {
                final h = maxV == 0
                    ? 4.0
                    : (byHour[i] / maxV * chartH).clamp(4.0, chartH);
                final color = i == peak
                    ? AppTheme.primaryMaroon
                    : (i == second
                          ? _orange
                          : AppTheme.primaryMaroon.withOpacity(0.14));
                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Container(
                          height: h,
                          decoration: BoxDecoration(
                            color: color,
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(4),
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${_firstHour + i}'.padLeft(2, '0'),
                          style: const TextStyle(
                            fontSize: 8,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              _legend(AppTheme.primaryMaroon, 'Siang Ramai'),
              const SizedBox(width: 12),
              _legend(_orange, 'Malam Ramai'),
              const SizedBox(width: 12),
              _legend(AppTheme.primaryMaroon.withOpacity(0.14), 'Normal'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _legend(Color c, String t) => Row(
    children: [
      Container(
        width: 8,
        height: 8,
        decoration: BoxDecoration(
          color: c,
          borderRadius: BorderRadius.circular(2),
        ),
      ),
      const SizedBox(width: 4),
      Text(
        t,
        style: const TextStyle(fontSize: 9, color: AppTheme.textSecondary),
      ),
    ],
  );

  // ---------------------------------------------------------------- stok
  // Widget _stockCard() {
  //   return Container(
  //     padding: const EdgeInsets.all(14),
  //     decoration: _box(
  //       color: const Color(0xFFFFF5F5),
  //       border: const Color(0xFFFAD4D4),
  //     ),
  //     child: Column(
  //       crossAxisAlignment: CrossAxisAlignment.start,
  //       children: [
  //         // Row(
  //         //   children: [
  //         //     const Icon(
  //         //       Icons.warning_amber_rounded,
  //         //       size: 18,
  //         //       color: AppTheme.errorColor,
  //         //     ),
  //         //     // const SizedBox(width: 6),
  //         //     // const Expanded(
  //         //     //   child: Text(
  //         //     //     'Peringatan Stok Kritis Dapur',
  //         //     //     style: TextStyle(
  //         //     //       fontSize: 13.5,
  //         //     //       fontWeight: FontWeight.w800,
  //         //     //       color: AppTheme.errorColor,
  //         //     //     ),
  //         //     //   ),
  //         //     // ),
  //         //     Container(
  //         //       padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
  //         //       decoration: BoxDecoration(
  //         //         color: AppTheme.errorColor,
  //         //         borderRadius: BorderRadius.circular(10),
  //         //       ),
  //         //       child: Text(
  //         //         '${_outMenus.length} Item',
  //         //         style: const TextStyle(
  //         //           fontSize: 9,
  //         //           fontWeight: FontWeight.w800,
  //         //           color: Colors.white,
  //         //         ),
  //         //       ),
  //         //     ),
  //         //   ],
  //         // ),
  //         const SizedBox(height: 10),
  //         if (_outMenus.isEmpty)
  //           const Padding(
  //             padding: EdgeInsets.symmetric(vertical: 8),
  //             child: Text(
  //               'Semua menu tersedia. Stok aman.',
  //               style: TextStyle(fontSize: 11.5, color: AppTheme.textSecondary),
  //             ),
  //           ),
  //         for (final m in _outMenus) _stockRow(m),
  //       ],
  //     ),
  //   );
  // }

  Widget _stockRow(Map<String, dynamic> m) {
    final image = (m['image_url'] ?? '').toString();
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFFAD4D4)),
      ),
      child: Row(
        children: [
          _thumb(image, 38),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  (m['name'] ?? 'Menu').toString(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.textPrimary,
                  ),
                ),
                const Text(
                  'Stok habis di kasir',
                  style: TextStyle(fontSize: 10, color: AppTheme.errorColor),
                ),
              ],
            ),
          ),
          SizedBox(
            height: 30,
            child: ElevatedButton(
              onPressed: () => _restock(m),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryMaroon,
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                textStyle: const TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: const Text('Restock'),
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------- top menu
  Widget _topMenuCard() {
    // agregasi porsi per menu
    final agg = <String, Map<String, dynamic>>{};
    for (final it in _items) {
      final key = (it['menu_id'] ?? it['menus']?['name'] ?? '').toString();
      if (key.isEmpty) continue;
      final qty = _int(it['quantity'] ?? it['qty'] ?? 1);
      final menu = it['menus'] is Map ? it['menus'] as Map : const {};
      final price = _int(menu['price']);
      final e = agg.putIfAbsent(
        key,
        () => {
          'name': menu['name'] ?? 'Menu',
          'image': menu['image_url'] ?? '',
          'qty': 0,
          'revenue': 0,
        },
      );
      e['qty'] = (e['qty'] as int) + qty;
      e['revenue'] = (e['revenue'] as int) + qty * price;
    }
    final list = agg.values.toList()
      ..sort((a, b) => (b['qty'] as int).compareTo(a['qty'] as int));
    final top = list.take(3).toList();
    final maxQty = top.isEmpty ? 1 : (top.first['qty'] as int);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Top Menu Terlaris',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: AppTheme.textPrimary,
              ),
            ),
            Text(
              'Lihat Semua',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: AppTheme.primaryMaroon,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (top.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 24),
            decoration: _box(),
            child: const Center(
              child: Text(
                'Belum ada penjualan pada periode ini.',
                style: TextStyle(fontSize: 11.5, color: AppTheme.textSecondary),
              ),
            ),
          ),
        for (final m in top)
          Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(10),
            decoration: _box(),
            child: Row(
              children: [
                _thumb(m['image'].toString(), 50),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        m['name'].toString(),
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
                        'Kontribusi ${_rupiah(m['revenue'] as int)}',
                        style: const TextStyle(
                          fontSize: 10,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: (m['qty'] as int) / maxQty,
                          minHeight: 5,
                          backgroundColor: const Color(0xFFE5E7EB),
                          color: AppTheme.primaryMaroon,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: _dangerSoft,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '${m['qty']} Porsi',
                    style: const TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.errorColor,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _thumb(String url, double size) {
    final fallback = Container(
      width: size,
      height: size,
      color: AppTheme.primaryMaroon.withOpacity(0.08),
      child: const Icon(
        Icons.restaurant,
        size: 18,
        color: AppTheme.primaryMaroon,
      ),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: url.isEmpty
          ? fallback
          : Image.network(
              url,
              width: size,
              height: size,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => fallback,
            ),
    );
  }
}
