import 'package:flutter/material.dart';
import 'package:ko_nyo_ha_mobile_app/core/theme/app_theme.dart';
import 'package:ko_nyo_ha_mobile_app/features/menu/data/menu_model.dart';

class ManageMenuCard extends StatelessWidget {
  final MenuModel menu;
  final ValueChanged<bool> onToggleAvailable;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const ManageMenuCard({
    super.key,
    required this.menu,
    required this.onToggleAvailable,
    required this.onEdit,
    required this.onDelete,
  });

  static const Color _mintSoft = Color(0xFFEAF7F0);
  static const Color _mintText = AppTheme.successColor;
  static const Color _dangerSoft = Color(0xFFFEE2E2);
  static const Color _dangerText = AppTheme.errorColor;

  String _formatRupiah(double amount) {
    final intAmount = amount.round();
    final digits = intAmount.abs().toString();
    final buf = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) buf.write('.');
      buf.write(digits[i]);
    }
    return '${intAmount < 0 ? '-' : ''}Rp ${buf.toString()}';
  }

  @override
  Widget build(BuildContext context) {
    final available = menu.isAvailable;
    final imageUrl = (menu.imageUrl ?? '').trim();

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.borderGrey),
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Thumbnail + Fallback Icon
              Stack(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: imageUrl.isNotEmpty
                        ? Image.network(
                            imageUrl,
                            width: 68,
                            height: 68,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => _fallbackThumb(),
                          )
                        : _fallbackThumb(),
                  ),
                  if (!available)
                    Positioned(
                      top: 4,
                      left: 4,
                      child: _pill('HABIS', _dangerText, Colors.white),
                    ),
                ],
              ),
              const SizedBox(width: 10),

              // Nama, Kategori, Deskripsi & Status
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      menu.category.toUpperCase(),
                      style: const TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w700,
                        color: Colors.black45,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      menu.name,
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    if (menu.description.trim().isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        menu.description,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ],
                    const SizedBox(height: 6),
                    _pill(
                      available ? '• Kasir Aktif' : '• Tidak Tersedia',
                      available ? _mintSoft : _dangerSoft,
                      available ? _mintText : _dangerText,
                    ),
                  ],
                ),
              ),

              // Switch Cepat is_available
              Transform.scale(
                scale: 0.85,
                child: Switch(
                  value: available,
                  activeThumbColor: Colors.white,
                  activeTrackColor: AppTheme.primaryMaroon,
                  onChanged: onToggleAvailable,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Bar Harga & Aksi Edit / Hapus
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFFF8F9FA),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Harga Jual Kasir',
                      style: TextStyle(
                        fontSize: 9.5,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                    Text(
                      _formatRupiah(menu.price),
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                        color: AppTheme.primaryMaroon,
                      ),
                    ),
                  ],
                ),
                Row(
                  children: [
                    ElevatedButton.icon(
                      onPressed: onEdit,
                      icon: const Icon(Icons.edit_outlined, size: 15),
                      label: const Text(
                        'Edit',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primaryMaroon,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    IconButton(
                      tooltip: 'Hapus menu',
                      onPressed: onDelete,
                      icon: const Icon(
                        Icons.delete_outline,
                        color: _dangerText,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _fallbackThumb() {
    return Container(
      width: 68,
      height: 68,
      color: AppTheme.primaryMaroon.withValues(alpha: 0.08),
      child: const Icon(Icons.restaurant, color: AppTheme.primaryMaroon),
    );
  }

  Widget _pill(String text, Color bg, Color fg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        text,
        style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w800, color: fg),
      ),
    );
  }
}
