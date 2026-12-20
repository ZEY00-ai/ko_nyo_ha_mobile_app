import 'package:flutter/material.dart';

import 'package:ko_nyo_ha_mobile_app/core/theme/app_theme.dart';
import 'package:ko_nyo_ha_mobile_app/core/theme/owner_palette.dart';
import 'package:ko_nyo_ha_mobile_app/features/auth/presentation/widgets/logout_button.dart';
import 'package:ko_nyo_ha_mobile_app/features/menu/presentation/screens/manage_menu_screen.dart';
import 'package:ko_nyo_ha_mobile_app/features/order/presentation/screens/owner_dashboard_screen.dart';
import 'package:ko_nyo_ha_mobile_app/shared/widgets/owner_widgets.dart';
import 'package:ko_nyo_ha_mobile_app/shared/widgets/staff_navbar.dart';

/// Halaman utama Owner: satu header (KoNyoHa / Owner + Logout),
/// 2 tab (Manajemen Menu & Dashboard Owner), dan Floating Pill Navbar.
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

/// Header tunggal Owner: ikon toko marun + "KoNyoHa"/"Owner",
/// tombol logout melingkar di kanan (tanpa lonceng notifikasi).
class _OwnerHeader extends StatelessWidget {
  const _OwnerHeader();

  @override
  Widget build(BuildContext context) {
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
          Container(
            width: 48,
            height: 48,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: OwnerPalette.softBlush,
              shape: BoxShape.circle,
            ),
            child: const LogoutButton(color: OwnerPalette.deepMaroon),
          ),
        ],
      ),
    );
  }
}