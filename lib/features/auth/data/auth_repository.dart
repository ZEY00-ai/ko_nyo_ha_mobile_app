import 'dart:async';
import 'dart:convert';

import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/constants/supabase_constants.dart';

/// Role staff yang diizinkan masuk ke portal staff.
enum StaffRole { kasir, pemilik }

/// Data staff yang sedang login atau terdaftar di sistem.
class StaffUser {
  const StaffUser({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    this.isActive = true,
  });

  final String id;
  final String name;
  final String email;
  final StaffRole role;
  final bool isActive;

  String get roleLabel => switch (role) {
    StaffRole.kasir => 'Kasir',
    StaffRole.pemilik => 'Pemilik',
  };

  StaffUser copyWith({
    String? id,
    String? name,
    String? email,
    StaffRole? role,
    bool? isActive,
  }) {
    return StaffUser(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      role: role ?? this.role,
      isActive: isActive ?? this.isActive,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'email': email,
    'role': role.name,
    'is_active': isActive,
  };

  factory StaffUser.fromMap(Map<String, dynamic> data) {
    final rawRole = (data['role'] ?? '').toString().trim().toLowerCase();
    final role = switch (rawRole) {
      'kasir' => StaffRole.kasir,
      'pemilik' || 'owner' => StaffRole.pemilik,
      _ => throw const AuthFailure('Role akun tidak dikenali.'),
    };

    final isActive = data.containsKey('is_active')
        ? (data['is_active'] != false)
        : true;

    return StaffUser(
      id: data['id'].toString(),
      name: (data['name'] ?? '').toString(),
      email: (data['email'] ?? '').toString(),
      role: role,
      isActive: isActive,
    );
  }
}

/// Error autentikasi dengan pesan yang aman ditampilkan ke pengguna.
class AuthFailure implements Exception {
  const AuthFailure(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Semua komunikasi autentikasi dan manajemen akun staff dengan Supabase.
class AuthRepository {
  AuthRepository(this._client);
  final SupabaseClient _client;

  static const _rememberMeKey = 'remember_me';
  static const _cachedStaffKey = 'cached_staff_user';

  /// Mengambil preferensi "Ingat Saya" terakhir (default true).
  Future<bool> getRememberMe() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_rememberMeKey) ?? true;
  }

  /// Menyimpan preferensi "Ingat Saya".
  Future<void> setRememberMe(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_rememberMeKey, value);
    if (!value) {
      await prefs.remove(_cachedStaffKey);
    }
  }

  /// Mengirim kode OTP reset password ke email staff.
  Future<void> sendResetCode(String email) async {
    final cleanEmail = email.trim().toLowerCase();
    if (cleanEmail.isEmpty) {
      throw const AuthFailure('Email wajib diisi.');
    }
    try {
      await _client.auth.resetPasswordForEmail(cleanEmail);
    } catch (e) {
      throw _mapAuthError(e, fallback: 'Gagal mengirim kode verifikasi.');
    }
  }

  /// Memverifikasi kode OTP reset password dari email.
  Future<void> verifyResetCode(String email, String code) async {
    final cleanEmail = email.trim().toLowerCase();
    final cleanCode = code.trim();
    if (cleanEmail.isEmpty || cleanCode.isEmpty) {
      throw const AuthFailure('Email dan kode verifikasi wajib diisi.');
    }
    try {
      await _client.auth.verifyOTP(
        email: cleanEmail,
        token: cleanCode,
        type: OtpType.recovery,
      );

      // Kalau aplikasi ditutup di tengah jalan, wajib login ulang.
      await setRememberMe(false);
    } catch (e) {
      throw _mapAuthError(e, fallback: 'Gagal memverifikasi kode.');
    }
  }

  /// Menyimpan password baru setelah OTP terverifikasi.
  Future<void> updatePassword(String password) async {
    if (password.length < 8) {
      throw const AuthFailure('Password baru minimal 8 karakter.');
    }
    try {
      await _client.auth.updateUser(UserAttributes(password: password));
    } catch (e) {
      throw _mapAuthError(e, fallback: 'Gagal memperbarui password.');
    }
  }

  /// Login staff dengan email, password, dan opsi Remember Me.
  Future<StaffUser> login(
    String email,
    String password, {
    bool rememberMe = true,
  }) async {
    final cleanEmail = email.trim().toLowerCase();
    if (cleanEmail.isEmpty || password.isEmpty) {
      throw const AuthFailure('Email dan password wajib diisi.');
    }

    try {
      // 1. Cek email & password di Supabase Auth.
      final response = await _client.auth.signInWithPassword(
        email: cleanEmail,
        password: password,
      );

      final authUser = response.user;
      if (authUser == null) {
        throw const AuthFailure('Sesi login tidak valid. Silakan coba lagi.');
      }

      // 2. Ambil nama, role, dan status aktif dari tabel users.
      final staff = await _getProfile(authUser.id);
      if (!staff.isActive) {
        await _safeLogout();
        throw const AuthFailure(
          'Akun staff ini telah dinonaktifkan. Hubungi Owner.',
        );
      }

      await setRememberMe(rememberMe);
      if (rememberMe) {
        await _cacheStaff(staff);
      }

      return staff;
    } catch (e) {
      // Jangan tinggalkan sesi Auth aktif jika profil staff gagal diverifikasi.
      if (_client.auth.currentUser != null) {
        await _safeLogout();
      }
      if (e is AuthFailure) rethrow;
      throw _mapAuthError(e, fallback: 'Gagal membaca data staff.');
    }
  }

  /// Dipakai saat aplikasi dibuka lagi (auto-login sesuai Remember Me).
  Future<StaffUser?> currentStaff() async {
    final user = _client.auth.currentUser;
    if (user == null) {
      await _clearCachedStaff();
      return null;
    }

    // Kalau "Ingat Saya" tidak dicentang, wajib login ulang.
    final rememberMe = await getRememberMe();
    if (!rememberMe) {
      await _safeLogout();
      return null;
    }

    try {
      final staff = await _getProfile(user.id);
      if (!staff.isActive) {
        await _clearCachedStaff();
        await _safeLogout();
        throw const AuthFailure(
          'Akun staff ini telah dinonaktifkan. Hubungi Owner.',
        );
      }
      await _cacheStaff(staff);
      return staff;
    } on AuthFailure {
      await _clearCachedStaff();
      await _safeLogout();
      rethrow;
    } catch (e) {
      if (_isNetworkError(e)) {
        final cached = await _getCachedStaff();
        if (cached != null && cached.id == user.id && cached.isActive) {
          return cached;
        }
        throw const AuthFailure(
          'Tidak bisa terhubung ke internet. Periksa koneksi kamu.',
        );
      }
      await _clearCachedStaff();
      await _safeLogout();
      throw _mapAuthError(e, fallback: 'Gagal memuat sesi staff.');
    }
  }

  /// Keluar dari sesi aktif dan hapus cache lokal staff.
  Future<void> logout() async {
    await _clearCachedStaff();
    try {
      await _client.auth.signOut();
    } catch (_) {
      // Fallback ke signOut lokal agar tetap bisa logout saat offline.
      try {
        await _client.auth.signOut(scope: SignOutScope.local);
      } catch (_) {}
    }
  }

  /// Mengambil daftar seluruh akun staff (untuk halaman Kelola Staf Owner).
  Future<List<StaffUser>> fetchStaffList() async {
    try {
      final rows = await _client
          .from(SupabaseConstants.usersTable)
          .select()
          .order('role', ascending: true)
          .order('name', ascending: true);

      final list = <StaffUser>[];
      for (final row in rows) {
        try {
          list.add(StaffUser.fromMap(Map<String, dynamic>.from(row)));
        } on AuthFailure {
          // Lewati baris dengan role yang tidak dikenali agar daftar tetap tampil.
        }
      }
      return list;
    } catch (e) {
      throw _mapAuthError(e, fallback: 'Gagal memuat daftar akun staf.');
    }
  }

  /// Membuat akun kasir baru tanpa mengganti sesi Owner yang sedang login.
  Future<StaffUser> createCashierAccount({
    required String name,
    required String email,
    required String password,
  }) async {
    final cleanName = name.trim();
    final cleanEmail = email.trim().toLowerCase();

    if (cleanName.isEmpty) {
      throw const AuthFailure('Nama kasir wajib diisi.');
    }
    if (cleanEmail.isEmpty || !cleanEmail.contains('@')) {
      throw const AuthFailure('Format email tidak valid.');
    }
    if (password.length < 8) {
      throw const AuthFailure('Password minimal 8 karakter.');
    }

    final tempClient = _createIsolatedClient();
    try {
      final signUpRes = await tempClient.auth.signUp(
        email: cleanEmail,
        password: password,
        data: {'name': cleanName, 'role': StaffRole.kasir.name},
      );

      final createdUser = signUpRes.user;
      if (createdUser == null ||
          (createdUser.identities != null && createdUser.identities!.isEmpty)) {
        throw const AuthFailure('Email ini sudah terdaftar.');
      }

      await _upsertKasirRow(
        userId: createdUser.id,
        name: cleanName,
        email: cleanEmail,
      );

      return StaffUser(
        id: createdUser.id,
        name: cleanName,
        email: cleanEmail,
        role: StaffRole.kasir,
        isActive: true,
      );
    } catch (e) {
      if (e is AuthFailure) rethrow;
      throw _mapAuthError(e, fallback: 'Gagal membuat akun kasir.');
    } finally {
      await tempClient.dispose();
    }
  }

  /// Mengaktifkan atau menonaktifkan akun staf (khusus kasir).
  Future<StaffUser> setStaffActive({
    required String userId,
    required bool isActive,
  }) async {
    final currentId = _client.auth.currentUser?.id;
    if (currentId != null && currentId == userId && !isActive) {
      throw const AuthFailure('Tidak dapat menonaktifkan akun sendiri.');
    }

    try {
      final rows = await _client
          .from(SupabaseConstants.usersTable)
          .update({'is_active': isActive})
          .eq('id', userId)
          .select();

      if (rows.isEmpty) {
        throw const AuthFailure(
          'Akun tidak ditemukan atau izin ubah status ditolak (cek RLS).',
        );
      }

      return StaffUser.fromMap(Map<String, dynamic>.from(rows.first));
    } on PostgrestException catch (e) {
      if (_isMissingIsActiveColumn(e)) {
        throw const AuthFailure(
          'Kolom is_active belum ada di tabel users Supabase.',
        );
      }
      throw _mapAuthError(e, fallback: 'Gagal mengubah status akun staf.');
    } catch (e) {
      if (e is AuthFailure) rethrow;
      throw _mapAuthError(e, fallback: 'Gagal mengubah status akun staf.');
    }
  }

  Future<StaffUser> _getProfile(String userId) async {
    final data = await _client
        .from(SupabaseConstants.usersTable)
        .select()
        .eq('id', userId)
        .maybeSingle();

    if (data == null) {
      throw const AuthFailure('Akun ini belum terdaftar sebagai staff.');
    }

    return StaffUser.fromMap(Map<String, dynamic>.from(data));
  }

  Future<void> _upsertKasirRow({
    required String userId,
    required String name,
    required String email,
  }) async {
    final payload = <String, dynamic>{
      'id': userId,
      'name': name,
      'email': email,
      'role': StaffRole.kasir.name,
      'is_active': true,
    };

    try {
      await _client.from(SupabaseConstants.usersTable).upsert(payload);
    } on PostgrestException catch (e) {
      if (_isMissingIsActiveColumn(e)) {
        final fallbackPayload = Map<String, dynamic>.from(payload)
          ..remove('is_active');
        await _client
            .from(SupabaseConstants.usersTable)
            .upsert(fallbackPayload);
        return;
      }
      rethrow;
    }
  }

  SupabaseClient _createIsolatedClient() {
    var url = SupabaseConstants.supabaseUrl;
    var anonKey = SupabaseConstants.supabaseAnonKey;

    if (dotenv.isInitialized) {
      final envUrl = dotenv.env['SUPABASE_URL']?.trim();
      final envKey = dotenv.env['SUPABASE_ANON_KEY']?.trim();
      if (envUrl != null && envUrl.isNotEmpty) url = envUrl;
      if (envKey != null && envKey.isNotEmpty) anonKey = envKey;
    }

    return SupabaseClient(
      url,
      anonKey,
      authOptions: const AuthClientOptions(autoRefreshToken: false),
    );
  }

  Future<void> _safeLogout() async {
    try {
      await _client.auth.signOut(scope: SignOutScope.local);
    } catch (_) {}
  }

  Future<void> _cacheStaff(StaffUser staff) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_cachedStaffKey, jsonEncode(staff.toJson()));
  }

  Future<StaffUser?> _getCachedStaff() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_cachedStaffKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return StaffUser.fromMap(decoded);
      }
    } catch (_) {
      await prefs.remove(_cachedStaffKey);
    }
    return null;
  }

  Future<void> _clearCachedStaff() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_cachedStaffKey);
  }

  bool _isMissingIsActiveColumn(PostgrestException e) {
    final msg = e.message.toLowerCase();
    return (e.code == '42703' || e.code == 'PGRST204') &&
        msg.contains('is_active');
  }

  bool _isNetworkError(Object e) {
    if (e is AuthRetryableFetchException || e is TimeoutException) {
      return true;
    }
    final text = e.toString().toLowerCase();
    return text.contains('socketexception') ||
        text.contains('clientexception') ||
        text.contains('failed host lookup') ||
        text.contains('connection refused') ||
        text.contains('connection reset') ||
        text.contains('network is unreachable') ||
        text.contains('failed to fetch') ||
        text.contains('xmlhttprequest');
  }

  AuthFailure _mapAuthError(Object e, {required String fallback}) {
    if (e is AuthFailure) return e;
    if (_isNetworkError(e)) {
      return const AuthFailure(
        'Tidak bisa terhubung ke internet. Periksa koneksi kamu.',
      );
    }
    if (e is AuthException) {
      final code = (e.code ?? '').toLowerCase();
      final msg = e.message.toLowerCase();

      if (code == 'invalid_credentials' ||
          msg.contains('invalid login credentials')) {
        return const AuthFailure('Email atau password salah.');
      }
      if (code == 'email_not_confirmed' ||
          msg.contains('email not confirmed')) {
        return const AuthFailure(
          'Email belum dikonfirmasi. Cek inbox email kamu.',
        );
      }
      if (code == 'user_already_exists' ||
          msg.contains('already registered')) {
        return const AuthFailure('Email ini sudah terdaftar.');
      }
      if (code == 'user_banned') {
        return const AuthFailure('Akun ini sedang diblokir.');
      }
      if (code == 'otp_expired' || msg.contains('token has expired')) {
        return const AuthFailure('Kode salah atau sudah kedaluwarsa.');
      }
      if (code == 'same_password') {
        return const AuthFailure('Password baru harus beda dari yang lama.');
      }
      if (code == 'weak_password') {
        return const AuthFailure('Password terlalu lemah.');
      }
      if (code == 'over_email_send_rate_limit' ||
          code == 'over_request_rate_limit' ||
          e.statusCode == '429') {
        return const AuthFailure(
          'Terlalu banyak percobaan. Tunggu sebentar lalu coba lagi.',
        );
      }
      return AuthFailure('$fallback ${e.message}'.trim());
    }
    if (e is PostgrestException) {
      if (e.code == '42501') {
        return const AuthFailure(
          'Akses ditolak oleh policy database (RLS). Hubungi admin.',
        );
      }
      return AuthFailure('$fallback (${e.message})');
    }
    return AuthFailure(fallback);
  }
}
