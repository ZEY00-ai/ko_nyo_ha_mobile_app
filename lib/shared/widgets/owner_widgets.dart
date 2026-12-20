import 'package:flutter/material.dart';

import 'package:ko_nyo_ha_mobile_app/core/theme/app_theme.dart';
import 'package:ko_nyo_ha_mobile_app/core/theme/owner_palette.dart';

/// Kartu putih dengan border tipis, dipakai di layar Owner.
class OwnerCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;

  const OwnerCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(14),
    this.radius = 16,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: AppTheme.borderGrey),
      ),
      child: child,
    );
  }
}

/// Kotak ikon kecil berlatar Soft Blush.
class OwnerIconBox extends StatelessWidget {
  final IconData icon;
  final double size;

  const OwnerIconBox(this.icon, {super.key, this.size = 32});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: OwnerPalette.softBlush,
        borderRadius: BorderRadius.circular(size * 0.3),
      ),
      child: Icon(icon, size: size * 0.55, color: OwnerPalette.deepMaroon),
    );
  }
}

/// Progress bar tipis (nilai 0.0 - 1.0).
class OwnerBar extends StatelessWidget {
  final double value;
  final double height;

  const OwnerBar({super.key, required this.value, this.height = 6});

  @override
  Widget build(BuildContext context) {
    final v = value < 0 ? 0.0 : (value > 1 ? 1.0 : value);
    return ClipRRect(
      borderRadius: BorderRadius.circular(6),
      child: LinearProgressIndicator(
        value: v,
        minHeight: height,
        backgroundColor: OwnerPalette.softBlush,
        color: OwnerPalette.deepMaroon,
      ),
    );
  }
}

/// Label kecil berlatar warna (status, jumlah, dll).
class OwnerPill extends StatelessWidget {
  final String text;
  final Color background;
  final Color foreground;
  final double fontSize;

  const OwnerPill(
    this.text, {
    super.key,
    required this.background,
    required this.foreground,
    this.fontSize = 10,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: fontSize,
          fontWeight: FontWeight.w800,
          color: foreground,
        ),
      ),
    );
  }
}

/// Foto menu. Tanpa foto / gagal dimuat: ikon placeholder per kategori
/// (restaurant untuk makanan, local_cafe untuk minuman).
class MenuThumb extends StatelessWidget {
  final String? imageUrl;
  final String category;
  final double size;
  final bool dimmed;

  const MenuThumb({
    super.key,
    this.imageUrl,
    required this.category,
    this.size = 56,
    this.dimmed = false,
  });

  @override
  Widget build(BuildContext context) {
    final isDrink = category.trim().toLowerCase() == 'minuman';
    final fallback = Container(
      width: size,
      height: size,
      color: OwnerPalette.softBlush,
      child: Icon(
        isDrink ? Icons.local_cafe : Icons.restaurant,
        size: size * 0.4,
        color: OwnerPalette.deepMaroon,
      ),
    );
    final url = (imageUrl ?? '').trim();

    return ClipRRect(
      borderRadius: BorderRadius.circular(size * 0.2),
      child: Opacity(
        opacity: dimmed ? 0.5 : 1,
        child: url.isEmpty
            ? fallback
            : Image.network(
                url,
                width: size,
                height: size,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => fallback,
              ),
      ),
    );
  }
}