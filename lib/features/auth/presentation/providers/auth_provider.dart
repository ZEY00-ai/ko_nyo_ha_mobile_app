import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../..//data/auth_repository.dart';

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AuthRepository(Supabase.instance.client),
);

// Isinya null kalau belum login, StaffUser kalau sudah login
final authProvider =
    AsyncNotifierProvider<AuthNotifier, StaffUser?>(AuthNotifier.new);

class AuthNotifier extends AsyncNotifier<StaffUser?> {
  // Dijalankan pertama kali: cek apakah masih ada sesi login
  @override
  Future<StaffUser?> build() {
    return ref.read(authRepositoryProvider).currentStaff();
  }

  Future<void> login(String email, String password) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref.read(authRepositoryProvider).login(email, password),
    );
  }

  Future<void> logout() async {
    await ref.read(authRepositoryProvider).logout();
    state = const AsyncData(null);
  }
}