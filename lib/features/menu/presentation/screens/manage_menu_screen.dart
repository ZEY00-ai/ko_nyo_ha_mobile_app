import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

// ====== KOMPONEN TIM (sesuaikan path/nama jika berbeda) ======
import 'package:ko_nyo_ha_mobile_app/core/theme/app_theme.dart';
import 'package:ko_nyo_ha_mobile_app/features/auth/presentation/widgets/logout_button.dart';
import 'package:ko_nyo_ha_mobile_app/shared/widgets/loading_widget.dart'; // LoadingWidget()

/// Halaman Katalog & Menu Resto (Owner).
///
/// Kolom tabel `menus` yang dipakai:
/// id, name, category, jenis, price, image_url, is_available.
/// Kolom opsional (hpp, badge, stock_note) dipakai kalau suatu saat ditambahkan.
class ManageMenuScreen extends StatefulWidget {
  final void Function(Map<String, dynamic> menu)? onEditMenu;
  final void Function(Map<String, dynamic> menu)? onOpenRecipe;
  final VoidCallback? onAddMenu;
  final VoidCallback? onNotificationTap;
  final bool showLogout;

  const ManageMenuScreen({
    super.key,
    this.onEditMenu,
    this.onOpenRecipe,
    this.onAddMenu,
    this.onNotificationTap,
    this.showLogout = true,
  });

  @override
  State<ManageMenuScreen> createState() => _ManageMenuScreenState();
}

class _ManageMenuScreenState extends State<ManageMenuScreen> {
  // Warna utama & status diambil dari AppTheme (core/theme/app_theme.dart)
  static const Color _mintSoft = Color(0xFFEAF7F0);
  static const Color _mintText = AppTheme.successColor;
  static const Color _dangerSoft = Color(0xFFFEE2E2);
  static const Color _dangerText = AppTheme.errorColor;
  static const Color _border = AppTheme.borderGrey;

  final _searchController = TextEditingController();
  List<Map<String, dynamic>> _menus = [];
  bool _isLoading = true;
  String _query = '';
  String _selectedCategory = 'Semua Menu';
  String _sortBy = 'Paling Menguntungkan';

  final _categories = const [
    'Semua Menu',
    'Makanan Berat',
    'Minuman & Kopi',
    'Camilan',
  ];

  static const String _menusTable = 'menus';

  SupabaseClient get _client => Supabase.instance.client;
  Color get _maroon => AppTheme.primaryMaroon;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------------- data
  Future<void> _load() async {
    setState(() => _isLoading = true);
    try {
      final res = await _client
          .from(_menusTable)
          .select()
          .order('name', ascending: true);
      if (!mounted) return;
      setState(() {
        _menus = List<Map<String, dynamic>>.from(res);
        _isLoading = false;
      });
    } on PostgrestException catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      _snack('Gagal memuat menu: ${e.message} (kode ${e.code})');
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      _snack('Gagal memuat data menu: $e');
    }
  }

  Future<void> _setAvailable(Map<String, dynamic> menu, bool value) async {
    final prev = menu['is_available'] == true;
    setState(() => menu['is_available'] = value);
    try {
      final res = await _client
          .from(_menusTable)
          .update({'is_available': value})
          .eq('id', menu['id'])
          .select();
      if (res.isEmpty) {
        throw 'Tidak ada baris yang berubah (cek policy RLS)';
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => menu['is_available'] = prev);
      _snack('Gagal memperbarui stok: $e');
    }
  }

  // ---------------------------------------------------------------- CRUD
  Future<void> _openForm({Map<String, dynamic>? menu}) async {
    final result = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) =>
          _MenuFormSheet(menu: menu, categories: _categories.skip(1).toList()),
    );
    if (result == null || !mounted) return;

    setState(() => _isLoading = true);
    try {
      if (menu == null) {
        await _client.from(_menusTable).insert(result).select();
        if (!mounted) return;
        _snack('Menu berhasil ditambahkan');
      } else {
        final res = await _client
            .from(_menusTable)
            .update(result)
            .eq('id', menu['id'])
            .select();
        if (res.isEmpty) {
          throw 'Tidak ada baris yang berubah (cek policy RLS)';
        }
        if (!mounted) return;
        _snack('Menu berhasil diperbarui');
      }
      await _load();
    } on PostgrestException catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      _snack('Gagal menyimpan: ${e.message} (kode ${e.code})');
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      _snack('Gagal menyimpan menu: $e');
    }
  }

  Future<void> _deleteMenu(Map<String, dynamic> menu) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus menu?'),
        content: Text('"${menu['name']}" akan dihapus permanen.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus', style: TextStyle(color: _dangerText)),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;

    setState(() => _isLoading = true);
    try {
      final res = await _client
          .from(_menusTable)
          .delete()
          .eq('id', menu['id'])
          .select();
      if (res.isEmpty) {
        throw 'Tidak ada baris yang terhapus (cek policy RLS)';
      }
      if (!mounted) return;
      _snack('Menu dihapus');
      await _load();
    } on PostgrestException catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      _snack('Gagal menghapus: ${e.message} (kode ${e.code})');
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      _snack('Gagal menghapus menu: $e');
    }
  }

  void _snack(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  // ---------------------------------------------------------------- helper
  int _int(dynamic v) {
    if (v is int) return v;
    if (v is num) return v.toInt();
    return int.tryParse(v?.toString() ?? '') ?? 0;
  }

  // Format Rupiah lokal: 15000 -> "Rp 15.000"
  String _rupiah(int amount) {
    final digits = amount.abs().toString();
    final buf = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) buf.write('.');
      buf.write(digits[i]);
    }
    return '${amount < 0 ? '-' : ''}Rp ${buf.toString()}';
  }

  int _hpp(Map<String, dynamic> m) {
    final real = _int(m['hpp']);
    return real > 0 ? real : (_int(m['price']) * 0.42).round();
  }

  double _margin(Map<String, dynamic> m) {
    final p = _int(m['price']);
    if (p <= 0) return 0;
    return (p - _hpp(m)) / p * 100;
  }

  List<Map<String, dynamic>> get _filtered {
    final q = _query.trim().toLowerCase();
    final list = _menus.where((m) {
      final okCat =
          _selectedCategory == 'Semua Menu' ||
          m['category'] == _selectedCategory;
      final okQ =
          q.isEmpty ||
          '${m['name']} ${m['category']} ${m['jenis']}'.toLowerCase().contains(
            q,
          );
      return okCat && okQ;
    }).toList();

    list.sort((a, b) {
      int r;
      if (_sortBy == 'Harga Tertinggi') {
        r = _int(b['price']).compareTo(_int(a['price']));
      } else if (_sortBy == 'Harga Terendah') {
        r = _int(a['price']).compareTo(_int(b['price']));
      } else {
        r = _margin(b).compareTo(_margin(a));
      }
      if (r != 0) return r;
      return '${a['name']}'.toLowerCase().compareTo(
        '${b['name']}'.toLowerCase(),
      );
    });
    return list;
  }

  // ---------------------------------------------------------------- build
  @override
  Widget build(BuildContext context) {
    final active = _menus.where((m) => m['is_available'] == true).length;
    final out = _menus.length - active;
    final avg = _menus.isEmpty
        ? 0.0
        : _menus.map(_margin).reduce((a, b) => a + b) / _menus.length;

    final items = _filtered;

    return Scaffold(
      backgroundColor: AppTheme.backgroundWhite,
      body: SafeArea(
        child: Stack(
          children: [
            RefreshIndicator(
              color: _maroon,
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
                children: [
                  _title(),
                  const SizedBox(height: 12),
                  _metrics(active, out, avg),
                  const SizedBox(height: 12),
                  _ThemedButton(
                    text: 'Tambah Menu',
                    onPressed: widget.onAddMenu ?? () => _openForm(),
                  ),
                  const SizedBox(height: 12),
                  _searchBar(),
                  const SizedBox(height: 10),
                  _chips(),
                  const SizedBox(height: 10),
                  _sortRow(),
                  const SizedBox(height: 12),
                  if (!_isLoading && items.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 36),
                      child: Center(
                        child: Text(
                          'Belum ada data menu.',
                          style: TextStyle(color: AppTheme.textSecondary),
                        ),
                      ),
                    ),
                  if (items.isNotEmpty) ...[
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Text(
                        '${items.length} Menu',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                    ),
                    for (final m in items) _menuCard(m),
                  ],
                  const SizedBox(height: 4),
                  _tipsCard(),
                ],
              ),
            ),
            if (_isLoading) const LoadingWidget(),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------- header
  Widget _title() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Katalog & Menu',
              style: TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.w900,
                color: _maroon,
              ),
            ),
            if (widget.showLogout) LogoutButton(color: _maroon),
          ],
        ),
        const SizedBox(height: 4),
        // const Text(
        //   'Kelola harga jual, ketersediaan kasir, dan kalkulasi HPP resep KONYOHA Cabang 01.',
        //   style: TextStyle(
        //     fontSize: 11.5,
        //     color: AppTheme.textSecondary,
        //     height: 1.35,
        //   ),
        // ),
      ],
    );
  }

  Widget _metrics(int active, int out, double avg) {
    return Row(
      children: [
        Expanded(
          child: _metricCard(
            Icons.check_circle_outline,
            'AKTIF',
            '$active',
            'Siap Dipesan',
            _mintText,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _metricCard(
            Icons.error_outline,
            'HABIS',
            '$out',
            out == 0 ? 'Semua Tersedia' : 'Tidak Tersedia',
            _dangerText,
          ),
        ),
        // const SizedBox(width: 8),
        // Expanded(
        //   // child: _metricCard(
        //   //   Icons.trending_up,
        //   //   'AVG MARGIN',
        //   //   '${avg.toStringAsFixed(1)}%',
        //   //   'Target > 50%',
        //   //   _maroon,
        //   // ),
        // ),
      ],
    );
  }

  Widget _metricCard(
    IconData icon,
    String title,
    String value,
    String sub,
    Color accent,
  ) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: _box(radius: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 12, color: accent),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w800,
                    color: accent,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          Text(
            value,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w900,
              color: accent,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            sub,
            style: const TextStyle(fontSize: 10, color: AppTheme.textSecondary),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------- filter
  Widget _searchBar() {
    return TextField(
      controller: _searchController,
      onChanged: (v) => setState(() => _query = v),
      decoration: InputDecoration(
        hintText: 'Cari nama menu, kategori, atau jenis...',
        hintStyle: const TextStyle(fontSize: 12, color: Colors.black45),
        prefixIcon: const Icon(Icons.search, size: 19, color: Colors.black45),
        suffixIcon: const Icon(Icons.tune, size: 18, color: Colors.black45),
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(vertical: 10),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: _border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: _maroon),
        ),
      ),
    );
  }

  Widget _chips() {
    return SizedBox(
      height: 34,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _categories.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          final c = _categories[i];
          final sel = _selectedCategory == c;
          final count = c == 'Semua Menu'
              ? _menus.length
              : _menus.where((m) => m['category'] == c).length;
          return InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: () => setState(() => _selectedCategory = c),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: sel ? _maroon : Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: sel ? _maroon : _border),
              ),
              child: Row(
                children: [
                  Text(
                    c,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: sel ? Colors.white : AppTheme.textPrimary,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 5.5,
                      vertical: 1,
                    ),
                    decoration: BoxDecoration(
                      color: sel
                          ? Colors.white.withOpacity(0.2)
                          : const Color(0xFFF3F4F6),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '$count',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: sel ? Colors.white : AppTheme.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _sortRow() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            const Icon(Icons.sort, size: 15, color: AppTheme.textSecondary),
            const SizedBox(width: 4),
            const Text(
              'Urutan: ',
              style: TextStyle(fontSize: 11.5, color: AppTheme.textSecondary),
            ),
            DropdownButton<String>(
              value: _sortBy,
              isDense: true,
              underline: const SizedBox.shrink(),
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
                color: AppTheme.textPrimary,
              ),
              items: const [
                'Paling Menguntungkan',
                'Harga Tertinggi',
                'Harga Terendah',
              ].map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
              onChanged: (v) => setState(() => _sortBy = v ?? _sortBy),
            ),
          ],
        ),
        InkWell(
          onTap: () => setState(() {
            _query = '';
            _searchController.clear();
            _selectedCategory = 'Semua Menu';
            _sortBy = 'Paling Menguntungkan';
          }),
          child: Row(
            children: [
              Text(
                'Ubah Filter',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: _maroon,
                ),
              ),
              Icon(Icons.keyboard_arrow_down, size: 16, color: _maroon),
            ],
          ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------- card
  Widget _menuCard(Map<String, dynamic> m) {
    final available = m['is_available'] == true;
    final name = (m['name'] ?? 'Menu').toString();
    final category = (m['category'] ?? 'Umum').toString();
    final sku = (m['jenis'] ?? '').toString().toUpperCase();
    final badge = (m['badge'] ?? '').toString();
    final note = (m['stock_note'] ?? '').toString();
    final image = (m['image_url'] ?? '').toString();
    final price = _int(m['price']);
    final hpp = _hpp(m);
    final profit = price - hpp;
    final margin = _margin(m);

    final badgeText = !available ? 'HABIS' : badge;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: _box(radius: 16),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Stack(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: image.isNotEmpty
                        ? Image.network(
                            image,
                            width: 68,
                            height: 68,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => _thumb(),
                          )
                        : _thumb(),
                  ),
                  if (badgeText.isNotEmpty)
                    Positioned(
                      top: 4,
                      left: 4,
                      child: _pill(
                        badgeText,
                        available
                            ? Colors.black.withOpacity(0.75)
                            : _dangerText,
                        Colors.white,
                        size: 8.5,
                      ),
                    ),
                ],
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      sku.isEmpty
                          ? category.toUpperCase()
                          : '${category.toUpperCase()} • $sku',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w700,
                        color: Colors.black45,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      name,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Row(
                      children: [
                        _pill(
                          available ? '• Kasir Aktif' : '• Bahan Habis',
                          available ? _mintSoft : _dangerSoft,
                          available ? _mintText : _dangerText,
                          size: 9.5,
                        ),
                        if (note.isNotEmpty) ...[
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              note,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 10,
                                color: AppTheme.textSecondary,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              Transform.scale(
                scale: 0.85,
                child: Switch(
                  value: available,
                  activeColor: Colors.white,
                  activeTrackColor: _maroon,
                  onChanged: (v) => _setAvailable(m, v),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
            decoration: BoxDecoration(
              color: const Color(0xFFF8F9FA),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _stat(
                  'Harga Jual Kasir',
                  _rupiah(price),
                  big: true,
                  color: _maroon,
                ),
                _stat('Modal HPP / Porsi', _rupiah(hpp)),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    _pill(
                      '+${margin.toStringAsFixed(1)}%',
                      _mintSoft,
                      _mintText,
                      size: 10,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Laba ${_rupiah(profit)}',
                      style: const TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w600,
                        color: _mintText,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _ThemedButton(
                  text: 'Edit Menu & Harga',
                  onPressed: widget.onEditMenu != null
                      ? () => widget.onEditMenu!(m)
                      : () => _openForm(menu: m),
                ),
              ),
              // const SizedBox(width: 8),
              // Expanded(
              //   child: available
              //       ? _ThemedButton(
              //           text: 'Resep & HPP',
              //           onPressed: widget.onOpenRecipe == null
              //               ? null
              //               : () => widget.onOpenRecipe!(m),
              //         )
              //       : _ThemedButton(
              //           text: 'Restock',
              //           onPressed: () => _setAvailable(m, true),
              //         ),
              // ),
              const SizedBox(width: 4),
              IconButton(
                tooltip: 'Hapus menu',
                onPressed: () => _deleteMenu(m),
                icon: const Icon(Icons.delete_outline, color: _dangerText),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _stat(String label, String value, {bool big = false, Color? color}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 9.5, color: AppTheme.textSecondary),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: big ? 14.5 : 13,
            fontWeight: big ? FontWeight.w900 : FontWeight.w800,
            color: color ?? AppTheme.textPrimary,
          ),
        ),
      ],
    );
  }

  Widget _tipsCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _maroon.withOpacity(0.06),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.lightbulb_outline, color: _maroon, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Tips Margin Resto KONYOHA',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: _maroon,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Kategori Minuman biasanya memberi kontribusi margin tertinggi. Gunakan switch di tiap kartu untuk memperbarui status ketersediaan di kasir saat bahan baku menipis.',
                  style: TextStyle(
                    fontSize: 11,
                    color: AppTheme.textSecondary,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------- small UI
  BoxDecoration _box({required double radius}) => BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(color: _border),
  );

  Widget _pill(String text, Color bg, Color fg, {double size = 10}) =>
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(
          text,
          style: TextStyle(
            fontSize: size,
            fontWeight: FontWeight.w800,
            color: fg,
          ),
        ),
      );

  Widget _thumb() => Container(
    width: 68,
    height: 68,
    color: _maroon.withOpacity(0.08),
    child: Icon(Icons.restaurant, color: _maroon),
  );
}

/// Form tambah / edit menu (bottom sheet).
class _MenuFormSheet extends StatefulWidget {
  final Map<String, dynamic>? menu;
  final List<String> categories;

  const _MenuFormSheet({this.menu, required this.categories});

  @override
  State<_MenuFormSheet> createState() => _MenuFormSheetState();
}

class _MenuFormSheetState extends State<_MenuFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _jenis;
  late final TextEditingController _price;
  late final TextEditingController _image;
  late String _category;
  late bool _available;

  bool get _isEdit => widget.menu != null;

  @override
  void initState() {
    super.initState();
    final m = widget.menu;
    _name = TextEditingController(text: m?['name']?.toString() ?? '');
    _jenis = TextEditingController(text: m?['jenis']?.toString() ?? '');
    final p = m?['price'];
    _price = TextEditingController(
      text: p == null ? '' : (p is num ? p.toInt().toString() : '$p'),
    );
    _image = TextEditingController(text: m?['image_url']?.toString() ?? '');
    final cat = m?['category']?.toString();
    _category = widget.categories.contains(cat)
        ? cat!
        : widget.categories.first;
    _available = m == null ? true : m['is_available'] == true;
  }

  @override
  void dispose() {
    _name.dispose();
    _jenis.dispose();
    _price.dispose();
    _image.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.pop(context, {
      'name': _name.text.trim(),
      'category': _category,
      'jenis': _jenis.text.trim(),
      'price': int.parse(_price.text.trim()),
      'image_url': _image.text.trim().isEmpty ? null : _image.text.trim(),
      'is_available': _available,
    });
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        16,
        16,
        MediaQuery.of(context).viewInsets.bottom + 16,
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _isEdit ? 'Edit Menu & Harga' : 'Tambah Menu Baru',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.primaryMaroon,
                ),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _name,
                decoration: const InputDecoration(labelText: 'Nama menu'),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Nama wajib diisi' : null,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: _category,
                decoration: const InputDecoration(labelText: 'Kategori'),
                items: widget.categories
                    .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                    .toList(),
                onChanged: (v) => setState(() => _category = v ?? _category),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _jenis,
                decoration: const InputDecoration(
                  labelText: 'Jenis (mis. Hot / Ice / Nasi)',
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _price,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Harga jual',
                  prefixText: 'Rp ',
                ),
                validator: (v) {
                  final n = int.tryParse((v ?? '').trim());
                  if (n == null || n <= 0) return 'Masukkan harga yang valid';
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _image,
                decoration: const InputDecoration(
                  labelText: 'URL gambar (opsional)',
                ),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Tersedia di kasir'),
                value: _available,
                activeColor: AppTheme.primaryMaroon,
                onChanged: (v) => setState(() => _available = v),
              ),
              const SizedBox(height: 8),
              _ThemedButton(
                text: _isEdit ? 'Simpan Perubahan' : 'Tambah Menu',
                onPressed: _submit,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Tombol dengan warna dari theme (AppTheme.primaryMaroon),
/// sama dengan warna chip kategori yang terpilih.
class _ThemedButton extends StatelessWidget {
  final String text;
  final VoidCallback? onPressed;

  const _ThemedButton({required this.text, this.onPressed});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 44,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppTheme.primaryMaroon,
          foregroundColor: Colors.white,
          disabledBackgroundColor: AppTheme.primaryMaroon.withOpacity(0.4),
          disabledForegroundColor: Colors.white70,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        child: Text(
          text,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}
