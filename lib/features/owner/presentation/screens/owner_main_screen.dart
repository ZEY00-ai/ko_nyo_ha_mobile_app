import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:ko_nyo_ha_mobile_app/app.dart';
import 'package:ko_nyo_ha_mobile_app/core/theme/app_theme.dart';
import 'package:ko_nyo_ha_mobile_app/core/theme/owner_palette.dart';
import 'package:ko_nyo_ha_mobile_app/features/auth/presentation/providers/auth_provider.dart';
import 'package:ko_nyo_ha_mobile_app/features/auth/presentation/screens/login_screen.dart';
import 'package:ko_nyo_ha_mobile_app/features/menu/presentation/screens/manage_menu_screen.dart';
import 'package:ko_nyo_ha_mobile_app/features/order/presentation/screens/owner_dashboard_screen.dart';
import 'package:ko_nyo_ha_mobile_app/shared/widgets/owner_widgets.dart';
import 'package:ko_nyo_ha_mobile_app/shared/widgets/staff_navbar.dart';

/// Halaman utama Owner: satu header (KoNyoHa / Owner + tombol Keluar),
/// 2 tab, dan Floating Pill Navbar.
class OwnerMainScreen extends StatefulWidget {
  /// 0 = Manajemen Menu, 1 = Dashboard Owner.
  final int initialIndex;

  /// Nama owner untuk sapaan di dashboard (opsional).
  final String? ownerName;

  const OwnerMainScreen({super.key, this.initialIndex = 1, this.ownerName});

  @override
  State<OwnerMainScreen> createState() => _OwnerMainScreenState();
}

class _OwnerMainScreenState extends State<OwnerMainScreen> {
  late int _index = widget.initialIndex;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: OwnerPalette.warmOffWhite,
      extendBody: true,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            const _OwnerHeader(),
            Expanded(
              child: IndexedStack(
                index: _index,
                children: [
                  const ManageMenuScreen(),
                  OwnerDashboardScreen(ownerName: widget.ownerName),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: StaffNavbar(
        currentIndex: _index,
        onTap: (i) => setState(() => _index = i),
        items: const [
          StaffNavItem(
            icon: Icons.restaurant_menu_outlined,
            activeIcon: Icons.restaurant_menu,
            label: 'Manajemen Menu',
          ),
          StaffNavItem(
            icon: Icons.dashboard_outlined,
            activeIcon: Icons.dashboard,
            label: 'Dashboard Owner',
          ),
        ],
      ),
    );
  }
}

class _OwnerHeader extends ConsumerWidget {
  const _OwnerHeader();

  Future<void> _confirmLogout(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppTheme.pureWhite,
        title: const Text('Keluar dari akun Owner?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppTheme.cartBarMaroon,
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Ya, Keluar'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    // Diambil sebelum logout, karena layar ini akan dibuang
    final navigator = Navigator.of(context, rootNavigator: true);
    final auth = ref.read(authProvider.notifier);

    try {
      await auth.logout();
    } catch (e) {
      debugPrint('Logout: $e');
    }

    // Susunan baru: AppHome lalu LoginScreen. Tombol Back dari login
    // menuju menu pengunjung, bukan ke dashboard.
    navigator.pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const AppHome()),
      (route) => false,
    );
    navigator.push(
      MaterialPageRoute(
        builder: (_) => const LoginScreen(closeOnSuccess: true),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Row(
        children: [
          const OwnerIconBox(Icons.storefront_rounded, size: 44),
          const SizedBox(width: 10),
          const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'KoNyoHa',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w900,
                  color: OwnerPalette.deepMaroon,
                ),
              ),
              Text(
                'Owner',
                style: TextStyle(fontSize: 11.5, color: AppTheme.textSecondary),
              ),
            ],
          ),
          const Spacer(),
          Material(
            color: AppTheme.cartBarRose,
            borderRadius: BorderRadius.circular(24),
            child: InkWell(
              borderRadius: BorderRadius.circular(24),
              onTap: () => _confirmLogout(context, ref),
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.logout_rounded,
                      size: 18,
                      color: AppTheme.cartBarMaroon,
                    ),
                    SizedBox(width: 6),
                    Text(
                      'Keluar',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.cartBarMaroon,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}