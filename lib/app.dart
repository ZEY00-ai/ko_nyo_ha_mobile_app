import 'package:flutter/material.dart';

import 'core/config/app_mode.dart';
import 'core/theme/app_theme.dart';
import 'features/menu/presentation/screens/menu_pengunjung_screen.dart';

class KonoYohaApp extends StatelessWidget {
  final AppMode mode;

  const KonoYohaApp({super.key, required this.mode});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: mode.appTitle,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: mode == AppMode.pengunjung
          ? const MenuPengunjungScreen()
          : const StaffHomePage(),
    );
  }
}

class PengunjungHomePage extends StatelessWidget {
  const PengunjungHomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(body: Center(child: Text('Halaman Pengunjung')));
  }
}

class StaffHomePage extends StatelessWidget {
  const StaffHomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('KoNyoHa Staff Dashboard'),
      ),
      body: const Center(
        child: Text(
          'Halaman Staff (Kasir / Pemilik)',
          style: TextStyle(fontSize: 16, color: AppTheme.textSecondary),
        ),
      ),
    );
    return Scaffold(body: Center(child: Text('Halaman Staff')));
  }
}
