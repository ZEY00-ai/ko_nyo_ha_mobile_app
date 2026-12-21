import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Role staff yang diizinkan masuk
enum StaffRole { kasir, pemilik }

// Data staff yang sedang login
class StaffUser {
  const StaffUser({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
  });

  final String id;
  final String name;
  final String email;
  final StaffRole role;
}

// Error dengan pesan yang aman ditampilkan ke pengguna
class AuthFailure implements Exception {
  const AuthFailure(this.message);
  final String message;

  @override
  String toString() => message;
}

// Semua komunikasi login dengan Supabase ada di sini
class AuthRepository {
  AuthRepository(this._client);
  final SupabaseClient _client;

  // Kirim kode reset ke email
  Future<void> sendResetCode(String email) =>
      _client.auth.resetPasswordForEmail(email.trim());

  // Cek apakah kode dari email benar
  Future<void> verifyResetCode(String email, String code) async {
    await _client.auth.verifyOTP(
      email: email.trim(),
      token: code.trim(),
      type: OtpType.recovery,
    );

    // Kalau aplikasi ditutup di tengah jalan, wajib login ulang
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('remember_me', false);
  }

  // Simpan password baru
  Future<void> updatePassword(String password) async {
    await _client.auth.updateUser(UserAttributes(password: password));
  }

  Future<StaffUser> login(String email, String password) async {
    try {
      // 1. Cek email & password di Supabase Auth
      final response = await _client.auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );

      // 2. Ambil nama & role dari tabel users
      return await _getProfile(response.user!.id);
    } on AuthRetryableFetchException {
      throw const AuthFailure('Tidak bisa terhubung. Cek internet kamu.');
    } on AuthException catch (e) {
      if (e.code == 'invalid_credentials') {
        throw const AuthFailure('Email atau password salah.');
      }
      throw AuthFailure('Login gagal: ${e.message}');
    } catch (e) {
      // Kalau profil gagal dibaca, batalkan sesi login
      await logout();
      if (e is AuthFailure) rethrow;
      throw const AuthFailure('Gagal membaca data staff.');
    }
  }

  // Dipakai saat aplikasi dibuka lagi (auto-login)
  Future<StaffUser?> currentStaff() async {
    final user = _client.auth.currentUser;
    if (user == null) return null;

    // Kalau "Ingat Saya" tidak dicentang, wajib login lagi
    final prefs = await SharedPreferences.getInstance();
    if (!(prefs.getBool('remember_me') ?? true)) {
      await logout();
      return null;
    }
    return _getProfile(user.id);
  }

  // Keluar. Kalau tidak ada internet, hapus sesi di perangkat saja
  Future<void> logout() async {
    try {
      await _client.auth.signOut();
    } catch (_) {
      await _client.auth.signOut(scope: SignOutScope.local);
    }

    // Bersihkan pilihan "Ingat Saya"
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('remember_me');
  }

  Future<StaffUser> _getProfile(String userId) async {
    final data = await _client
        .from('users')
        .select('id, name, email, role')
        .eq('id', userId)
        .maybeSingle();

    if (data == null) {
      throw const AuthFailure('Akun ini belum terdaftar sebagai staff.');
    }

    // Ubah teks role dari database menjadi enum
    final role = switch (data['role']) {
      'kasir' => StaffRole.kasir,
      'pemilik' => StaffRole.pemilik,
      _ => throw const AuthFailure('Role akun tidak dikenali.'),
    };

    return StaffUser(
      id: data['id'].toString(),
      name: data['name'] ?? '',
      email: data['email'] ?? '',
      role: role,
    );
  }
}