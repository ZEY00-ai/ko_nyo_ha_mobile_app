import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/auth_repository.dart';
import 'auth_provider.dart';

/// Provider daftar akun staf untuk fitur Kelola Staf milik Owner.
final staffListProvider =
    AsyncNotifierProvider<StaffListNotifier, List<StaffUser>>(
      StaffListNotifier.new,
    );

/// Mengelola daftar akun staf (lihat, tambah kasir, aktif/nonaktifkan).
class StaffListNotifier extends AsyncNotifier<List<StaffUser>> {
  @override
  Future<List<StaffUser>> build() {
    return ref.read(authRepositoryProvider).fetchStaffList();
  }

  /// Memuat ulang daftar akun staf dari Supabase.
  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref.read(authRepositoryProvider).fetchStaffList(),
    );
  }

  /// Menambahkan akun kasir baru lalu menyegarkan daftar staf.
  Future<StaffUser> createCashier({
    required String name,
    required String email,
    required String password,
  }) async {
    final created = await ref
        .read(authRepositoryProvider)
        .createCashierAccount(name: name, email: email, password: password);
    await refresh();
    return created;
  }

  /// Mengaktifkan atau menonaktifkan akun staf lalu menyegarkan daftar.
  Future<void> toggleStaffActive({
    required String userId,
    required bool isActive,
  }) async {
    await ref
        .read(authRepositoryProvider)
        .setStaffActive(userId: userId, isActive: isActive);
    await refresh();
  }
}
