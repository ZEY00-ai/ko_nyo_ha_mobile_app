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

  @override
  Widget build(BuildContext context) {
    final available = item.isAvailable;

    return Opacity(
      opacity: available ? 1.0 : 0.65,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
        decoration: BoxDecoration(
          color: AppTheme.pureWhite,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: quantity > 0 && available
                ? AppTheme.primaryMaroon.withValues(alpha: 0.45)
                : AppTheme.borderGrey.withValues(alpha: 0.6),
            width: quantity > 0 && available ? 1.2 : 1,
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
                  // 1. Gambar Menu + Badge (Terlaris / Signature / Habis)
                  _buildImageSection(),

                  const SizedBox(width: 12),

                  // 2. Konten Informasi & Harga Menu
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Rating & Ulasan
                        Row(
                          children: [
                            const Icon(
                              Icons.star_rounded,
                              color: Color(0xFFFFB300),
                              size: 16,
                            ),
                            const SizedBox(width: 3),
                            Text(
                              item.rating.toStringAsFixed(1),
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: AppTheme.textPrimary,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '(${item.reviewCount}+ ulasan)',
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppTheme.textSecondary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),

                        // Nama Menu (Title Case)
                        Text(
                          item.displayName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.textPrimary,
                            letterSpacing: 0.1,
                          ),
                        ),
                        const SizedBox(height: 4),

                        // Deskripsi Singkat
                        Text(
                          item.description.isNotEmpty
                              ? item.description
                              : 'Menu spesial racikan KoNyoHa Cafe.',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppTheme.textSecondary,
                            height: 1.3,
                          ),
                        ),
                        const SizedBox(height: 10),

                        // Baris Harga & Tombol Aksi (Tambah / Counter)
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            // Harga Menu
                            Flexible(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    CurrencyFormatter.formatRupiah(item.price),
                                    style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.bold,
                                      color: AppTheme.primaryMaroon,
                                    ),
                                  ),
                                  if (item.originalPrice != null &&
                                      item.originalPrice! > item.price)
                                    Text(
                                      CurrencyFormatter.formatRupiah(
                                        item.originalPrice,
                                      ),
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

                            // Tombol Tambah / Counter Jumlah / Habis
                            _buildActionButton(),
                          ],
                        ),
                      ],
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

  /// Bagian Foto / Gambar Menu
  Widget _buildImageSection() {
    final badgeText = !item.isAvailable ? 'Habis' : item.badge;
    final hasImage = item.imageUrl.trim().isNotEmpty;

    return Stack(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: SizedBox(
            width: 95,
            height: 95,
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
                              color: AppTheme.primaryMaroon,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ),

        // Badge di atas gambar (Terlaris / Level 1-5 / Signature / Habis)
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
                    ? AppTheme.primaryMaroon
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

  /// Ikon placeholder sesuai kategori menu
  IconData get _placeholderIcon {
    final detail = item.categoryDetail.toLowerCase();
    if (detail.contains('kopi')) return Icons.local_cafe_rounded;
    if (detail.contains('segar') || item.isDrink) {
      return Icons.local_drink_rounded;
    }
    if (detail.contains('camilan')) return Icons.fastfood_rounded;
    return Icons.lunch_dining_rounded;
  }

  /// Placeholder saat foto kosong / gagal dimuat: gradien hangat + ikon kategori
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
            _placeholderIcon,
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
                  color: AppTheme.primaryMaroon,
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
                  color: AppTheme.primaryMaroon,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.add, size: 14, color: Colors.white),
              ),
            ),
          ],
        ),
      );
    }

    // Tampilan tombol "+ Tambah" awal
    return InkWell(
      onTap: onAdd ?? onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: const Color(0xFFF1E9E9),
          borderRadius: BorderRadius.circular(20),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.add_rounded, size: 16, color: AppTheme.primaryMaroon),
            SizedBox(width: 3),
            Text(
              'Tambah',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: AppTheme.primaryMaroon,
              ),
            ),
          ],
        ),
      ),
    );
  }
}