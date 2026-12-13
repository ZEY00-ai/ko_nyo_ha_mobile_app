import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/providers/supabase_provider.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/data/auth_repository.dart';
import 'features/auth/presentation/providers/auth_provider.dart';
import 'features/auth/presentation/screens/login_screen.dart';
import 'features/auth/presentation/widgets/logout_button.dart';
import 'features/menu/presentation/screens/manage_menu_screen.dart';
import 'features/order/presentation/screens/owner_dashboard_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SupabaseProvider.initialize();
  runApp(const KonyohaMenuApp());
}

// Client Supabase global
final supabase = Supabase.instance.client;

class KonyohaMenuApp extends StatelessWidget {
  const KonyohaMenuApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ProviderScope(
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'KONYOHA - Owner',
        theme: AppTheme.lightTheme,
        home: const _OwnerRoleGate(),
      ),
    );
  }
}

class _OwnerRoleGate extends ConsumerWidget {
  const _OwnerRoleGate();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authProvider);
    return authState.when(
      loading: () =>
          const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (error, _) => Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text('Gagal memeriksa sesi pemilik: $error'),
          ),
        ),
      ),
      data: (staff) {
        if (staff == null) return const LoginScreen();
        if (staff.role != StaffRole.pemilik) {
          return const Scaffold(
            body: Center(
              child: Text('Anda tidak memiliki akses ke halaman pemilik.'),
            ),
          );
        }
        return const OwnerShell();
      },
    );
  }
}

/// Kerangka halaman Owner: konten + navbar di bagian bawah.
class OwnerShell extends StatefulWidget {
  const OwnerShell({super.key});

  @override
  State<OwnerShell> createState() => _OwnerShellState();
}

class _OwnerShellState extends State<OwnerShell> {
  int _index = 1;

  /// Header atas yang sama di semua halaman Owner.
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
              color: AppTheme.primaryMaroon.withOpacity(0.08),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.storefront_rounded,
              color: AppTheme.primaryMaroon,
              size: 20,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Row(
                  children: [
                    const Text(
                      'KoNyoHa',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                        color: AppTheme.primaryMaroon,
                        letterSpacing: 0.3,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 1.5,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.primaryMaroon.withOpacity(0.08),
                        borderRadius: BorderRadius.circular(5),
                      ),
                      // child: const Text(
                      //   // // 'CABANG 01',
                      //   // style: TextStyle(
                      //   //   fontSize: 9,
                      //   //   fontWeight: FontWeight.w800,
                      //   //   color: AppTheme.primaryMaroon,
                      //   // ),
                      // ),
                    ),
                  ],
                ),
                const Text(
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
          const LogoutButton(color: AppTheme.primaryMaroon),
          CircleAvatar(
            radius: 15,
            backgroundColor: AppTheme.primaryMaroon.withOpacity(0.1),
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
    // Halaman dibuat ulang setiap pindah tab.
    final pages = <Widget>[
      const ManageMenuScreen(),
      OwnerDashboardScreen(onOpenManageMenu: () => setState(() => _index = 0)),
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
      bottomNavigationBar: _OwnerNavBar(
        currentIndex: _index,
        onTap: (i) => setState(() => _index = i),
      ),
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
                                ? AppTheme.primaryMaroon.withOpacity(0.10)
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
