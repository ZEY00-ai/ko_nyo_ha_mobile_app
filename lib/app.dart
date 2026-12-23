import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/theme/app_theme.dart';
import 'features/auth/data/auth_repository.dart';
import 'features/auth/presentation/providers/auth_provider.dart';
import 'features/menu/presentation/screens/menu_pengunjung_screen.dart';
import 'features/order/presentation/screens/kasir_dashboard_screen.dart';
import 'features/owner/presentation/screens/owner_main_screen.dart';
import 'features/splash/presentation/screens/splash_screen.dart';
import 'shared/widgets/loading_widget.dart';

class KonoYohaApp extends StatelessWidget {
  const KonoYohaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ProviderScope(
      child: MaterialApp(
        title: 'KoNyoHa',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        home: const SplashScreen(next: AppHome()),
      ),
    );
  }
}

/// Halaman awal: pengunjung (belum login) -> menu,
/// staff (sudah login) -> dashboard sesuai role.
class AppHome extends ConsumerWidget {
  const AppHome({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authProvider);

    // Hanya saat aplikasi baru dibuka (mengecek sesi login)
    if (auth.isLoading && !auth.hasValue && !auth.hasError) {
      return const Scaffold(
        body: LoadingWidget(size: 90, color: AppTheme.primaryMaroon),
      );
    }

    final staff = auth.valueOrNull;
    if (staff == null) return const MenuPengunjungScreen();

    return switch (staff.role) {
      StaffRole.kasir => const KasirDashboardScreen(),
      StaffRole.pemilik => OwnerMainScreen(ownerName: staff.name),
    };
  }
}