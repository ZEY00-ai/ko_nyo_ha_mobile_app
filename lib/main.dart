import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app.dart';
import 'core/config/app_mode.dart';
import 'core/constants/supabase_constants.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  String supabaseUrl = SupabaseConstants.supabaseUrl;
  String supabaseKey = SupabaseConstants.supabaseAnonKey;

  try {
    await dotenv.load(fileName: '.env');

    final envUrl = dotenv.env['SUPABASE_URL']?.trim();
    final envKey = dotenv.env['SUPABASE_ANON_KEY']?.trim();

    if (envUrl != null && envUrl.isNotEmpty) {
      supabaseUrl = envUrl;
    }

    if (envKey != null && envKey.isNotEmpty) {
      supabaseKey = envKey;
    }
  } catch (e) {
    debugPrint('File .env tidak ditemukan, menggunakan konfigurasi default.');
  }

  await Supabase.initialize(url: supabaseUrl, publishableKey: supabaseKey);

  runApp(const KonoYohaApp(mode: AppMode.pengunjung));
}
