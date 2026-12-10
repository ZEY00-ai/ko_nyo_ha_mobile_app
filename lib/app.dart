import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/config/app_mode.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/data/auth_repository.dart';
import 'features/auth/presentation/providers/auth_provider.dart';
import 'features/auth/presentation/screens/login_screen.dart';
import 'features/menu/presentation/screens/menu_pengunjung_screen.dart';
import 'features/order/presentation/screens/kasir_dashboard_screen.dart';
import 'features/order/presentation/screens/owner_dashboard_screen.dart';

class KonoYohaApp extends StatelessWidget {
  final AppMode mode;
  final StaffRole? requiredRole;

  const KonoYohaApp({super.key, required this.mode, this.requiredRole});

  @override
  Widget build(BuildContext context) {
    return ProviderScope(
      child: MaterialApp(
        title: mode.appTitle,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        home: mode == AppMode.pengunjung
            ? const MenuPengunjungScreen()
            : StaffRoleGuard(requiredRole: requiredRole),
      ),
    );
  }
}

class StaffRoleGuard extends ConsumerWidget {
  final StaffRole? requiredRole;

  const StaffRoleGuard({super.key, this.requiredRole});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authProvider);

    return authState.when(
      loading: () =>
          const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (_, __) => const LoginScreen(),
      data: (user) {
        if (user == null) {
          return const LoginScreen();
        }

        if (requiredRole != null && user.role != requiredRole) {
          return const Scaffold(
            body: Center(
              child: Text('Anda tidak memiliki akses ke halaman ini.'),
            ),
          );
        }

        if (user.role == StaffRole.kasir) {
          return const KasirDashboardScreen();
        }

        if (user.role == StaffRole.pemilik) {
          return const OwnerDashboardScreen();
        }

        return const Scaffold(
          body: Center(child: Text('Role pengguna tidak dikenali.')),
        );
      },
    );
  }
}
