import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/theme/app_theme.dart';
import 'features/auth/presentation/screens/login_screen.dart';

// Nama kunci di file .env. Samakan dengan yang dipakai di main_staff.dart
const _envUrlKey = 'SUPABASE_URL';
const _envAnonKey = 'SUPABASE_ANON_KEY';

// Entry point untuk mengetes alur login saja:
// login -> redirect sesuai role -> logout
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 1. Baca konfigurasi dari .env
  await dotenv.load(fileName: '.env');

  final url = dotenv.env[_envUrlKey];
  final anonKey = dotenv.env[_envAnonKey];
  if (url == null || anonKey == null) {
    throw StateError('Kunci $_envUrlKey / $_envAnonKey tidak ada di .env');
  }

  // 2. Sambungkan ke Supabase
  await Supabase.initialize(url: url, anonKey: anonKey);

  // 3. Jalankan aplikasi (ProviderScope wajib untuk Riverpod)
  runApp(const ProviderScope(child: LoginApp()));
}

class LoginApp extends StatelessWidget {
  const LoginApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'KoNyoHa Staff',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      // AuthGate memilih: loading -> login -> dashboard kasir / pemilik
      home: const AuthGate(),
    );
  }
}