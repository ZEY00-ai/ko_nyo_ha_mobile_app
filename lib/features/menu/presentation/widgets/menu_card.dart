// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/currency_formatter.dart';

/// Model representasi item menu untuk Katalog Pengunjung
class MenuItemData {
  final String id;
  final String name;
  final String category; // 'makanan' atau 'minuman'
  final String categoryDetail; // 'Makanan Berat', 'Camilan', 'Minuman Kopi', 'Minuman Segar'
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

  bool get isDrink => category.toLowerCase() == 'minuman';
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
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
      decoration: BoxDecoration(
        color: AppTheme.pureWhite,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.borderGrey.withOpacity(0.6), width: 1),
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
          onTap: onTap ?? onAdd,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 1. Gambar Menu + Badge (Terlaris / Signature / dsb.)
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

                      // Nama Menu
                      Text(
                        item.name,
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
                        item.description,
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
                          Column(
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
                                  CurrencyFormatter.formatRupiah(item.originalPrice),
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: AppTheme.textSecondary,
                                    decoration: TextDecoration.lineThrough,
                                  ),
                                ),
                            ],
                          ),

                          // Tombol Tambah / Counter Jumlah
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
    );
  }

  /// Bagian Foto / Gambar Menu
  Widget _buildImageSection() {
    return Stack(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Container(
            width: 95,
            height: 95,
            color: const Color(0xFFF1F1F1),
            child: Image.network(
              item.imageUrl,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) {
                return Container(
                  color: const Color(0xFFF3ECEC),
                  child: Center(
                    child: Icon(
                      item.isDrink ? Icons.local_cafe_rounded : Icons.restaurant_rounded,
                      color: AppTheme.primaryMaroon.withOpacity(0.5),
                      size: 36,
                    ),
                  ),
                );
              },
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

        // Badge di atas gambar (misal: Terlaris / Level 1-5 / Signature)
        if (item.badge != null && item.badge!.isNotEmpty)
          Positioned(
            top: 6,
            left: 6,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2.5),
              decoration: BoxDecoration(
                color: item.badge == 'Terlaris'
                    ? AppTheme.primaryMaroon
                    : (item.badge == 'Signature'
                        ? const Color(0xFF4A0013)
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
                item.badge!,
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

  /// Tombol Tambah atau Kontrol Quantity (- 1 +)
  Widget _buildActionButton() {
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
                child: const Icon(
                  Icons.add,
                  size: 14,
                  color: Colors.white,
                ),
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
            Icon(
              Icons.add_rounded,
              size: 16,
              color: AppTheme.primaryMaroon,
            ),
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
