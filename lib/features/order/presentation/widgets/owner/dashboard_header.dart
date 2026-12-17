import 'package:flutter/material.dart';
import 'package:ko_nyo_ha_mobile_app/core/theme/app_theme.dart';

import 'dashboard_common.dart';

const periodLabels = ['Hari Ini', 'Minggu Ini', 'Bulan Ini', 'Custom'];

const _months = [
  'Januari',
  'Februari',
  'Maret',
  'April',
  'Mei',
  'Juni',
  'Juli',
  'Agustus',
  'September',
  'Oktober',
  'November',
  'Desember',
];

class DashboardBanner extends StatelessWidget {
  final String name;

  final VoidCallback onOpenManageMenu;
  final VoidCallback onNotificationTap;

  const DashboardBanner({
    super.key,
    required this.name,
    required this.onOpenManageMenu,
    required this.onNotificationTap,
  });

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final shift = now.hour < 11
        ? 'PAGI'
        : now.hour < 15
        ? 'SIANG'
        : now.hour < 18
        ? 'SORE'
        : 'MALAM';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppTheme.primaryMaroon, AppTheme.primaryDarkMaroon],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              DashboardBadge(
                'TOKO BUKA • SHIFT $shift',
                background: Colors.white.withOpacity(0.18),
                foreground: Colors.white,
              ),
              Text(
                '${now.day} ${_months[now.month - 1]} ${now.year}',
                style: textStyle(10, Colors.white70),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Selamat Datang, $name',
                  style: textStyle(20, Colors.white, FontWeight.w900),
                ),
              ),
              IconButton(
                tooltip: 'Notifikasi',
                onPressed: onNotificationTap,
                icon: const Icon(
                  Icons.notifications_outlined,
                  color: Colors.white,
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            'Pantau Usaha • KONYOHA Indonesian Culinery',
            style: textStyle(11, Colors.white70),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(
                Icons.verified_outlined,
                size: 15,
                color: Colors.white,
              ),
              const SizedBox(width: 6),
              Text(
                'Performa Kasir & Dapur Optimal',
                style: textStyle(11, Colors.white, FontWeight.w700),
              ),
            ],
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: onOpenManageMenu,
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.white,
              side: const BorderSide(color: Colors.white70),
            ),
            icon: const Icon(Icons.restaurant_menu, size: 16),
            label: const Text('Kelola Menu'),
          ),
        ],
      ),
    );
  }
}

class PeriodFilter extends StatelessWidget {
  final int selected;
  final ValueChanged<int> onSelected;

  const PeriodFilter({
    super.key,
    required this.selected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 34,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: periodLabels.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          final active = selected == i;
          return InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: () => onSelected(i),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: active ? AppTheme.primaryMaroon : Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: active ? AppTheme.primaryMaroon : AppTheme.borderGrey,
                ),
              ),
              child: Text(
                periodLabels[i],
                style: textStyle(
                  11.5,
                  active ? Colors.white : AppTheme.textPrimary,
                  FontWeight.w700,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
