import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/providers/supabase_provider.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/presentation/screens/login_screen.dart';

// Entry point untuk mengetes alur login saja:
// login -> redirect sesuai role -> logout
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SupabaseProvider.initialize();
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
