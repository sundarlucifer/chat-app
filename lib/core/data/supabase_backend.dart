import 'dart:convert';

import 'package:chat_app/core/config/app_config.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Starts Supabase, restoring any stored session, and returns the client that
/// repositories are built on.
Future<SupabaseClient> connectSupabase(AppConfig config) async {
  final supabase = await Supabase.initialize(
    url: config.supabaseUrl.toString(),
    publishableKey: config.supabaseAnonKey,
    // Emails carry codes, never links, so there is no deep link to handle.
    authOptions: FlutterAuthClientOptions(
      authFlowType: AuthFlowType.implicit,
      detectSessionInUri: false,
      localStorage: _sessionStorage(config.supabaseUrl),
    ),
    // The SDK's own logging would bypass the app logger.
    debug: false,
  );
  return supabase.client;
}

/// The ID of the account whose session is stored, or null when nobody is
/// signed in. Unlike [connectSupabase] it starts nothing, so the push handler's
/// isolate can ask without refreshing the session behind the app's back.
Future<String?> storedUserId(Uri supabaseUrl) async {
  final storage = _sessionStorage(supabaseUrl);
  // Each isolate caches the preferences, and the app's writes the session.
  await (await SharedPreferences.getInstance()).reload();
  await storage.initialize();
  final session = await storage.accessToken();
  if (session == null) return null;
  try {
    return switch (jsonDecode(session)) {
      {'user': {'id': final String id}} => id,
      _ => null,
    };
  } on FormatException {
    return null;
  }
}

/// Where the session is kept: the SDK's own default place, named here so that
/// [storedUserId] reads what the client writes.
LocalStorage _sessionStorage(Uri supabaseUrl) => SharedPreferencesLocalStorage(
  persistSessionKey: 'sb-${supabaseUrl.host.split('.').first}-auth-token',
);
