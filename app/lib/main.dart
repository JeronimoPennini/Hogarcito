import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app.dart';
import 'core/env.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(
    url: Env.supabaseUrl,
    // La clave anónima es pública; se puede pasar por dart-define.
    // ignore: deprecated_member_use
    anonKey: Env.supabaseAnonKey,
  );
  runApp(const ProviderScope(child: HogarcitoApp()));
}
