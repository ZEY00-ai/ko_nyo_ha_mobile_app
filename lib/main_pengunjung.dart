import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app.dart';
import 'core/config/app_mode.dart';
import 'core/constants/supabase_constants.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  String supabaseUrl = SupabaseConstants.supabaseUrl;
  String supabaseAnonKey = SupabaseConstants.supabaseAnonKey;

  try {
    await dotenv.load(fileName: '.env');
    final envUrl = dotenv.env['SUPABASE_URL']?.trim();
    final envKey = dotenv.env['SUPABASE_ANON_KEY']?.trim();
    if (envUrl != null && envUrl.isNotEmpty) supabaseUrl = envUrl;
    if (envKey != null && envKey.isNotEmpty) supabaseAnonKey = envKey;
  } catch (e) {
    debugPrint('Peringatan: Gagal memuat .env, menggunakan SupabaseConstants: $e');
  }

  if (supabaseUrl.isEmpty || supabaseAnonKey.isEmpty) {
    throw StateError(
      'SUPABASE_URL dan SUPABASE_ANON_KEY wajib diisi di file .env atau SupabaseConstants.',
    );
  }

  await Supabase.initialize(
    url: supabaseUrl,
    anonKey: supabaseAnonKey,
  );

  runApp(
    const ProviderScope(
      child: KonoYohaApp(mode: AppMode.pengunjung),
    ),
  );
}
