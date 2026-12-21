import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:ko_nyo_ha_mobile_app/core/constants/supabase_constants.dart';
import 'package:ko_nyo_ha_mobile_app/core/theme/app_theme.dart';
import 'package:ko_nyo_ha_mobile_app/core/theme/owner_palette.dart';
import 'package:ko_nyo_ha_mobile_app/core/utils/currency_formatter.dart';
import 'package:ko_nyo_ha_mobile_app/core/utils/text_formatter.dart';
import 'package:ko_nyo_ha_mobile_app/features/menu/data/menu_model.dart';
import 'package:ko_nyo_ha_mobile_app/shared/widgets/loading_widget.dart';
import 'package:ko_nyo_ha_mobile_app/shared/widgets/owner_widgets.dart';

/// Halaman Katalog & Menu (Owner).
///
/// Kolom tabel `menus` yang dipakai di layar ini:
/// id, name, category ('makanan' / 'minuman'), jenis (opsional),
/// price, image_url, is_available.
class ManageMenuScreen extends StatefulWidget {
  final void Function(MenuModel menu)? onEditMenu;
  final VoidCallback? onAddMenu;

  // Dua parameter di bawah tidak dipakai lagi; dipertahankan agar
  // pemanggil lama tidak error.
  final void Function(MenuModel menu)? onOpenRecipe;
  final VoidCallback? onNotificationTap;

  const ManageMenuScreen({
    super.key,
    this.onEditMenu,
    this.onOpenRecipe,
    this.onAddMenu,
    this.onNotificationTap,
  });

  @override
  State<ManageMenuScreen> createState() => _ManageMenuScreenState();
}

class _ManageMenuScreenState extends State<ManageMenuScreen> {
  static const Color _maroon = OwnerPalette.deepMaroon;
  static const Color _blush = OwnerPalette.softBlush;
  static const Color _border = AppTheme.borderGrey;
  static const Color _ok = AppTheme.successColor;
  static const Color _bad = AppTheme.errorColor;

  static const _categoryLabels = <String, String>{
    'semua': 'Semua Menu',
    'makanan': 'Makanan',
    'minuman': 'Minuman',
  };
  static const _sortOptions = ['Nama A-Z', 'Harga Tertinggi', 'Harga Terendah'];

  final _searchController = TextEditingController();
  List<MenuModel> _menus = [];
  bool _isLoading = true;
  String _query = '';
  String _selectedCategory = 'semua';
  String _sortBy = _sortOptions.first;

  SupabaseClient get _client => Supabase.instance.client;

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
          .from(SupabaseConstants.menusTable)
          .select()
          .order('name', ascending: true);
      if (!mounted) return;
      setState(() {
        _menus = (res as List)
            .map((e) => MenuModel.fromJson(Map<String, dynamic>.from(e)))
            .toList();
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

  Future<void> _setAvailable(MenuModel menu, bool value) async {
    final i = _menus.indexWhere((m) => m.id == menu.id);
    if (i == -1) return;
    final prev = _menus[i];
    setState(() => _menus[i] = prev.copyWith(isAvailable: value));
    try {
      final res = await _client
          .from(SupabaseConstants.menusTable)
          .update({'is_available': value})
          .eq('id', menu.id!)
          .select();
      if (res.isEmpty) {
        throw 'Tidak ada baris yang berubah (cek policy RLS)';
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _menus[i] = prev);
      _snack('Gagal memperbarui stok: $e');
    }
  }

  // ---------------------------------------------------------------- CRUD
  Future<void> _openForm({MenuModel? menu}) async {
    final result = await showModalBottomSheet<MenuModel>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _MenuFormSheet(menu: menu),
    );
    if (result == null || !mounted) return;

    setState(() => _isLoading = true);
    try {
      if (menu == null) {
        await _client
            .from(SupabaseConstants.menusTable)
            .insert(result.toJson())
            .select();
        if (!mounted) return;
        _snack('Menu berhasil ditambahkan');
      } else {
        final res = await _client
            .from(SupabaseConstants.menusTable)
            .update(result.toJson())
            .eq('id', menu.id!)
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

  Future<void> _deleteMenu(MenuModel menu) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus menu?'),
        content: Text(
          '"${TextFormatter.titleCase(menu.name)}" akan dihapus permanen.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus', style: TextStyle(color: _bad)),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;

    setState(() => _isLoading = true);
    try {
      final res = await _client
          .from(SupabaseConstants.menusTable)
          .delete()
          .eq('id', menu.id!)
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
  /// Kategori dinormalisasi: huruf kecil + tanpa spasi tepi,
  /// sehingga "Makanan", "MAKANAN", dan "makanan" dihitung sama.
  String _catKey(MenuModel m) => m.category.trim().toLowerCase();

  int _countFor(String key) => key == 'semua'
      ? _menus.length
      : _menus.where((m) => _catKey(m) == key).length;

  bool get _hasFilter =>
      _query.trim().isNotEmpty ||
      _selectedCategory != 'semua' ||
      _sortBy != _sortOptions.first;

  void _resetFilter() {
    setState(() {
      _query = '';
      _searchController.clear();
      _selectedCategory = 'semua';
      _sortBy = _sortOptions.first;
    });
  }

  List<MenuModel> get _filtered {
    final q = _query.trim().toLowerCase();
    final list = _menus.where((m) {
      final okCat =
          _selectedCategory == 'semua' || _catKey(m) == _selectedCategory;
      final okQ =
          q.isEmpty ||
          '${m.name} ${m.category} ${m.jenis}'.toLowerCase().contains(q);
      return okCat && okQ;
    }).toList();

    list.sort((a, b) {
      int r;
      if (_sortBy == 'Harga Tertinggi') {
        r = b.price.compareTo(a.price);
      } else if (_sortBy == 'Harga Terendah') {
        r = a.price.compareTo(b.price);
      } else {
        r = a.name.toLowerCase().compareTo(b.name.toLowerCase());
      }
      if (r != 0) return r;
      return a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });
    return list;
  }

  // ---------------------------------------------------------------- build
  @override
  Widget build(BuildContext context) {
    final active = _menus.where((m) => m.isAvailable).length;
    final out = _menus.length - active;
    final items = _filtered;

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
                  _header(),
                  const SizedBox(height: 14),
                  _summary(_menus.length, active, out),
                  const SizedBox(height: 14),
                  _searchBar(),
                  const SizedBox(height: 10),
                  _chips(),
                  const SizedBox(height: 8),
                  _sortRow(),
                  const SizedBox(height: 8),
                  if (!_isLoading && items.isEmpty) _emptyState(),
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
  Widget _header() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Katalog & Menu',
                style: TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w900,
                  color: _maroon,
                ),
              ),
              SizedBox(height: 2),
              Text(
                'Kelola harga dan ketersediaan menu',
                style: TextStyle(fontSize: 11.5, color: AppTheme.textSecondary),
              ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        ElevatedButton.icon(
          onPressed: widget.onAddMenu ?? () => _openForm(),
          icon: const Icon(Icons.add, size: 18),
          label: const Text('Tambah'),
          style: ElevatedButton.styleFrom(
            backgroundColor: _maroon,
            foregroundColor: Colors.white,
            elevation: 0,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            shape: const StadiumBorder(),
            textStyle: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }

  Widget _summary(int total, int active, int out) {
    return OwnerCard(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: IntrinsicHeight(
        child: Row(
          children: [
            Expanded(child: _summaryItem('Total Menu', '$total', _maroon)),
            const VerticalDivider(width: 1, color: _border),
            Expanded(child: _summaryItem('Tersedia', '$active', _ok)),
            const VerticalDivider(width: 1, color: _border),
            Expanded(child: _summaryItem('Habis', '$out', _bad)),
          ],
        ),
      ),
    );
  }

  Widget _summaryItem(String label, String value, Color color) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w900,
            color: color,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(fontSize: 10.5, color: AppTheme.textSecondary),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------- filter
  Widget _searchBar() {
    return TextField(
      controller: _searchController,
      onChanged: (v) => setState(() => _query = v),
      decoration: InputDecoration(
        hintText: 'Cari nama menu...',
        hintStyle: const TextStyle(fontSize: 12, color: Colors.black45),
        prefixIcon: const Icon(Icons.search, size: 19, color: Colors.black45),
        suffixIcon: _query.isEmpty
            ? null
            : IconButton(
                icon: const Icon(Icons.close, size: 18, color: Colors.black45),
                onPressed: () {
                  _searchController.clear();
                  setState(() => _query = '');
                },
              ),
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(vertical: 10),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: _border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: _maroon),
        ),
      ),
    );
  }

  Widget _chips() {
    final keys = _categoryLabels.keys.toList();
    return SizedBox(
      height: 36,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: keys.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          final key = keys[i];
          final sel = _selectedCategory == key;
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => setState(() => _selectedCategory = key),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: sel ? _maroon : Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: sel ? _maroon : _border),
              ),
              child: Row(
                children: [
                  Text(
                    _categoryLabels[key]!,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: sel ? Colors.white : AppTheme.textPrimary,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 1,
                    ),
                    decoration: BoxDecoration(
                      color: sel ? Colors.white.withOpacity(0.22) : _blush,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '${_countFor(key)}',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        color: sel ? Colors.white : _maroon,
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
    return SizedBox(
      height: 36,
      child: Row(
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
                items: _sortOptions
                    .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                    .toList(),
                onChanged: (v) => setState(() => _sortBy = v ?? _sortBy),
              ),
            ],
          ),
          if (_hasFilter)
            TextButton(
              onPressed: _resetFilter,
              style: TextButton.styleFrom(
                foregroundColor: _maroon,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                textStyle: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              child: const Text('Reset Filter'),
            ),
        ],
      ),
    );
  }

  Widget _emptyState() {
    final noMenuAtAll = _menus.isEmpty;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 32),
      child: Column(
        children: [
          const OwnerIconBox(Icons.restaurant_menu, size: 52),
          const SizedBox(height: 12),
          Text(
            noMenuAtAll ? 'Belum ada menu' : 'Menu tidak ditemukan',
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: AppTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            noMenuAtAll
                ? 'Tekan "Tambah" untuk membuat menu pertama.'
                : 'Coba ubah kata kunci atau kategori.',
            style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------- card
  Widget _menuCard(MenuModel m) {
    final available = m.isAvailable;
    final key = _catKey(m);
    final jenis = m.jenis.trim();
    final caption =
        '${key.isEmpty ? 'UMUM' : key.toUpperCase()}'
        '${jenis.isEmpty ? '' : ' • ${jenis.toUpperCase()}'}';

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: OwnerCard(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                MenuThumb(
                  imageUrl: m.imageUrl,
                  category: key,
                  size: 72,
                  dimmed: !available,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        caption,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.4,
                          color: Colors.black45,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        TextFormatter.titleCase(m.name),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        CurrencyFormatter.formatRupiah(m.price),
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                          color: _maroon,
                        ),
                      ),
                      const SizedBox(height: 6),
                      OwnerPill(
                        available ? '• Tersedia' : '• Habis',
                        background: available
                            ? OwnerPalette.successSoft
                            : OwnerPalette.dangerSoft,
                        foreground: available ? _ok : _bad,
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
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _ThemedButton(
                    text: 'Edit Menu & Harga',
                    tonal: true,
                    onPressed: widget.onEditMenu != null
                        ? () => widget.onEditMenu!(m)
                        : () => _openForm(menu: m),
                  ),
                ),
                const SizedBox(width: 6),
                IconButton(
                  tooltip: 'Hapus menu',
                  onPressed: () => _deleteMenu(m),
                  icon: const Icon(Icons.delete_outline, color: _bad),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Form tambah / edit menu (bottom sheet).
class _MenuFormSheet extends StatefulWidget {
  final MenuModel? menu;

  const _MenuFormSheet({this.menu});

  @override
  State<_MenuFormSheet> createState() => _MenuFormSheetState();
}

class _MenuFormSheetState extends State<_MenuFormSheet> {
  static const _categories = <String, String>{
    'makanan': 'Makanan',
    'minuman': 'Minuman',
  };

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
    _name = TextEditingController(text: m?.name ?? '');
    _jenis = TextEditingController(text: m?.jenis ?? '');
    _price = TextEditingController(text: m == null ? '' : '${m.price}');
    _image = TextEditingController(text: m?.imageUrl ?? '');
    final cat = (m?.category ?? '').trim().toLowerCase();
    _category = _categories.containsKey(cat) ? cat : 'makanan';
    _available = m?.isAvailable ?? true;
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
    Navigator.pop(
      context,
      MenuModel(
        id: widget.menu?.id,
        name: _name.text.trim(),
        category: _category,
        jenis: _jenis.text.trim(),
        price: int.parse(_price.text.trim()),
        imageUrl: _image.text.trim().isEmpty ? null : _image.text.trim(),
        isAvailable: _available,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        10,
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
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE5E7EB),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              Text(
                _isEdit ? 'Edit Menu & Harga' : 'Tambah Menu Baru',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: OwnerPalette.deepMaroon,
                ),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _name,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(labelText: 'Nama menu'),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Nama wajib diisi' : null,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: _category,
                decoration: const InputDecoration(labelText: 'Kategori'),
                items: _categories.entries
                    .map(
                      (e) =>
                          DropdownMenuItem(value: e.key, child: Text(e.value)),
                    )
                    .toList(),
                onChanged: (v) => setState(() => _category = v ?? _category),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _jenis,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Jenis (opsional, mis. Makanan Berat)',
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
                activeColor: OwnerPalette.deepMaroon,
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

/// Tombol bertema Owner. `tonal`: latar Soft Blush, teks Deep Maroon.
class _ThemedButton extends StatelessWidget {
  final String text;
  final VoidCallback? onPressed;
  final bool tonal;

  const _ThemedButton({required this.text, this.onPressed, this.tonal = false});

  @override
  Widget build(BuildContext context) {
    final bg = tonal ? OwnerPalette.softBlush : OwnerPalette.deepMaroon;
    final fg = tonal ? OwnerPalette.deepMaroon : Colors.white;

    return SizedBox(
      width: double.infinity,
      height: 44,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: bg,
          foregroundColor: fg,
          disabledBackgroundColor: bg.withOpacity(0.4),
          disabledForegroundColor: fg.withOpacity(0.7),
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
