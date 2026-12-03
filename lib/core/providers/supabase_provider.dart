import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../constants/supabase_constants.dart';

/// Provider Riverpod global untuk mengakses SupabaseClient
final supabaseClientProvider = Provider<SupabaseClient>((ref) {
  return Supabase.instance.client;
});

/// Provider ChangeNotifier (mendukung arsitektur Provider / multi-state)
class SupabaseProvider extends ChangeNotifier {
  final SupabaseClient _client = Supabase.instance.client;

  User? get currentUser => _client.auth.currentUser;
  bool get isLoggedIn => currentUser != null;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String? _error;
  String? get error => _error;

  static Future<void> initialize() async {
    String url = SupabaseConstants.supabaseUrl;
    String anonKey = SupabaseConstants.supabaseAnonKey;

    try {
      if (!dotenv.isInitialized) {
        await dotenv.load(fileName: '.env');
      }
      final envUrl = dotenv.env['SUPABASE_URL']?.trim();
      final envKey = dotenv.env['SUPABASE_ANON_KEY']?.trim();
      if (envUrl != null && envUrl.isNotEmpty) url = envUrl;
      if (envKey != null && envKey.isNotEmpty) anonKey = envKey;
    } catch (_) {
      // Jika .env gagal dimuat, gunakan fallback dari SupabaseConstants
    }

    await Supabase.initialize(
      url: url,
      anonKey: anonKey,
    );
  }

  Future<bool> signUp(String email, String password) async {
    return _run(() => _client.auth.signUp(email: email, password: password));
  }

  Future<bool> signIn(String email, String password) async {
    return _run(
      () => _client.auth.signInWithPassword(email: email, password: password),
    );
  }

  Future<void> signOut() async {
    await _client.auth.signOut();
    notifyListeners();
  }

  Future<bool> _run<T>(Future<T> Function() action) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      await action();
      return true;
    } on AuthException catch (e) {
      _error = e.message;
      return false;
    } catch (e) {
      _error = e.toString();
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
