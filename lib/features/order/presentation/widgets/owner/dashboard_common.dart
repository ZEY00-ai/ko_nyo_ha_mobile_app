import 'package:flutter/material.dart';
import 'package:ko_nyo_ha_mobile_app/core/theme/app_theme.dart';

/// Warna, helper, dan widget kecil yang dipakai semua bagian dashboard.
const dangerSoft = Color(0xFFFEE2E2);
const indigo = Color(0xFF4F46E5);
const indigoSoft = Color(0xFFEEF2FF);

int toInt(dynamic v) =>
    v is num ? v.toInt() : int.tryParse(v?.toString() ?? '') ?? 0;

int orderTotal(Map<String, dynamic> o) => toInt(
  o['total_price'] ?? o['total_amount'] ?? o['total'] ?? o['grand_total'],
);

DateTime? orderDate(Map<String, dynamic> o) =>
    DateTime.tryParse(o['created_at']?.toString() ?? '')?.toLocal();

String rupiah(int amount) {
  final digits = amount.abs().toString().replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+$)'),
    (_) => '.',
  );
  return '${amount < 0 ? '-' : ''}Rp $digits';
}

TextStyle textStyle(
  double size, [
  Color color = AppTheme.textSecondary,
  FontWeight? weight,
]) => TextStyle(fontSize: size, color: color, fontWeight: weight);

class DashboardCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;

  const DashboardCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(12),
  });

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: padding,
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: AppTheme.borderGrey),
    ),
    child: child,
  );
}

class DashboardBadge extends StatelessWidget {
  final String text;
  final Color background;
  final Color foreground;
  final double fontSize;
  final double radius;

  const DashboardBadge(
    this.text, {
    super.key,
    this.background = dangerSoft,
    this.foreground = AppTheme.errorColor,
    this.fontSize = 9,
    this.radius = 6,
  });

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: background,
      borderRadius: BorderRadius.circular(radius),
    ),
    child: Text(text, style: textStyle(fontSize, foreground, FontWeight.w800)),
  );
}

class DashboardBar extends StatelessWidget {
  final double value;
  final double height;

  const DashboardBar(this.value, {super.key, this.height = 5});

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(4),
    child: LinearProgressIndicator(
      value: value,
      minHeight: height,
      backgroundColor: const Color(0xFFE5E7EB),
      color: AppTheme.primaryMaroon,
    ),
  );
}
