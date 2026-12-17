import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/config/app_mode.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/data/auth_repository.dart';
import 'features/auth/presentation/providers/auth_provider.dart';
import 'features/auth/presentation/screens/login_screen.dart';
import 'features/menu/presentation/screens/menu_pengunjung_screen.dart';
import 'features/order/presentation/screens/kasir_dashboard_screen.dart';
import 'features/order/presentation/screens/owner_shell.dart';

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
    final auth = ref.watch(authProvider);

    // Spinner hanya saat cek sesi pertama, supaya LoginScreen tidak
    // dibongkar saat tombol login ditekan (pesan error tetap muncul).
    if (auth.isLoading && !auth.hasValue && !auth.hasError) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final user = auth.valueOrNull;
    if (user == null) return const LoginScreen();

    if (requiredRole != null && user.role != requiredRole) {
      return const Scaffold(
        body: Center(child: Text('Anda tidak memiliki akses ke halaman ini.')),
      );
    }

    return switch (user.role) {
      StaffRole.kasir => const KasirDashboardScreen(),
      StaffRole.pemilik => OwnerShell(ownerName: user.name),
    };
  }
}