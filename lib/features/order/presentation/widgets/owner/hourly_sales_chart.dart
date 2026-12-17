import 'package:flutter/material.dart';
import 'package:ko_nyo_ha_mobile_app/core/theme/app_theme.dart';

import 'dashboard_common.dart';

const _firstHour = 9;
const _lastHour = 21;
const _chartHeight = 86.0;
const _orange = Color(0xFFF59E0B);

/// Grafik penjualan per jam dengan dua jam tersibuk.
class HourlySalesChart extends StatelessWidget {
  final List<Map<String, dynamic>> orders;

  const HourlySalesChart({super.key, required this.orders});

  String _shortRp(num v) {
    if (v >= 1000000) return 'Rp ${(v / 1000000).toStringAsFixed(1)}jt';
    if (v >= 1000) return 'Rp ${(v / 1000).round()}rb';
    return 'Rp ${v.round()}';
  }

  @override
  Widget build(BuildContext context) {
    const count = _lastHour - _firstHour + 1;
    final sales = List<double>.filled(count, 0);
    for (final o in orders) {
      final t = orderDate(o);
      if (t == null || t.hour < _firstHour || t.hour > _lastHour) continue;
      sales[t.hour - _firstHour] += orderTotal(o);
    }

    final ranked = List<int>.generate(count, (i) => i)
      ..sort((a, b) => sales[b].compareTo(sales[a]));
    final maxSales = sales[ranked[0]];
    final peak = maxSales > 0 ? ranked[0] : -1;
    final second = sales[ranked[1]] > 0 ? ranked[1] : -1;
    final faded = AppTheme.primaryMaroon.withOpacity(0.14);

    return DashboardCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Tren Penjualan per Jam',
                    style: textStyle(14, AppTheme.textPrimary, FontWeight.w800),
                  ),
                  Text(
                    'Jam operasional 09.00 - 21.00 WIB',
                    style: textStyle(10),
                  ),
                ],
              ),
              DashboardBadge(
                peak >= 0 ? '${_firstHour + peak}:00 Sibuk' : 'Belum ada data',
                radius: 10,
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (peak >= 0)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppTheme.primaryMaroon.withOpacity(0.06),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                'Peak pkl ${_firstHour + peak}:00: ${_shortRp(sales[peak])}'
                '${second >= 0 ? '  •  Puncak ke-2 pkl ${_firstHour + second}:00: ${_shortRp(sales[second])}' : ''}',
                style: textStyle(10, AppTheme.textPrimary),
              ),
            ),
          const SizedBox(height: 10),
          SizedBox(
            height: _chartHeight + 18,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: List.generate(count, (i) {
                final height = maxSales == 0
                    ? 4.0
                    : (sales[i] / maxSales * _chartHeight).clamp(
                        4.0,
                        _chartHeight,
                      );
                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Container(
                          height: height,
                          decoration: BoxDecoration(
                            color: i == peak
                                ? AppTheme.primaryMaroon
                                : i == second
                                ? _orange
                                : faded,
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(4),
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${_firstHour + i}'.padLeft(2, '0'),
                          style: textStyle(8),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              _legend(AppTheme.primaryMaroon, 'Siang Ramai'),
              _legend(_orange, 'Malam Ramai'),
              _legend(faded, 'Normal'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _legend(Color color, String label) => Padding(
    padding: const EdgeInsets.only(right: 12),
    child: Row(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 4),
        Text(label, style: textStyle(9)),
      ],
    ),
  );
}
