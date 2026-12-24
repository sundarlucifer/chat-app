import 'package:chat_app/core/config/config_exception.dart';

export 'package:chat_app/core/config/config_exception.dart';

/// Build-time settings, from `--dart-define-from-file` (Q72).
class AppConfig {
  const new _({required this.supabaseUrl, required this.supabaseAnonKey});

  factory fromValues({
    required String supabaseUrl,
    required String supabaseAnonKey,
  }) {
    final url = Uri.tryParse(supabaseUrl);
    if (url == null ||
        !(url.isScheme('http') || url.isScheme('https')) ||
        url.host.isEmpty) {
      throw const ConfigException('SUPABASE_URL must be an http(s) URL');
    }
    if (supabaseAnonKey.isEmpty) {
      throw const ConfigException('SUPABASE_ANON_KEY is empty');
    }
    return AppConfig._(supabaseUrl: url, supabaseAnonKey: supabaseAnonKey);
  }

  factory fromEnvironment() => AppConfig.fromValues(
    supabaseUrl: const String.fromEnvironment('SUPABASE_URL'),
    supabaseAnonKey: const String.fromEnvironment('SUPABASE_ANON_KEY'),
  );

  final Uri supabaseUrl;
  final String supabaseAnonKey;
}
