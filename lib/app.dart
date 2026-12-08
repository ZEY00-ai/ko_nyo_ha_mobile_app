import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:provider/provider.dart' as provider;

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
    return provider.MultiProvider(
      providers: [
        provider.ChangeNotifierProvider(create: (_) => AuthProvider()),
      ],
      child: ProviderScope(
        child: MaterialApp(
          title: mode.appTitle,
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme,
          home: mode == AppMode.pengunjung
              ? const MenuPengunjungScreen()
              : StaffRoleGuard(requiredRole: requiredRole),
        ),
      ),
    );
  }
}

class StaffRoleGuard extends StatefulWidget {
  final StaffRole? requiredRole;

  const StaffRoleGuard({super.key, this.requiredRole});

  @override
  State<StaffRoleGuard> createState() => _StaffRoleGuardState();
}

class _StaffRoleGuardState extends State<StaffRoleGuard> {
  bool _checking = true;

  @override
  void initState() {
    super.initState();
    _checkLogin();
  }

  Future<void> _checkLogin() async {
    await context.read<AuthProvider>().checkSession();

    if (mounted) {
      setState(() {
        _checking = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_checking) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return provider.Consumer<AuthProvider>(
      builder: (context, auth, child) {
        if (!auth.isLoggedIn || auth.staffRole == null) {
          return LoginScreen(
            onLoginSuccess: (role) {
              setState(() {});
            },
          );
        }

        if (widget.requiredRole != null &&
            auth.staffRole != widget.requiredRole) {
          return const Scaffold(
            body: Center(
              child: Text('Anda tidak memiliki akses ke halaman ini.'),
            ),
          );
        }

        if (auth.staffRole == StaffRole.kasir) {
          return const KasirDashboardScreen();
        }

        if (auth.staffRole == StaffRole.pemilik) {
          return const OwnerDashboardScreen();
        }

        return const Scaffold(
          body: Center(child: Text('Role pengguna tidak dikenali.')),
        );
      },
    );
  }
}
