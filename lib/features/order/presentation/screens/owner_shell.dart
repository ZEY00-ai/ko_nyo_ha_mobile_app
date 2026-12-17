import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../menu/presentation/screens/manage_menu_screen.dart';
import 'owner_dashboard_screen.dart';

/// Kerangka halaman Owner: header + konten + navbar bawah.
class OwnerShell extends StatefulWidget {
  final String? ownerName;

  const OwnerShell({super.key, this.ownerName});

  @override
  State<OwnerShell> createState() => _OwnerShellState();
}

class _OwnerShellState extends State<OwnerShell> {
  static const _menuTab = 0;
  static const _dashboardTab = 1;

  int _index = _dashboardTab;

  void _goTo(int index) => setState(() => _index = index);

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.borderGrey),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppTheme.primaryMaroon.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.storefront_rounded,
              color: AppTheme.primaryMaroon,
              size: 20,
            ),
          ),
          const SizedBox(width: 10),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'KoNyoHa',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                    color: AppTheme.primaryMaroon,
                    letterSpacing: 0.3,
                  ),
                ),
                Text(
                  'Owner',
                  style: TextStyle(
                    fontSize: 10.5,
                    color: AppTheme.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: () {},
            icon: const Icon(Icons.notifications_none_rounded, size: 21),
            visualDensity: VisualDensity.compact,
          ),
          CircleAvatar(
            radius: 15,
            backgroundColor: AppTheme.primaryMaroon.withValues(alpha: 0.1),
            child: const Icon(
              Icons.person,
              size: 17,
              color: AppTheme.primaryMaroon,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Halaman dibuat ulang setiap pindah tab, jadi data selalu segar.
    final pages = <Widget>[
      const ManageMenuScreen(),
      OwnerDashboardScreen(
        ownerName: widget.ownerName,
        onOpenManageMenu: () => _goTo(_menuTab),
      ),
    ];

    return Scaffold(
      appBar: PreferredSize(
        preferredSize: Size.fromHeight(MediaQuery.of(context).padding.top + 70),
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
            child: _buildHeader(),
          ),
        ),
      ),
      body: pages[_index],
      bottomNavigationBar: _OwnerNavBar(currentIndex: _index, onTap: _goTo),
    );
  }
}

/// Navbar bawah Owner.
class _OwnerNavBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;

  const _OwnerNavBar({required this.currentIndex, required this.onTap});

  static const _items = [
    (Icons.restaurant_menu_rounded, 'Manajemen Menu'),
    (Icons.dashboard_rounded, 'Dashboard Owner'),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: AppTheme.dividerGrey)),
        boxShadow: [
          BoxShadow(
            color: Color(0x14000000),
            blurRadius: 12,
            offset: Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          child: Row(
            children: List.generate(_items.length, (i) {
              final selected = i == currentIndex;
              final color = selected
                  ? AppTheme.primaryMaroon
                  : AppTheme.textSecondary;

              return Expanded(
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => onTap(i),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: selected
                                ? AppTheme.primaryMaroon.withValues(alpha: 0.10)
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Icon(_items[i].$1, size: 22, color: color),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _items[i].$2,
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: selected
                                ? FontWeight.w800
                                : FontWeight.w500,
                            color: color,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}