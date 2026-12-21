import 'package:flutter/material.dart';

import 'package:ko_nyo_ha_mobile_app/core/theme/app_theme.dart';

class StaffNavItem {
  final IconData icon;
  final IconData? activeIcon;
  final String label;

  const StaffNavItem({
    required this.icon,
    this.activeIcon,
    required this.label,
  });
}

/// Floating Pill Navbar: kapsul putih melayang, tinggi 64, radius 32.
/// Pasang sebagai `Scaffold.bottomNavigationBar` dengan `extendBody: true`.
class StaffNavbar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;
  final List<StaffNavItem> items;

  const StaffNavbar({
    super.key,
    required this.currentIndex,
    required this.onTap,
    required this.items,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        // heightFactor: 1 agar navbar tidak memenuhi tinggi layar
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            // Di tablet / Chrome kapsul tidak melebar penuh
            constraints: const BoxConstraints(maxWidth: 560),
            child: Container(
              height: 64,
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: AppTheme.pureWhite,
                borderRadius: BorderRadius.circular(32),
                border: Border.all(color: AppTheme.pillBorderRose),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x1F7A1323),
                    blurRadius: 20,
                    offset: Offset(0, 8),
                  ),
                ],
              ),
              child: Row(
                children: [
                  for (var i = 0; i < items.length; i++)
                    Expanded(
                      child: _NavPill(
                        item: items[i],
                        selected: i == currentIndex,
                        onTap: () => onTap(i),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavPill extends StatelessWidget {
  final StaffNavItem item;
  final bool selected;
  final VoidCallback onTap;

  const _NavPill({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppTheme.cartBarMaroon : const Color(0xFF757575);

    return Semantics(
      button: true,
      selected: selected,
      label: item.label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? AppTheme.cartBarRose : Colors.transparent,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                selected ? (item.activeIcon ?? item.icon) : item.icon,
                size: 22,
                color: color,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  item.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                    color: color,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}