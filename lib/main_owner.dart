import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app.dart';
import 'core/config/app_mode.dart';
import 'core/constants/supabase_constants.dart';
import 'features/auth/data/auth_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  String supabaseUrl = SupabaseConstants.supabaseUrl;
  String supabaseKey = SupabaseConstants.supabaseAnonKey;

  try {
    await dotenv.load(fileName: '.env');

    supabaseUrl = dotenv.env['SUPABASE_URL']?.trim() ?? supabaseUrl;
    supabaseKey = dotenv.env['SUPABASE_ANON_KEY']?.trim() ?? supabaseKey;
  } catch (e) {
    debugPrint('Menggunakan konfigurasi Supabase default.');
  }

  await Supabase.initialize(url: supabaseUrl, publishableKey: supabaseKey);

  runApp(
    const KonoYohaApp(mode: AppMode.staff, requiredRole: StaffRole.pemilik),
  );
}
