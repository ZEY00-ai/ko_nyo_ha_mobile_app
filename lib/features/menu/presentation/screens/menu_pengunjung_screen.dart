// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/currency_formatter.dart';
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
  // Controller pencarian
  final TextEditingController _searchController = TextEditingController();
  String _searchKeyword = '';

  // Kategori aktif
  String _selectedCategory = 'Semua';

  // State Keranjang Lokal Pengunjung (untuk menghitung jumlah di UI)
  final Map<String, int> _cartQuantities = {};
  final List<CustomizedOrderResult> _cartItems = [];

  // Index Tab Bottom Navigation
  int _currentNavIndex = 0;

  // Daftar Menu Konyoha sesuai desain
  final List<MenuItemData> _allMenuItems = [
    const MenuItemData(
      id: 'm1',
      name: 'Nasi Bakar Cumi Pedas',
      category: 'makanan',
      categoryDetail: 'Makanan Berat',
      price: 28000,
      originalPrice: 32000,
      description: 'Nasi pulen gurih rempah, cumi cabe ijo pedas nampol, berbalut daun pisang bakar.',
      imageUrl: 'https://images.unsplash.com/photo-1604908177453-7462950a6a3b?w=500&auto=format&fit=crop&q=60',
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
      description: 'Ayam krispi renyah diulek dengan cabai rawit segar bawang putih khas KoNyoHa.',
      imageUrl: 'https://images.unsplash.com/photo-1626082927389-6cd097cdc6ec?w=500&auto=format&fit=crop&q=60',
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
      description: 'Tahu cokelat isi daging sapi tebal gurih, digoreng krispi dengan cocolan sambal kecap pedas.',
      imageUrl: 'https://images.unsplash.com/photo-1541529086526-db283c563270?w=500&auto=format&fit=crop&q=60',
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
      description: 'Racikan espresso robusta-arabika creamy dengan gula aren murni organik khas kedai.',
      imageUrl: 'https://images.unsplash.com/photo-1517701550927-30cf4ba1dba5?w=500&auto=format&fit=crop&q=60',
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
      description: 'Cincau lembut segar dengan sirup pandan wangi alami dan santan kelapa gurih.',
      imageUrl: 'https://images.unsplash.com/photo-1556881286-fc6915169721?w=500&auto=format&fit=crop&q=60',
      rating: 4.8,
      reviewCount: 52,
    ),
    const MenuItemData(
      id: 'm6',
      name: 'Roti Bakar Kaya Butter',
      category: 'makanan',
      categoryDetail: 'Camilan',
      price: 16000,
      description: 'Roti tebal panggang renyah berpadu selai srikaya wangi dan lelehan salted butter melimpah.',
      imageUrl: 'https://images.unsplash.com/photo-1584776296944-ab6fb57b0bdd?w=500&auto=format&fit=crop&q=60',
      rating: 4.7,
      reviewCount: 45,
    ),
  ];

  @override
  void initState() {
    super.initState();
    // Default mock pesanan di keranjang sesuai desain contoh (Total 3 item: Rp 64.000)
    _cartQuantities['m1'] = 1;
    _cartQuantities['m3'] = 1;
    _cartQuantities['m4'] = 1;

    _loadMenusFromSupabase();
  }

  /// Sinkronisasi menu langsung dari database Supabase (tabel 'menus')
  Future<void> _loadMenusFromSupabase() async {
    try {
      final response = await Supabase.instance.client
          .from('menus')
          .select()
          .order('name', ascending: true);

      if (response.isNotEmpty) {
        final List<MenuItemData> supabaseList = [];
        for (var row in response) {
          final categoryRaw = row['category']?.toString().toLowerCase() ?? 'makanan';
          final isDrink = categoryRaw == 'minuman';
          supabaseList.add(
            MenuItemData(
              id: row['id']?.toString() ?? '',
              name: row['name']?.toString() ?? 'Menu',
              category: categoryRaw,
              categoryDetail: row['category_detail']?.toString() ??
                  (isDrink ? 'Minuman Kopi' : 'Makanan Berat'),
              price: (row['price'] as num?)?.toInt() ?? 0,
              description: row['description']?.toString() ?? '',
              imageUrl: row['image_url']?.toString() ?? '',
              rating: (row['rating'] as num?)?.toDouble() ?? 4.8,
              reviewCount: (row['review_count'] as num?)?.toInt() ?? 50,
              badge: row['badge']?.toString(),
              isAvailable: row['is_available'] == true || row['is_available'] == 1,
            ),
          );
        }

        if (mounted && supabaseList.isNotEmpty) {
          setState(() {
            _allMenuItems.clear();
            _allMenuItems.addAll(supabaseList);
          });
        }
      }
    } catch (e) {
      debugPrint('Info: Menggunakan data lokal katalog menu KoNyoHa: $e');
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // Filter menu berdasarkan kategori & kata kunci pencarian
  List<MenuItemData> get _filteredMenuItems {
    return _allMenuItems.where((item) {
      // Filter kategori
      final matchesCategory = _selectedCategory == 'Semua' ||
          item.categoryDetail.toLowerCase().contains(_selectedCategory.toLowerCase()) ||
          item.category.toLowerCase() == _selectedCategory.toLowerCase();

      // Filter pencarian
      final matchesSearch = _searchKeyword.isEmpty ||
          item.name.toLowerCase().contains(_searchKeyword.toLowerCase()) ||
          item.description.toLowerCase().contains(_searchKeyword.toLowerCase());

      return matchesCategory && matchesSearch;
    }).toList();
  }

  // Total item di keranjang
  int get _totalCartItems {
    int count = 0;
    _cartQuantities.forEach((_, qty) => count += qty);
    return count;
  }

  // Total harga keranjang
  int get _totalCartPrice {
    int total = 0;
    _cartQuantities.forEach((id, qty) {
      final item = _allMenuItems.firstWhere(
        (m) => m.id == id,
        orElse: () => _allMenuItems.first,
      );
      total += (item.price * qty);
    });
    return total;
  }

  // Buka Modal Kustomisasi Menu (Hot/Ice, level gula, topping, catatan)
  void _openCustomizationSheet(MenuItemData item) {
    CustomizeItemSheet.show(
      context,
      item,
      onAddToCart: (result) {
        setState(() {
          _cartQuantities[item.id] = (_cartQuantities[item.id] ?? 0) + result.quantity;
          _cartItems.add(result);
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppTheme.primaryMaroon,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            content: Row(
              children: [
                const Icon(Icons.check_circle_rounded, color: Colors.white, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    '${item.name} berhasil ditambahkan ke keranjang!',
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

  @override
  Widget build(BuildContext context) {
    final filteredList = _filteredMenuItems;

    return Scaffold(
      backgroundColor: const Color(0xFFFBFBFB),
      body: SafeArea(
        child: Column(
          children: [
            // 1. Header Profil Kafe & Sapaan
            _buildHeaderSection(),

            // 2. Bar Pencarian & Tombol Filter
            _buildSearchAndFilterBar(),

            const SizedBox(height: 12),

            // 3. Tab Kategori Menu Horizontal
            _buildCategoryTabs(),

            const SizedBox(height: 8),

            // 4. Daftar Katalog Menu Pengunjung
            Expanded(
              child: filteredList.isEmpty
                  ? _buildEmptyState()
                  : RefreshIndicator(
                      color: AppTheme.primaryMaroon,
                      onRefresh: _loadMenusFromSupabase,
                      child: ListView(
                        padding: const EdgeInsets.only(bottom: 100),
                        children: [
                        // Kelompok Makanan
                        if (_selectedCategory == 'Semua' || _selectedCategory.contains('Makanan')) ...[
                          _buildSectionTitle('🍽️ Makanan Pilihan & Best Seller'),
                          ...filteredList
                              .where((item) => item.category == 'makanan')
                              .map((item) => MenuCard(
                                    item: item,
                                    quantity: _cartQuantities[item.id] ?? 0,
                                    onTap: () => _openCustomizationSheet(item),
                                    onAdd: () => _openCustomizationSheet(item),
                                    onIncrement: () {
                                      setState(() {
                                        _cartQuantities[item.id] =
                                            (_cartQuantities[item.id] ?? 0) + 1;
                                      });
                                    },
                                    onDecrement: () {
                                      setState(() {
                                        final current = _cartQuantities[item.id] ?? 0;
                                        if (current > 1) {
                                          _cartQuantities[item.id] = current - 1;
                                        } else {
                                          _cartQuantities.remove(item.id);
                                        }
                                      });
                                    },
                                  )),
                        ],

                        // Banner Info Catatan Dapur
                        _buildCookingBanner(),

                        // Kelompok Minuman
                        if (_selectedCategory == 'Semua' || _selectedCategory.contains('Minuman')) ...[
                          _buildSectionTitle('🥤 Minuman Segar Pilihan'),
                          ...filteredList
                              .where((item) => item.category == 'minuman')
                              .map((item) => MenuCard(
                                    item: item,
                                    quantity: _cartQuantities[item.id] ?? 0,
                                    onTap: () => _openCustomizationSheet(item),
                                    onAdd: () => _openCustomizationSheet(item),
                                    onIncrement: () {
                                      setState(() {
                                        _cartQuantities[item.id] =
                                            (_cartQuantities[item.id] ?? 0) + 1;
                                      });
                                    },
                                    onDecrement: () {
                                      setState(() {
                                        final current = _cartQuantities[item.id] ?? 0;
                                        if (current > 1) {
                                          _cartQuantities[item.id] = current - 1;
                                        } else {
                                          _cartQuantities.remove(item.id);
                                        }
                                      });
                                    },
                                  )),
                        ],
                      ],
                    ),
                  ),
            ),
          ],
        ),
      ),

      // 5. Floating Cart Summary Bar (Jika ada item di keranjang)
      bottomSheet: _totalCartItems > 0 ? _buildFloatingCartBar() : null,

      // 6. Bottom Navigation Bar
      bottomNavigationBar: _buildBottomNav(),
    );
  }

  /// Header Atas: Branding KONYOHA & Sapaan
  Widget _buildHeaderSection() {
    return Padding(
      padding: const EdgeInsets.only(left: 16, right: 16, top: 12, bottom: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Logo & Nama Brand
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: AppTheme.primaryMaroon,
                      borderRadius: BorderRadius.circular(8),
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
                  const SizedBox(width: 8),
                  const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'KONYOHA',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.primaryMaroon,
                          letterSpacing: 0.5,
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

              // Ikon Notifikasi / Meja
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F1F1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.notifications_none_rounded,
                  size: 20,
                  color: AppTheme.textPrimary,
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          // Sapaan Utama
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Mau pesan apa hari ini? ✨',
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textPrimary,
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
          // Kolom Input Cari
          Expanded(
            child: Container(
              height: 46,
              decoration: BoxDecoration(
                color: AppTheme.pureWhite,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppTheme.borderGrey.withOpacity(0.8)),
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
                  hintStyle: const TextStyle(fontSize: 13, color: AppTheme.textSecondary),
                  prefixIcon: const Icon(Icons.search_rounded, color: AppTheme.textSecondary, size: 20),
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
              color: const Color(0xFFF1E9E9),
              borderRadius: BorderRadius.circular(12),
            ),
            child: IconButton(
              icon: const Icon(
                Icons.tune_rounded,
                color: AppTheme.primaryMaroon,
                size: 20,
              ),
              onPressed: () {
                // Tampilkan dialog quick filter kategori
                _showFilterDialog();
              },
            ),
          ),
        ],
      ),
    );
  }

  /// Kategori Menu Horizontal (Pills)
  Widget _buildCategoryTabs() {
    final categories = [
      {'name': 'Semua', 'count': '18', 'icon': Icons.restaurant_rounded},
      {'name': 'Makanan Berat', 'count': '8', 'icon': Icons.lunch_dining_rounded},
      {'name': 'Camilan', 'count': '6', 'icon': Icons.fastfood_rounded},
      {'name': 'Minuman Kopi', 'count': '6', 'icon': Icons.local_cafe_rounded},
      {'name': 'Minuman Segar', 'count': '4', 'icon': Icons.local_drink_rounded},
    ];

    return SizedBox(
      height: 38,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: categories.length,
        itemBuilder: (context, index) {
          final cat = categories[index];
          final isSelected = _selectedCategory == cat['name'];

          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: InkWell(
              onTap: () {
                setState(() {
                  _selectedCategory = cat['name'] as String;
                });
              },
              borderRadius: BorderRadius.circular(20),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                decoration: BoxDecoration(
                  color: isSelected ? AppTheme.primaryMaroon : AppTheme.pureWhite,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: isSelected ? AppTheme.primaryMaroon : AppTheme.borderGrey,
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
                      '${cat['name']} (${cat['count']})',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                        color: isSelected ? Colors.white : AppTheme.textPrimary,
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
      padding: const EdgeInsets.only(left: 16, right: 16, top: 16, bottom: 6),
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
        border: Border.all(color: AppTheme.primaryLightMaroon.withOpacity(0.3)),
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
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.search_off_rounded, size: 64, color: AppTheme.textSecondary.withOpacity(0.5)),
          const SizedBox(height: 12),
          const Text(
            'Menu tidak ditemukan',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: AppTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Coba cari dengan kata kunci lain atau pilih kategori Semua.',
            style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
          ),
        ],
      ),
    );
  }

  /// Floating Cart Summary Bar (Tampil di bagian bawah)
  Widget _buildFloatingCartBar() {
    return Container(
      color: Colors.transparent,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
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
                    color: Colors.white.withOpacity(0.18),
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
                    constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
                    child: Center(
                      child: Text(
                        '$_totalCartItems',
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
                    '$_totalCartItems MENU TERPILIH',
                    style: const TextStyle(
                      color: Color(0xFFFFCDD2),
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    CurrencyFormatter.formatRupiah(_totalCartPrice),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),

            // Tombol "Lihat Keranjang ->"
            ElevatedButton(
              onPressed: () {
                // Notifikasi buka keranjang (akan terhubung dengan fitur Orang 4: cart_screen.dart)
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Membuka Keranjang Belanja...'),
                    duration: Duration(seconds: 1),
                  ),
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.pureWhite,
                foregroundColor: AppTheme.primaryMaroon,
                elevation: 0,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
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
    );
  }

  /// Bottom Navigation Bar (Menu & Checkout)
  Widget _buildBottomNav() {
    return BottomNavigationBar(
      currentIndex: _currentNavIndex,
      onTap: (index) {
        setState(() => _currentNavIndex = index);
      },
      selectedItemColor: AppTheme.primaryMaroon,
      unselectedItemColor: AppTheme.textSecondary,
      items: const [
        BottomNavigationBarItem(
          icon: Icon(Icons.restaurant_menu_rounded),
          label: 'Menu',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.shopping_bag_outlined),
          label: 'Checkout',
        ),
      ],
    );
  }

  /// Dialog Filter Kategori Cepat
  void _showFilterDialog() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Filter Kategori Menu',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: ['Semua', 'Makanan Berat', 'Camilan', 'Minuman Kopi', 'Minuman Segar']
                    .map((cat) => ChoiceChip(
                          label: Text(cat),
                          selected: _selectedCategory == cat,
                          selectedColor: AppTheme.primaryMaroon,
                          labelStyle: TextStyle(
                            color: _selectedCategory == cat ? Colors.white : AppTheme.textPrimary,
                          ),
                          onSelected: (selected) {
                            if (selected) {
                              setState(() => _selectedCategory = cat);
                              Navigator.pop(context);
                            }
                          },
                        ))
                    .toList(),
              ),
            ],
          ),
        );
      },
    );
  }
}
