import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../data/auth_repository.dart';

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AuthRepository(Supabase.instance.client),
);

/// Isinya null kalau belum login, StaffUser kalau sudah login.
final authProvider =
    AsyncNotifierProvider<AuthNotifier, StaffUser?>(AuthNotifier.new);

/// Mengelola sesi autentikasi staff (auto-login, login, dan logout).
class AuthNotifier extends AsyncNotifier<StaffUser?> {
  @override
  Future<StaffUser?> build() {
    return ref.read(authRepositoryProvider).currentStaff();
  }

  /// Login staff dengan opsi Remember Me.
  Future<void> login(
    String email,
    String password, {
    bool rememberMe = true,
  }) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref
          .read(authRepositoryProvider)
          .login(email, password, rememberMe: rememberMe),
    );
  }

  /// Keluar dari sesi aktif meskipun koneksi sedang offline.
  Future<void> logout() async {
    try {
      await ref.read(authRepositoryProvider).logout();
    } finally {
      state = const AsyncData(null);
    }
  }
}
