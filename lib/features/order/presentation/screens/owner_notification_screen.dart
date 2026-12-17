import 'package:flutter/material.dart';
import 'package:ko_nyo_ha_mobile_app/core/theme/app_theme.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../widgets/owner/dashboard_common.dart';

/// Notifikasi owner: 20 pesanan terbaru dari tabel orders.
class OwnerNotificationScreen extends StatefulWidget {
  const OwnerNotificationScreen({super.key});

  @override
  State<OwnerNotificationScreen> createState() =>
      _OwnerNotificationScreenState();
}

class _OwnerNotificationScreenState extends State<OwnerNotificationScreen> {
  late Future<List<Map<String, dynamic>>> _orders = _fetch();

  Future<List<Map<String, dynamic>>> _fetch() async {
    return await Supabase.instance.client
        .from('orders')
        .select()
        .order('created_at', ascending: false)
        .limit(20);
  }

  Future<void> _refresh() async {
    final next = _fetch();
    setState(() {
      _orders = next;
    });
    await next;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundWhite,
      appBar: AppBar(title: const Text('Notifikasi')),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _orders,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Gagal memuat: ${snapshot.error}'));
          }
          final orders = snapshot.data ?? const [];
          if (orders.isEmpty) {
            return const Center(child: Text('Belum ada notifikasi.'));
          }
          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView.builder(
              itemCount: orders.length,
              itemBuilder: (context, i) => _tile(orders[i]),
            ),
          );
        },
      ),
    );
  }

  Widget _tile(Map<String, dynamic> order) {
    final date = orderDate(order);
    final time = date == null
        ? ''
        : '${date.day}/${date.month} '
              '${date.hour.toString().padLeft(2, '0')}:'
              '${date.minute.toString().padLeft(2, '0')}';

    return ListTile(
      leading: const Icon(Icons.receipt_long, color: AppTheme.primaryMaroon),
      title: Text('Pesanan dari ${order['customer_name'] ?? 'Pengunjung'}'),
      subtitle: Text(
        '${rupiah(orderTotal(order))} • ${order['status'] ?? 'pending'}',
      ),
      trailing: Text(time, style: textStyle(11)),
    );
  }
}
