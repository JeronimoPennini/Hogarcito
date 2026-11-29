/// Configuración de conexión a Supabase.
///
/// Por defecto apunta al proyecto en la nube. Para trabajar contra el Supabase
/// local se puede pisar en tiempo de compilación:
///   flutter run --dart-define=SUPABASE_URL=http://10.0.2.2:54321 \
///               --dart-define=SUPABASE_ANON_KEY=...
class Env {
  Env._();

  static const String _definedUrl = String.fromEnvironment('SUPABASE_URL');
  static const String _definedKey =
      String.fromEnvironment('SUPABASE_ANON_KEY');

  /// Proyecto de producción (Supabase Cloud).
  static const String _cloudUrl =
      'https://qpfowpyhflvivzvmnfly.supabase.co';

  /// Clave pública del proyecto. Es segura de incluir en la app: sólo permite
  /// lo que habilitan las políticas RLS.
  static const String _cloudPublishableKey =
      'sb_publishable_X28PALU7yw8WbSMdMkW6nw_gJF-2hmX';

  static String get supabaseUrl =>
      _definedUrl.isNotEmpty ? _definedUrl : _cloudUrl;

  static String get supabaseAnonKey =>
      _definedKey.isNotEmpty ? _definedKey : _cloudPublishableKey;

  /// Sólo para mensajes: saber si estamos contra la nube o contra local.
  static bool get isCloud => supabaseUrl.contains('supabase.co');
}
