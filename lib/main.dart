import 'package:flutter/material.dart';

import 'app.dart';
import 'core/config/app_mode.dart';
import 'core/providers/supabase_provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SupabaseProvider.initialize();

  runApp(const KonoYohaApp(mode: AppMode.pengunjung));
}
