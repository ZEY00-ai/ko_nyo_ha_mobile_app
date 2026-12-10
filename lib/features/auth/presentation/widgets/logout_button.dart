import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_theme.dart';
import '../providers/auth_provider.dart';

// Tombol logout dengan konfirmasi. Bisa dipasang di dashboard mana saja.
class LogoutButton extends ConsumerWidget {
  const LogoutButton({super.key, this.color});

  // Warna ikon (misalnya putih kalau dipasang di atas banner gelap)
  final Color? color;

  Future<void> _logout(BuildContext context, WidgetRef ref) async {
    final navigator = Navigator.of(context);

    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Keluar?'),
        content: const Text('Kamu harus login lagi untuk membuka dashboard.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              'Keluar',
              style: TextStyle(color: AppTheme.errorColor),
            ),
          ),
        ],
      ),
    );
    if (confirm != true) return;

    await ref.read(authProvider.notifier).logout();

    // Tutup halaman yang masih terbuka di atas dashboard (kalau ada)
    navigator.popUntil((route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return IconButton(
      tooltip: 'Keluar',
      visualDensity: VisualDensity.compact,
      icon: Icon(Icons.logout, size: 20, color: color),
      onPressed: () => _logout(context, ref),
    );
  }
}