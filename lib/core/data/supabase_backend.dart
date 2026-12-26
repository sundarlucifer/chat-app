import 'package:chat_app/core/config/app_config.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Starts Supabase, restoring any stored session, and returns the client that
/// repositories are built on.
Future<SupabaseClient> connectSupabase(AppConfig config) async {
  final supabase = await Supabase.initialize(
    url: config.supabaseUrl.toString(),
    publishableKey: config.supabaseAnonKey,
    // Emails carry codes, never links, so there is no deep link to handle.
    authOptions: const FlutterAuthClientOptions(
      authFlowType: AuthFlowType.implicit,
      detectSessionInUri: false,
    ),
    // The SDK's own logging would bypass the app logger.
    debug: false,
  );
  return supabase.client;
}
