import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/auth_provider.dart';
import 'login_screen.dart';

/// Login staff yang dibuka dari menu pengunjung.
/// Menutup dirinya sendiri begitu login berhasil, lalu AppHome di bawahnya
/// otomatis berganti ke dashboard sesuai role.
class StaffLoginPage extends ConsumerWidget {
  const StaffLoginPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(authProvider, (previous, next) {
      if (next.valueOrNull != null && Navigator.canPop(context)) {
        Navigator.pop(context);
      }
    });

    return Stack(
      children: [
        const LoginScreen(),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(4),
            child: Material(
              type: MaterialType.transparency,
              child: IconButton(
                tooltip: 'Kembali ke menu',
                icon: const Icon(Icons.arrow_back),
                onPressed: () => Navigator.pop(context),
              ),
            ),
          ),
        ),
      ],
    );
  }
}