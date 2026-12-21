// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../data/menu_model.dart';

/// Ubah teks menjadi Title Case: "nasi goreng" -> "Nasi Goreng".
/// Tanda kurung di depan kata ikut ditangani: "(isi 4)" -> "(Isi 4)".
String _toTitleCase(String text) {
  return text
      .trim()
      .split(RegExp(r'\s+'))
      .map((word) {
        final i = word.indexOf(RegExp(r'[A-Za-z]'));
        if (i < 0) return word;
        return word.substring(0, i) +
            word[i].toUpperCase() +
            word.substring(i + 1).toLowerCase();
      })
      .join(' ');
}

/// Model representasi item menu untuk Katalog Pengunjung
class MenuItemData {
  final String id;
  final String name;
  final String category; // 'makanan' atau 'minuman'
  final String
  categoryDetail; // 'Makanan Berat', 'Camilan', 'Minuman Kopi', 'Minuman Segar'
  final int price;
  final int? originalPrice;
  final String description;
  final String imageUrl;
  // rating & reviewCount tidak ditampilkan di kartu. Dipertahankan agar
  // kode lain yang masih mengisinya tidak error.
  final double rating;
  final int reviewCount;
  final String? badge; // 'Terlaris', 'Level 1-5', 'Signature', dsb.
  final bool isAvailable;

  const MenuItemData({
    required this.id,
    required this.name,
    required this.category,
    required this.categoryDetail,
    required this.price,
    this.originalPrice,
    required this.description,
    required this.imageUrl,
    this.rating = 4.8,
    this.reviewCount = 100,
    this.badge,
    this.isAvailable = true,
  });

  /// Konversi dari [MenuModel] milik Orang 2/7 ke data tampilan katalog pengunjung
  factory MenuItemData.fromMenuModel(MenuModel menu, {String? categoryDetail}) {
    final rawCat = menu.category.toLowerCase();
    final isDrink = rawCat.contains('minum') || rawCat.contains('kopi');
    return MenuItemData(
      id: (menu.id ?? menu.name.hashCode).toString(),
      name: menu.name,
      category: isDrink ? 'minuman' : 'makanan',
      categoryDetail:
          categoryDetail ??
          (menu.category.isNotEmpty
              ? menu.category
              : (isDrink ? 'Minuman Kopi' : 'Makanan Berat')),
      price: menu.price.round(),
      description: '',
      imageUrl: menu.imageUrl ?? '',
      isAvailable: menu.isAvailable,
    );
  }

  bool get isDrink => category.toLowerCase() == 'minuman';

  /// Nama untuk ditampilkan (Title Case otomatis)
  String get displayName => _toTitleCase(name);
}

/// Widget Kartu Menu Pengunjung
/// Sesuai dengan desain UI Konyoha Mobile App (PBL - Orang 3)
class MenuCard extends StatelessWidget {
  final MenuItemData item;
  final int quantity;
  final VoidCallback? onTap;
  final VoidCallback? onAdd;
  final VoidCallback? onIncrement;
  final VoidCallback? onDecrement;

  const MenuCard({
    super.key,
    required this.item,
    this.quantity = 0,
    this.onTap,
    this.onAdd,
    this.onIncrement,
    this.onDecrement,
  });

  static const double _imageSize = 95;

  /// Subteks seragam sesuai kategori
  String get _subtitle => item.isDrink
      ? 'Bisa pilih Hot / Ice & takaran gula'
      : 'Menu spesial racikan Konyoha Cafe.';

  @override
  Widget build(BuildContext context) {
    final available = item.isAvailable;
    final inCart = quantity > 0 && available;

    return Opacity(
      opacity: available ? 1.0 : 0.65,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
        decoration: BoxDecoration(
          color: AppTheme.pureWhite,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: inCart
                ? AppTheme.cartBarMaroon.withValues(alpha: 0.45)
                : AppTheme.borderGrey.withValues(alpha: 0.6),
            width: inCart ? 1.2 : 1,
          ),
          boxShadow: const [
            BoxShadow(
              color: Color(0x0A000000),
              blurRadius: 10,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: available ? (onTap ?? onAdd) : null,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildImageSection(),
                  const SizedBox(width: 12),
                  Expanded(
                    // Tinggi minimal sama dengan foto, sehingga baris harga
                    // selalu berada di bagian bawah kartu
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: _imageSize),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _buildInfoSection(),
                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: _buildPriceRow(),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Nama menu + subteks singkat
  Widget _buildInfoSection() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          item.displayName,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: AppTheme.textPrimary, // #1E1E1E
            height: 1.25,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          _subtitle,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 12,
            color: AppTheme.textSecondary,
            height: 1.3,
          ),
        ),
      ],
    );
  }

  /// Harga di kiri, tombol aksi di kanan
  Widget _buildPriceRow() {
    final hasDiscount =
        item.originalPrice != null && item.originalPrice! > item.price;

    return Row(
      children: [
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Mengecil otomatis di layar sempit agar tidak terpotong
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  CurrencyFormatter.formatRupiah(item.price),
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.cartBarMaroon,
                  ),
                ),
              ),
              if (hasDiscount)
                Text(
                  CurrencyFormatter.formatRupiah(item.originalPrice),
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppTheme.textSecondary,
                    decoration: TextDecoration.lineThrough,
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        _buildActionButton(),
      ],
    );
  }

  /// Bagian Foto / Gambar Menu
  Widget _buildImageSection() {
    final badgeText = !item.isAvailable ? 'Habis' : item.badge;
    final hasImage = item.imageUrl.trim().isNotEmpty;

    return Stack(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: SizedBox(
            width: _imageSize,
            height: _imageSize,
            child: !hasImage
                ? _buildFallbackThumbnail()
                : Image.network(
                    item.imageUrl,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) =>
                        _buildFallbackThumbnail(),
                    loadingBuilder: (context, child, loadingProgress) {
                      if (loadingProgress == null) return child;
                      return Container(
                        color: const Color(0xFFF5F5F5),
                        child: const Center(
                          child: SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppTheme.cartBarMaroon,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ),

        // Badge di atas gambar
        if (badgeText != null && badgeText.isNotEmpty)
          Positioned(
            top: 6,
            left: 6,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2.5),
              decoration: BoxDecoration(
                color: !item.isAvailable
                    ? const Color(0xFF424242)
                    : badgeText == 'Terlaris'
                    ? AppTheme.cartBarMaroon
                    : (badgeText == 'Signature'
                          ? AppTheme.primaryDarkMaroon
                          : const Color(0xFF8B4513)),
                borderRadius: BorderRadius.circular(6),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x33000000),
                    blurRadius: 3,
                    offset: Offset(0, 1),
                  ),
                ],
              ),
              child: Text(
                badgeText,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 9,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.2,
                ),
              ),
            ),
          ),
      ],
    );
  }

  /// Placeholder saat foto kosong / gagal dimuat
  Widget _buildFallbackThumbnail() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppTheme.placeholderWarmStart, AppTheme.placeholderWarmEnd],
        ),
      ),
      child: Center(
        child: Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.75),
            shape: BoxShape.circle,
            boxShadow: const [
              BoxShadow(
                color: Color(0x1A7A1323),
                blurRadius: 8,
                offset: Offset(0, 3),
              ),
            ],
          ),
          child: Icon(
            item.isDrink
                ? Icons.local_cafe_rounded
                : Icons.restaurant_rounded,
            color: AppTheme.cartBarMaroon,
            size: 28,
          ),
        ),
      ),
    );
  }

  /// Tombol Tambah, Kontrol Quantity (- 1 +), atau Label Stok Habis
  Widget _buildActionButton() {
    if (!item.isAvailable) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: const Color(0xFFEEEEEE),
          borderRadius: BorderRadius.circular(20),
        ),
        child: const Text(
          'Stok Habis',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: AppTheme.textSecondary,
          ),
        ),
      );
    }

    if (quantity > 0) {
      return Container(
        decoration: BoxDecoration(
          color: const Color(0xFFF8F5F5),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppTheme.borderGrey, width: 0.8),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Tombol Kurang (-)
            InkWell(
              onTap: onDecrement,
              borderRadius: BorderRadius.circular(16),
              child: Container(
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  color: AppTheme.pureWhite,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppTheme.borderGrey, width: 0.8),
                ),
                child: const Icon(
                  Icons.remove,
                  size: 14,
                  color: AppTheme.cartBarMaroon,
                ),
              ),
            ),

            // Angka Jumlah
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: Text(
                '$quantity',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textPrimary,
                ),
              ),
            ),

            // Tombol Tambah (+)
            InkWell(
              onTap: onIncrement ?? onAdd,
              borderRadius: BorderRadius.circular(16),
              child: Container(
                width: 26,
                height: 26,
                decoration: const BoxDecoration(
                  color: AppTheme.cartBarMaroon,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.add, size: 14, color: Colors.white),
              ),
            ),
          ],
        ),
      );
    }

    // Tombol kapsul "+ Tambah"
    return Material(
      color: AppTheme.cartBarRose,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onAdd ?? onTap,
        borderRadius: BorderRadius.circular(20),
        child: const Padding(
          padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.add_rounded, size: 16, color: AppTheme.cartBarMaroon),
              SizedBox(width: 3),
              Text(
                'Tambah',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.cartBarMaroon,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}