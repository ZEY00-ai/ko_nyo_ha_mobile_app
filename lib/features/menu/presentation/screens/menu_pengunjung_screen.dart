// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/constants/supabase_constants.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/delivery_validator.dart';
import '../../../../shared/widgets/loading_widget.dart';
import '../../../cart/data/cart_item_model.dart';
import '../../../cart/presentation/providers/cart_provider.dart';
import '../../../cart/presentation/screens/cart_screen.dart';
import '../widgets/customize_item_sheet.dart';
import '../widgets/menu_card.dart';

/// Layar Utama APK Pengunjung (Katalog Menu, Pencarian, Filter Kategori, & Floating Cart)
/// Sesuai desain UI "Menu Pemesanan Pembeli" Konyoha (PBL - Bagian Orang 3)
class MenuPengunjungScreen extends StatefulWidget {
  const MenuPengunjungScreen({super.key});

  @override
  State<MenuPengunjungScreen> createState() => _MenuPengunjungScreenState();
}

class _MenuPengunjungScreenState extends State<MenuPengunjungScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchKeyword = '';
  String _selectedCategory = 'Semua';
  bool _onlyAvailable = false;
  bool _isInitialLoading = false;
  int _currentNavIndex = 0;

  // Fallback CartProvider lokal apabila belum disediakan oleh root widget (Orang 1)
  CartProvider? _ancestorCartProvider;
  final CartProvider _localCartProvider = CartProvider();

  CartProvider get _cartProvider => _ancestorCartProvider ?? _localCartProvider;

  // Daftar Menu Konyoha default (fallback apabila tabel Supabase masih kosong / offline)
  final List<MenuItemData> _allMenuItems = [
    const MenuItemData(
      id: 'm1',
      name: 'Nasi Bakar Cumi Pedas',
      category: 'makanan',
      categoryDetail: 'Makanan Berat',
      price: 28000,
      originalPrice: 32000,
      description:
          'Nasi pulen gurih rempah, cumi cabe ijo pedas nampol, berbalut daun pisang bakar.',
      imageUrl:
          'https://images.unsplash.com/photo-1604908177453-7462950a6a3b?w=500&auto=format&fit=crop&q=60',
      rating: 4.9,
      reviewCount: 140,
      badge: 'Terlaris',
    ),
    const MenuItemData(
      id: 'm2',
      name: 'Ayam Geprek Sambal Korek',
      category: 'makanan',
      categoryDetail: 'Makanan Berat',
      price: 25000,
      description:
          'Ayam krispi renyah diulek dengan cabai rawit segar bawang putih khas KoNyoHa.',
      imageUrl:
          'https://images.unsplash.com/photo-1626082927389-6cd097cdc6ec?w=500&auto=format&fit=crop&q=60',
      rating: 4.9,
      reviewCount: 98,
      badge: 'Level 1-5',
    ),
    const MenuItemData(
      id: 'm3',
      name: 'Tahu Bakso Goreng (Isi 4)',
      category: 'makanan',
      categoryDetail: 'Camilan',
      price: 16000,
      description:
          'Tahu cokelat isi daging sapi tebal gurih, digoreng krispi dengan cocolan sambal kecap pedas.',
      imageUrl:
          'https://images.unsplash.com/photo-1541529086526-db283c563270?w=500&auto=format&fit=crop&q=60',
      rating: 4.7,
      reviewCount: 64,
    ),
    const MenuItemData(
      id: 'm4',
      name: 'Es Kopi Susu KONYOHA',
      category: 'minuman',
      categoryDetail: 'Minuman Kopi',
      price: 18000,
      originalPrice: 22000,
      description:
          'Racikan espresso robusta-arabika creamy dengan gula aren murni organik khas kedai.',
      imageUrl:
          'https://images.unsplash.com/photo-1517701550927-30cf4ba1dba5?w=500&auto=format&fit=crop&q=60',
      rating: 4.9,
      reviewCount: 210,
      badge: 'Signature',
    ),
    const MenuItemData(
      id: 'm5',
      name: 'Es Cincau Pandan Wangi',
      category: 'minuman',
      categoryDetail: 'Minuman Segar',
      price: 14000,
      description:
          'Cincau lembut segar dengan sirup pandan wangi alami dan santan kelapa gurih.',
      imageUrl:
          'https://images.unsplash.com/photo-1556881286-fc6915169721?w=500&auto=format&fit=crop&q=60',
      rating: 4.8,
      reviewCount: 52,
    ),
    const MenuItemData(
      id: 'm6',
      name: 'Roti Bakar Kaya Butter',
      category: 'makanan',
      categoryDetail: 'Camilan',
      price: 16000,
      description:
          'Roti tebal panggang renyah berpadu selai srikaya wangi dan lelehan salted butter melimpah.',
      imageUrl:
          'https://images.unsplash.com/photo-1584776296944-ab6fb57b0bdd?w=500&auto=format&fit=crop&q=60',
      rating: 4.7,
      reviewCount: 45,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _loadMenusFromSupabase();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    try {
      _ancestorCartProvider = Provider.of<CartProvider>(context, listen: false);
    } catch (_) {
      _ancestorCartProvider = null;
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _localCartProvider.dispose();
    super.dispose();
  }

  /// Sinkronisasi menu langsung dari database Supabase (tabel 'menus')
  Future<void> _loadMenusFromSupabase() async {
    if (mounted) {
      setState(() => _isInitialLoading = true);
    }

    try {
      final response = await Supabase.instance.client
          .from(SupabaseConstants.menusTable)
          .select()
          .order('name', ascending: true);

      if (response.isNotEmpty) {
        final List<MenuItemData> supabaseList = [];
        for (final row in response) {
          final rawCategory = (row['category'] ?? '').toString().trim();
          final rawJenis = (row['jenis'] ?? '').toString().trim();
          final rawDetail = (row['category_detail'] ?? '').toString().trim();

          final combined =
              '${rawCategory.toLowerCase()} ${rawJenis.toLowerCase()} ${rawDetail.toLowerCase()}';
          final isDrink =
              combined.contains('minuman') || combined.contains('kopi');

          final detail = rawDetail.isNotEmpty
              ? rawDetail
              : (rawJenis.isNotEmpty
                    ? rawJenis
                    : (rawCategory.isNotEmpty &&
                              rawCategory.toLowerCase() != 'makanan' &&
                              rawCategory.toLowerCase() != 'minuman'
                          ? rawCategory
                          : (isDrink ? 'Minuman Kopi' : 'Makanan Berat')));

          final isAvailVal = row['is_available'];
          final isAvailable = isAvailVal == null
              ? true
              : (isAvailVal == true || isAvailVal == 1);

          supabaseList.add(
            MenuItemData(
              id: row['id']?.toString() ?? '',
              name: row['name']?.toString() ?? 'Menu KoNyoHa',
              category: isDrink ? 'minuman' : 'makanan',
              categoryDetail: detail,
              price: (row['price'] as num?)?.toInt() ?? 0,
              originalPrice: (row['original_price'] as num?)?.toInt(),
              description: row['description']?.toString() ?? '',
              imageUrl: row['image_url']?.toString() ?? '',
              rating: (row['rating'] as num?)?.toDouble() ?? 4.8,
              reviewCount: (row['review_count'] as num?)?.toInt() ?? 50,
              badge: row['badge']?.toString(),
              isAvailable: isAvailable,
            ),
          );
        }

        if (mounted && supabaseList.isNotEmpty) {
          setState(() {
            _allMenuItems
              ..clear()
              ..addAll(supabaseList);
          });
        }
      }
    } catch (e) {
      debugPrint('Info: Menggunakan data katalog default KoNyoHa: $e');
    } finally {
      if (mounted) {
        setState(() => _isInitialLoading = false);
      }
    }
  }

  /// Pencocokan kategori fleksibel antara tab pengunjung & data dari dashboard owner
  bool _matchesCategoryFilter(MenuItemData item, String filterCategory) {
    if (filterCategory == 'Semua') return true;
    final filter = filterCategory.toLowerCase();
    final detail = item.categoryDetail.toLowerCase();
    final cat = item.category.toLowerCase();

    if (filter == 'minuman kopi') {
      return detail.contains('kopi') || detail == 'minuman & kopi';
    }
    if (filter == 'minuman segar') {
      return detail.contains('segar') ||
          (cat == 'minuman' && !detail.contains('kopi'));
    }
    return detail.contains(filter) || cat == filter;
  }

  /// Filter menu berdasarkan kategori, ketersediaan, & kata kunci pencarian
  List<MenuItemData> get _filteredMenuItems {
    final search = _searchKeyword.toLowerCase();
    return _allMenuItems.where((item) {
      final matchesCategory = _matchesCategoryFilter(item, _selectedCategory);
      final matchesAvailability = !_onlyAvailable || item.isAvailable;
      final matchesSearch =
          search.isEmpty ||
          item.name.toLowerCase().contains(search) ||
          item.description.toLowerCase().contains(search) ||
          item.categoryDetail.toLowerCase().contains(search);

      return matchesCategory && matchesAvailability && matchesSearch;
    }).toList();
  }

  int _getQuantityInCart(String menuId) {
    return _cartProvider.items
        .where((e) => e.menuId == menuId)
        .fold(0, (sum, e) => sum + e.quantity);
  }

  CartItemModel? _findLastCartEntry(String menuId) {
    for (var i = _cartProvider.items.length - 1; i >= 0; i--) {
      if (_cartProvider.items[i].menuId == menuId) {
        return _cartProvider.items[i];
      }
    }
    return null;
  }

  /// Buka Modal Kustomisasi Menu (Hot/Ice, level gula/pedas, topping, catatan)
  void _openCustomizationSheet(MenuItemData item) {
    if (!item.isAvailable) return;

    CustomizeItemSheet.show(
      context,
      item,
      onAddToCart: (result) {
        final detailParts = <String>[
          'Ukuran: ${result.size}',
          if (item.isDrink && result.iceLevel != '-' && result.iceLevel.isNotEmpty)
            result.iceLevel,
          if (result.selectedToppings.isNotEmpty)
            'Topping: ${result.selectedToppings.join(', ')}',
          if (result.note.isNotEmpty) result.note,
        ];

        final effectiveUnitPrice =
            (result.item.price + result.sizeExtraPrice + result.toppingsExtraPrice)
                .toDouble();

        _cartProvider.addItem(
          menuId: result.item.id,
          name: result.item.name,
          price: effectiveUnitPrice,
          imageUrl: result.item.imageUrl,
          temperature: result.temperature,
          sugarLevel: result.sugarLevel,
          note: detailParts.join(' | '),
          quantity: result.quantity,
        );

        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppTheme.primaryMaroon,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
            content: Row(
              children: [
                const Icon(
                  Icons.check_circle_rounded,
                  color: Colors.white,
                  size: 20,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    '${result.quantity}x ${item.name} ditambahkan ke keranjang!',
                    style: const TextStyle(fontSize: 13, color: Colors.white),
                  ),
                ),
              ],
            ),
            duration: const Duration(seconds: 2),
          ),
        );
      },
    );
  }

  /// Navigasi ke CartScreen (Orang 4) dengan membawa state CartProvider yang sama
  Future<void> _openCartScreen() async {
    final cart = _cartProvider;
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _ancestorCartProvider != null
            ? const CartScreen()
            : ChangeNotifierProvider<CartProvider>.value(
                value: cart,
                child: const CartScreen(),
              ),
      ),
    );
    if (mounted) {
      setState(() => _currentNavIndex = 0);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _cartProvider,
      builder: (context, _) {
        final filteredList = _filteredMenuItems;
        final foodItems =
            filteredList.where((item) => item.category == 'makanan').toList();
        final drinkItems =
            filteredList.where((item) => item.category == 'minuman').toList();
        final totalCartItems = _cartProvider.totalItems;

        return Scaffold(
          backgroundColor: AppTheme.backgroundWhite,
          body: SafeArea(
            child: Column(
              children: [
                // 1. Header Profil Kafe & Sapaan
                _buildHeaderSection(),

                // 2. Bar Pencarian & Tombol Filter
                _buildSearchAndFilterBar(),

                const SizedBox(height: 10),

                // 3. Tab Kategori Menu Horizontal
                _buildCategoryTabs(),

                const SizedBox(height: 6),

                // 4. Daftar Katalog Menu Pengunjung
                Expanded(
                  child: _isInitialLoading && _allMenuItems.isEmpty
                      ? const LoadingWidget(
                          size: 72,
                          color: AppTheme.primaryMaroon,
                          message: 'MEMUAT MENU',
                        )
                      : filteredList.isEmpty
                          ? _buildEmptyState()
                          : RefreshIndicator(
                              color: AppTheme.primaryMaroon,
                              onRefresh: _loadMenusFromSupabase,
                              child: ListView(
                                padding: EdgeInsets.only(
                                  bottom: totalCartItems > 0 ? 110 : 24,
                                ),
                                children: [
                                  if (_isInitialLoading)
                                    const LinearProgressIndicator(
                                      minHeight: 2,
                                      color: AppTheme.primaryMaroon,
                                      backgroundColor: Color(0xFFF3E5E5),
                                    ),

                                  // Kelompok Makanan
                                  if (foodItems.isNotEmpty) ...[
                                    _buildSectionTitle(
                                      '🍽️ Makanan Pilihan & Best Seller',
                                    ),
                                    ...foodItems.map(_buildMenuCardItem),
                                  ],

                                  // Banner Info Catatan Dapur
                                  _buildCookingBanner(),

                                  // Kelompok Minuman
                                  if (drinkItems.isNotEmpty) ...[
                                    _buildSectionTitle(
                                      '🥤 Minuman Segar Pilihan',
                                    ),
                                    ...drinkItems.map(_buildMenuCardItem),
                                  ],
                                ],
                              ),
                            ),
                ),
              ],
            ),
          ),

          // 5. Floating Cart Summary Bar (Tampil jika ada item di keranjang)
          bottomSheet: totalCartItems > 0 ? _buildFloatingCartBar() : null,

          // 6. Bottom Navigation Bar (Menu & Checkout -> CartScreen)
          bottomNavigationBar: _buildBottomNav(totalCartItems),
        );
      },
    );
  }

  Widget _buildMenuCardItem(MenuItemData item) {
    final qty = _getQuantityInCart(item.id);
    return MenuCard(
      item: item,
      quantity: qty,
      onTap: () => _openCustomizationSheet(item),
      onAdd: () => _openCustomizationSheet(item),
      onIncrement: () {
        final entry = _findLastCartEntry(item.id);
        if (entry != null) {
          _cartProvider.incrementQuantity(entry.id);
        } else {
          _openCustomizationSheet(item);
        }
      },
      onDecrement: () {
        final entry = _findLastCartEntry(item.id);
        if (entry != null) {
          _cartProvider.decrementQuantity(entry.id);
        }
      },
    );
  }

  /// Header Atas: Branding KONYOHA & Sapaan
  Widget _buildHeaderSection() {
    return Padding(
      padding: const EdgeInsets.only(left: 16, right: 16, top: 12, bottom: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: AppTheme.primaryMaroon,
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: const Center(
                      child: Text(
                        'K',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 9),
                  const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'KONYOHA',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.primaryMaroon,
                          letterSpacing: 0.6,
                        ),
                      ),
                      Text(
                        'Menu Kafe',
                        style: TextStyle(
                          fontSize: 10,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),

              // Ikon Info Delivery & Kafe
              InkWell(
                onTap: _showStoreInfoDialog,
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1E9E9),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.notifications_none_rounded,
                    size: 20,
                    color: AppTheme.primaryMaroon,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          // Sapaan Utama
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Expanded(
                child: Text(
                  'Mau pesan apa hari ini? ✨',
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textPrimary,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFEBEE),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.local_fire_department_rounded,
                  color: AppTheme.primaryMaroon,
                  size: 20,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Bar Pencarian & Tombol Filter
  Widget _buildSearchAndFilterBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: Container(
              height: 46,
              decoration: BoxDecoration(
                color: AppTheme.pureWhite,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AppTheme.borderGrey.withValues(alpha: 0.9),
                ),
              ),
              child: TextField(
                controller: _searchController,
                onChanged: (val) {
                  setState(() {
                    _searchKeyword = val.trim();
                  });
                },
                decoration: InputDecoration(
                  hintText: 'Cari menu favorit Konyoha...',
                  hintStyle: const TextStyle(
                    fontSize: 13,
                    color: AppTheme.textSecondary,
                  ),
                  prefixIcon: const Icon(
                    Icons.search_rounded,
                    color: AppTheme.textSecondary,
                    size: 20,
                  ),
                  suffixIcon: _searchKeyword.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear_rounded, size: 18),
                          onPressed: () {
                            _searchController.clear();
                            setState(() => _searchKeyword = '');
                          },
                        )
                      : null,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(vertical: 12),
                ),
              ),
            ),
          ),

          const SizedBox(width: 10),

          // Tombol Ikon Filter
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: _onlyAvailable || _selectedCategory != 'Semua'
                  ? AppTheme.primaryMaroon
                  : const Color(0xFFF1E9E9),
              borderRadius: BorderRadius.circular(12),
            ),
            child: IconButton(
              icon: Icon(
                Icons.tune_rounded,
                color: _onlyAvailable || _selectedCategory != 'Semua'
                    ? Colors.white
                    : AppTheme.primaryMaroon,
                size: 20,
              ),
              onPressed: _showFilterDialog,
            ),
          ),
        ],
      ),
    );
  }

  /// Kategori Menu Horizontal (Pills) dengan jumlah dinamis
  Widget _buildCategoryTabs() {
    final categoryNames = [
      {'name': 'Semua', 'icon': Icons.restaurant_rounded},
      {'name': 'Makanan Berat', 'icon': Icons.lunch_dining_rounded},
      {'name': 'Camilan', 'icon': Icons.fastfood_rounded},
      {'name': 'Minuman Kopi', 'icon': Icons.local_cafe_rounded},
      {'name': 'Minuman Segar', 'icon': Icons.local_drink_rounded},
    ];

    return SizedBox(
      height: 38,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: categoryNames.length,
        itemBuilder: (context, index) {
          final cat = categoryNames[index];
          final name = cat['name'] as String;
          final count = _allMenuItems
              .where((item) => _matchesCategoryFilter(item, name))
              .length;
          final isSelected = _selectedCategory == name;

          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: InkWell(
              onTap: () {
                setState(() {
                  _selectedCategory = name;
                });
              },
              borderRadius: BorderRadius.circular(20),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: isSelected
                      ? AppTheme.primaryMaroon
                      : AppTheme.pureWhite,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: isSelected
                        ? AppTheme.primaryMaroon
                        : AppTheme.borderGrey,
                    width: 1,
                  ),
                  boxShadow: isSelected
                      ? const [
                          BoxShadow(
                            color: Color(0x33800020),
                            blurRadius: 6,
                            offset: Offset(0, 2),
                          ),
                        ]
                      : null,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      cat['icon'] as IconData,
                      size: 15,
                      color: isSelected ? Colors.white : AppTheme.textSecondary,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '$name ($count)',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: isSelected
                            ? FontWeight.bold
                            : FontWeight.w500,
                        color: isSelected
                            ? Colors.white
                            : AppTheme.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  /// Judul Bagian Menu
  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 16, right: 16, top: 14, bottom: 6),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.bold,
          color: AppTheme.textPrimary,
        ),
      ),
    );
  }

  /// Banner Informasi Dimasak Segar
  Widget _buildCookingBanner() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF3E5E5),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppTheme.primaryLightMaroon.withValues(alpha: 0.3),
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.soup_kitchen_rounded,
              color: AppTheme.primaryMaroon,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Dimasak Segar Sesuai Pesanan',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.primaryMaroon,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  'Bisa request tingkat kepedasan atau pemanis via catatan pesanan.',
                  style: TextStyle(
                    fontSize: 11,
                    color: AppTheme.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Tampilan Ketika Pencarian Tidak Ditemukan
  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.search_off_rounded,
              size: 64,
              color: AppTheme.textSecondary.withValues(alpha: 0.5),
            ),
            const SizedBox(height: 12),
            const Text(
              'Menu tidak ditemukan',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: AppTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Coba cari dengan kata kunci lain atau reset filter kategori.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
            ),
            const SizedBox(height: 14),
            OutlinedButton(
              onPressed: () {
                _searchController.clear();
                setState(() {
                  _searchKeyword = '';
                  _selectedCategory = 'Semua';
                  _onlyAvailable = false;
                });
              },
              child: const Text('Reset Filter'),
            ),
          ],
        ),
      ),
    );
  }

  /// Floating Cart Summary Bar -> Terhubung ke CartScreen (Orang 4)
  Widget _buildFloatingCartBar() {
    final totalItems = _cartProvider.totalItems;
    final totalPrice = _cartProvider.totalPrice;

    return Container(
      color: Colors.transparent,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: _openCartScreen,
          borderRadius: BorderRadius.circular(20),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: AppTheme.primaryMaroon,
              borderRadius: BorderRadius.circular(20),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x40800020),
                  blurRadius: 14,
                  offset: Offset(0, 6),
                ),
              ],
            ),
            child: Row(
              children: [
                // Ikon Keranjang + Badge Jumlah
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.18),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.shopping_bag_outlined,
                        color: Colors.white,
                        size: 22,
                      ),
                    ),
                    Positioned(
                      top: -4,
                      right: -4,
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: const BoxDecoration(
                          color: Color(0xFFFFB300),
                          shape: BoxShape.circle,
                        ),
                        constraints: const BoxConstraints(
                          minWidth: 18,
                          minHeight: 18,
                        ),
                        child: Center(
                          child: Text(
                            '$totalItems',
                            style: const TextStyle(
                              color: Colors.black,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(width: 14),

                // Teks Jumlah Menu & Total Harga
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '$totalItems MENU TERPILIH',
                        style: const TextStyle(
                          color: Color(0xFFFFCDD2),
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.5,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        CurrencyFormatter.formatRupiah(totalPrice),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),

                // Tombol "Lihat Keranjang ->" ke CartScreen (Orang 4)
                ElevatedButton(
                  onPressed: _openCartScreen,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.pureWhite,
                    foregroundColor: AppTheme.primaryMaroon,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Lihat Keranjang',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(width: 4),
                      Icon(Icons.arrow_forward_rounded, size: 14),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Bottom Navigation Bar (Menu & Checkout -> CartScreen)
  Widget _buildBottomNav(int totalCartItems) {
    return BottomNavigationBar(
      currentIndex: _currentNavIndex,
      onTap: (index) {
        if (index == 1) {
          _openCartScreen();
        } else {
          setState(() => _currentNavIndex = index);
        }
      },
      selectedItemColor: AppTheme.primaryMaroon,
      unselectedItemColor: AppTheme.textSecondary,
      items: [
        const BottomNavigationBarItem(
          icon: Icon(Icons.restaurant_menu_rounded),
          label: 'Menu',
        ),
        BottomNavigationBarItem(
          icon: Badge(
            isLabelVisible: totalCartItems > 0,
            backgroundColor: AppTheme.primaryMaroon,
            label: Text(
              '$totalCartItems',
              style: const TextStyle(color: Colors.white, fontSize: 10),
            ),
            child: const Icon(Icons.shopping_bag_outlined),
          ),
          label: 'Checkout',
        ),
      ],
    );
  }

  /// Dialog Informasi Layanan Delivery & Profil Kedai
  void _showStoreInfoDialog() {
    final total = _cartProvider.totalItems;
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            const Icon(Icons.storefront_rounded, color: AppTheme.primaryMaroon),
            const SizedBox(width: 8),
            Text(AppConstants.storeName),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              AppConstants.storeAdress,
              style: const TextStyle(
                fontSize: 13,
                color: AppTheme.textSecondary,
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFF8F0F2),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: AppTheme.primaryMaroon.withValues(alpha: 0.25),
                ),
              ),
              child: Text(
                DeliveryValidator.getValidationMessage(total),
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.primaryMaroon,
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }

  /// Dialog Filter Kategori & Ketersediaan Cepat
  void _showFilterDialog() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.pureWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Filter Menu KoNyoHa',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      'Semua',
                      'Makanan Berat',
                      'Camilan',
                      'Minuman Kopi',
                      'Minuman Segar',
                    ]
                        .map(
                          (cat) => ChoiceChip(
                            label: Text(cat),
                            selected: _selectedCategory == cat,
                            selectedColor: AppTheme.primaryMaroon,
                            labelStyle: TextStyle(
                              color: _selectedCategory == cat
                                  ? Colors.white
                                  : AppTheme.textPrimary,
                            ),
                            onSelected: (selected) {
                              if (selected) {
                                setState(() => _selectedCategory = cat);
                                Navigator.pop(context);
                              }
                            },
                          ),
                        )
                        .toList(),
                  ),
                  const SizedBox(height: 14),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text(
                      'Tampilkan yang Tersedia Saja',
                      style: TextStyle(fontSize: 14),
                    ),
                    value: _onlyAvailable,
                    onChanged: (val) {
                      setModalState(() => _onlyAvailable = val);
                      setState(() => _onlyAvailable = val);
                    },
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}
