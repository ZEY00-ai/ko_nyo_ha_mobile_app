import 'package:flutter/material.dart';
import 'package:ko_nyo_ha_mobile_app/core/theme/app_theme.dart';

import 'dashboard_common.dart';

/// Tiga menu terlaris berdasarkan jumlah porsi.
class TopMenuSection extends StatelessWidget {
  final List<Map<String, dynamic>> items;

  const TopMenuSection({super.key, required this.items});

  List<({String name, String image, int qty, int revenue})> _topMenus() {
    final result =
        <String, ({String name, String image, int qty, int revenue})>{};
    for (final item in items) {
      final name = (item['menu_name'] ?? '').toString();
      if (name.isEmpty) continue;

      final qty = toInt(item['qty'] ?? 1);
      final old = result[name];
      result[name] = (
        name: name,
        image: (item['image_url'] ?? '').toString(),
        qty: (old?.qty ?? 0) + qty,
        revenue: (old?.revenue ?? 0) + qty * toInt(item['price']),
      );
    }
    final sorted = result.values.toList()
      ..sort((a, b) => b.qty.compareTo(a.qty));
    return sorted.take(3).toList();
  }

  @override
  Widget build(BuildContext context) {
    final top = _topMenus();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Top Menu Terlaris',
              style: textStyle(15, AppTheme.textPrimary, FontWeight.w800),
            ),
            Text(
              'Lihat Semua',
              style: textStyle(11, AppTheme.primaryMaroon, FontWeight.w700),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (top.isEmpty)
          DashboardCard(
            padding: const EdgeInsets.symmetric(vertical: 24),
            child: Center(
              child: Text(
                'Belum ada penjualan pada periode ini.',
                style: textStyle(11.5),
              ),
            ),
          ),
        for (final menu in top)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: DashboardCard(
              padding: const EdgeInsets.all(10),
              child: Row(
                children: [
                  _thumbnail(menu.image),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          menu.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textStyle(
                            13,
                            AppTheme.textPrimary,
                            FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Kontribusi ${rupiah(menu.revenue)}',
                          style: textStyle(10),
                        ),
                        const SizedBox(height: 6),
                        DashboardBar(menu.qty / top.first.qty),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  DashboardBadge('${menu.qty} Porsi', fontSize: 9.5, radius: 8),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _thumbnail(String url) {
    final fallback = Container(
      width: 50,
      height: 50,
      color: AppTheme.primaryMaroon.withOpacity(0.08),
      child: const Icon(
        Icons.restaurant,
        size: 18,
        color: AppTheme.primaryMaroon,
      ),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: url.isEmpty
          ? fallback
          : Image.network(
              url,
              width: 50,
              height: 50,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => fallback,
            ),
    );
  }
}
