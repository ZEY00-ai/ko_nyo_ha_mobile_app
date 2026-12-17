import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:ko_nyo_ha_mobile_app/core/constants/app_constants.dart';
import 'package:ko_nyo_ha_mobile_app/core/theme/app_theme.dart';
import 'package:ko_nyo_ha_mobile_app/features/menu/data/menu_model.dart';
import 'package:ko_nyo_ha_mobile_app/features/menu/presentation/providers/menu_provider.dart';
import 'package:ko_nyo_ha_mobile_app/features/menu/presentation/widgets/delete_menu_dialog.dart';
import 'package:ko_nyo_ha_mobile_app/features/menu/presentation/widgets/manage_menu_card.dart';
import 'package:ko_nyo_ha_mobile_app/features/menu/presentation/widgets/menu_form_modal.dart';
import 'package:ko_nyo_ha_mobile_app/shared/widgets/loading_widget.dart';

/// Halaman Katalog & Menu Resto (Owner).
class ManageMenuScreen extends StatefulWidget {
  final void Function(MenuModel menu)? onEditMenu;
  final void Function(MenuModel menu)? onOpenRecipe;
  final VoidCallback? onAddMenu;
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
  final _searchController = TextEditingController();
  String _query = '';
  String _selectedCategory = 'Semua';
  String _sortBy = 'Nama (A-Z)';

  List<String> get _filterCategories => ['Semua', ...AppConstants.categories];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<MenuProvider>().fetchMenus();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String _capitalize(String value) {
    if (value.isEmpty) return value;
    return value[0].toUpperCase() + value.substring(1);
  }

  void _snack(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  List<MenuModel> _getFilteredMenus(List<MenuModel> allMenus) {
    final q = _query.trim().toLowerCase();
    final filtered = allMenus.where((m) {
      final okCat =
          _selectedCategory == 'Semua' ||
          m.category.toLowerCase() == _selectedCategory.toLowerCase();
      final okQuery =
          q.isEmpty ||
          '${m.name} ${m.category} ${m.jenis} ${m.description}'
              .toLowerCase()
              .contains(q);
      return okCat && okQuery;
    }).toList();

    filtered.sort((a, b) {
      if (_sortBy == 'Harga Tertinggi') {
        final cmp = b.price.compareTo(a.price);
        if (cmp != 0) return cmp;
      } else if (_sortBy == 'Harga Terendah') {
        final cmp = a.price.compareTo(b.price);
        if (cmp != 0) return cmp;
      }
      return a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });

    return filtered;
  }

  Future<void> _handleAddOrEdit({MenuModel? menu}) async {
    if (menu == null && widget.onAddMenu != null) {
      widget.onAddMenu!();
      return;
    }
    if (menu != null && widget.onEditMenu != null) {
      widget.onEditMenu!(menu);
      return;
    }

    final result = await MenuFormModal.show(context, menu: menu);
    if (result == null || !mounted) return;

    final provider = context.read<MenuProvider>();
    final ok = menu == null
        ? await provider.addMenu(result)
        : await provider.updateMenu(result);

    if (!mounted) return;
    if (ok) {
      _snack(
        menu == null ? 'Menu berhasil ditambahkan' : 'Menu berhasil diperbarui',
      );
    } else {
      _snack(provider.error ?? 'Gagal menyimpan data menu');
    }
  }

  Future<void> _handleToggleAvailable(MenuModel menu, bool value) async {
    final provider = context.read<MenuProvider>();
    final ok = await provider.updateMenu(menu.copyWith(isAvailable: value));
    if (!mounted) return;
    if (!ok) {
      _snack(provider.error ?? 'Gagal memperbarui status menu');
    }
  }

  Future<void> _handleDelete(MenuModel menu) async {
    final confirmed = await DeleteMenuDialog.show(context, menu);
    if (!confirmed || !mounted) return;

    if (menu.id == null || menu.id!.isEmpty) {
      _snack('ID menu tidak valid');
      return;
    }

    final provider = context.read<MenuProvider>();
    final ok = await provider.deleteMenu(menu.id!);
    if (!mounted) return;
    if (ok) {
      _snack('Menu berhasil dihapus');
    } else {
      _snack(provider.error ?? 'Gagal menghapus menu');
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<MenuProvider>();
    final allMenus = provider.allMenus;
    final activeCount = allMenus.where((m) => m.isAvailable).length;
    final outCount = allMenus.length - activeCount;
    final items = _getFilteredMenus(allMenus);

    return Scaffold(
      backgroundColor: AppTheme.backgroundWhite,
      body: SafeArea(
        child: Stack(
          children: [
            RefreshIndicator(
              color: AppTheme.primaryMaroon,
              onRefresh: provider.fetchMenus,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
                children: [
                  const Text(
                    'Katalog & Menu',
                    style: TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.w900,
                      color: AppTheme.primaryMaroon,
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Kartu Ringkasan Aktif / Habis
                  Row(
                    children: [
                      Expanded(
                        child: _metricCard(
                          icon: Icons.check_circle_outline,
                          title: 'AKTIF',
                          value: '$activeCount',
                          subtitle: 'Siap Dipesan',
                          accent: AppTheme.successColor,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _metricCard(
                          icon: Icons.error_outline,
                          title: 'HABIS',
                          value: '$outCount',
                          subtitle: outCount == 0
                              ? 'Semua Tersedia'
                              : 'Tidak Tersedia',
                          accent: AppTheme.errorColor,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Tombol Tambah Menu
                  SizedBox(
                    width: double.infinity,
                    height: 44,
                    child: ElevatedButton.icon(
                      onPressed: () => _handleAddOrEdit(),
                      icon: const Icon(Icons.add, size: 18),
                      label: const Text(
                        'Tambah Menu',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primaryMaroon,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Search Bar
                  TextField(
                    controller: _searchController,
                    onChanged: (v) => setState(() => _query = v),
                    decoration: InputDecoration(
                      hintText: 'Cari nama menu atau kategori...',
                      hintStyle: const TextStyle(
                        fontSize: 12,
                        color: Colors.black45,
                      ),
                      prefixIcon: const Icon(
                        Icons.search,
                        size: 19,
                        color: Colors.black45,
                      ),
                      filled: true,
                      fillColor: Colors.white,
                      contentPadding: const EdgeInsets.symmetric(vertical: 10),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(
                          color: AppTheme.borderGrey,
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(
                          color: AppTheme.primaryMaroon,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),

                  // Filter Chips Kategori dari AppConstants
                  SizedBox(
                    height: 34,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: _filterCategories.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 8),
                      itemBuilder: (_, i) {
                        final cat = _filterCategories[i];
                        final selected = _selectedCategory == cat;
                        final count = cat == 'Semua'
                            ? allMenus.length
                            : allMenus
                                  .where(
                                    (m) =>
                                        m.category.toLowerCase() ==
                                        cat.toLowerCase(),
                                  )
                                  .length;
                        return InkWell(
                          borderRadius: BorderRadius.circular(20),
                          onTap: () => setState(() => _selectedCategory = cat),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            decoration: BoxDecoration(
                              color: selected
                                  ? AppTheme.primaryMaroon
                                  : Colors.white,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: selected
                                    ? AppTheme.primaryMaroon
                                    : AppTheme.borderGrey,
                              ),
                            ),
                            child: Row(
                              children: [
                                Text(
                                  _capitalize(cat),
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    color: selected
                                        ? Colors.white
                                        : AppTheme.textPrimary,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 1,
                                  ),
                                  decoration: BoxDecoration(
                                    color: selected
                                        ? Colors.white.withValues(alpha: 0.2)
                                        : const Color(0xFFF3F4F6),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    '$count',
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                      color: selected
                                          ? Colors.white
                                          : AppTheme.textSecondary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 10),

                  // Bar Urutan
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.sort,
                            size: 15,
                            color: AppTheme.textSecondary,
                          ),
                          const SizedBox(width: 4),
                          const Text(
                            'Urutan: ',
                            style: TextStyle(
                              fontSize: 11.5,
                              color: AppTheme.textSecondary,
                            ),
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
                            items:
                                const [
                                  'Nama (A-Z)',
                                  'Harga Tertinggi',
                                  'Harga Terendah',
                                ]
                                    .map(
                                      (s) => DropdownMenuItem(
                                        value: s,
                                        child: Text(s),
                                      ),
                                    )
                                    .toList(),
                            onChanged: (v) {
                              if (v != null) setState(() => _sortBy = v);
                            },
                          ),
                        ],
                      ),
                      if (_query.isNotEmpty || _selectedCategory != 'Semua')
                        InkWell(
                          onTap: () => setState(() {
                            _query = '';
                            _searchController.clear();
                            _selectedCategory = 'Semua';
                          }),
                          child: const Text(
                            'Reset Filter',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.primaryMaroon,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Daftar Menu
                  if (!provider.isLoading && items.isEmpty)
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
                    for (final menu in items)
                      ManageMenuCard(
                        menu: menu,
                        onToggleAvailable: (val) =>
                            _handleToggleAvailable(menu, val),
                        onEdit: () => _handleAddOrEdit(menu: menu),
                        onDelete: () => _handleDelete(menu),
                      ),
                  ],
                ],
              ),
            ),
            if (provider.isLoading) const LoadingWidget(),
          ],
        ),
      ),
    );
  }

  Widget _metricCard({
    required IconData icon,
    required String title,
    required String value,
    required String subtitle,
    required Color accent,
  }) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.borderGrey),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 12, color: accent),
              const SizedBox(width: 4),
              Text(
                title,
                style: TextStyle(
                  fontSize: 9.5,
                  fontWeight: FontWeight.w800,
                  color: accent,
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
            subtitle,
            style: const TextStyle(fontSize: 10, color: AppTheme.textSecondary),
          ),
        ],
      ),
    );
  }
}
