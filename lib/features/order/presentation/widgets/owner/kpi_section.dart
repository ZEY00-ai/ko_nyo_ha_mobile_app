import 'package:flutter/material.dart';
import 'package:ko_nyo_ha_mobile_app/core/theme/app_theme.dart';

import 'dashboard_common.dart';

const _costRatio = 0.42; // estimasi HPP = 42% dari harga jual

/// Empat kartu ringkasan: omset, transaksi, laba kotor, dan metode bayar.
class KpiSection extends StatelessWidget {
  final List<Map<String, dynamic>> orders;
  final List<Map<String, dynamic>> previousOrders;
  final String periodLabel;
  final String comparisonLabel;

  const KpiSection({
    super.key,
    required this.orders,
    required this.previousOrders,
    required this.periodLabel,
    required this.comparisonLabel,
  });

  @override
  Widget build(BuildContext context) {
    final revenue = orders.fold<int>(0, (s, o) => s + orderTotal(o));
    final previous = previousOrders.fold<int>(0, (s, o) => s + orderTotal(o));
    final growth = previous > 0 ? (revenue - previous) / previous * 100 : null;
    final count = orders.length;
    final average = count == 0 ? 0 : (revenue / count).round();
    final profit = (revenue * (1 - _costRatio)).round();
    final up = (growth ?? 0) >= 0;

    return Column(
      children: [
        _row(
          _StatCard(
            icon: Icons.account_balance_wallet_outlined,
            title: 'OMSET ${periodLabel.toUpperCase()}',
            value: rupiah(revenue),
            subtitle: growth == null
                ? comparisonLabel
                : '$comparisonLabel ${rupiah(previous)}',
            badge: growth == null
                ? null
                : '${up ? '↗' : '↘'} ${growth.abs().toStringAsFixed(1)}%',
            badgeBackground: up ? const Color(0xFFEAF7F0) : dangerSoft,
            badgeColor: up ? AppTheme.successColor : AppTheme.errorColor,
          ),
          _StatCard(
            icon: Icons.receipt_long_outlined,
            title: 'TOTAL TRANSAKSI',
            value: '$count Pesanan',
            subtitle: 'Rata-rata ${rupiah(average)}/order',
            badge: '$count Struk',
            badgeBackground: indigoSoft,
            badgeColor: indigo,
          ),
        ),
        const SizedBox(height: 10),
        _row(
          _StatCard(
            icon: Icons.savings_outlined,
            title: 'LABA KOTOR EST.',
            value: rupiah(profit),
            subtitle: 'HPP Bahan: ${rupiah(revenue - profit)}',
            badge: 'Margin ${((1 - _costRatio) * 100).round()}%',
          ),
          _paymentCard(),
        ),
      ],
    );
  }

  Widget _row(Widget left, Widget right) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(child: left),
      const SizedBox(width: 10),
      Expanded(child: right),
    ],
  );

  Widget _paymentCard() {
    final total = orders.length;
    final qris = orders.where((o) {
      final method = (o['payment_method'] ?? '').toString().toLowerCase();
      return method.contains('qris');
    }).length;
    final qrisPct = total == 0 ? 0 : (qris / total * 100).round();
    final cashPct = total == 0 ? 0 : 100 - qrisPct;

    return _StatCard(
      icon: Icons.qr_code_2,
      title: 'METODE BAYAR',
      value: 'QRIS $qrisPct%',
      subtitle: 'Tunai $cashPct%',
      badge: 'Non-Tunai Dominan',
      badgeBackground: indigoSoft,
      badgeColor: indigo,
      footer: DashboardBar(qrisPct / 100, height: 6),
    );
  }
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;
  final String subtitle;
  final String? badge;
  final Color badgeBackground;
  final Color badgeColor;
  final Widget? footer;

  const _StatCard({
    required this.icon,
    required this.title,
    required this.value,
    required this.subtitle,
    this.badge,
    this.badgeBackground = const Color(0xFFEAF7F0),
    this.badgeColor = AppTheme.successColor,
    this.footer,
  });

  @override
  Widget build(BuildContext context) {
    return DashboardCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  color: AppTheme.primaryMaroon.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(7),
                ),
                child: Icon(icon, size: 15, color: AppTheme.primaryMaroon),
              ),
              const SizedBox(width: 4),
              if (badge != null)
                Expanded(
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: DashboardBadge(
                        badge!,
                        background: badgeBackground,
                        foreground: badgeColor,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            title,
            style: textStyle(9, AppTheme.textSecondary, FontWeight.w800),
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: textStyle(17, AppTheme.primaryMaroon, FontWeight.w900),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: textStyle(9.5),
          ),
          if (footer != null) ...[const SizedBox(height: 8), footer!],
        ],
      ),
    );
  }
}
