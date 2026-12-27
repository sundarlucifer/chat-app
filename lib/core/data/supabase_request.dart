import 'dart:async';

import 'package:chat_app/core/connectivity/connectivity_repository.dart';
import 'package:chat_app/core/errors/network_exception.dart';
import 'package:chat_app/core/errors/server_exception.dart';
import 'package:http/http.dart' show ClientException;
import 'package:supabase_flutter/supabase_flutter.dart';

/// Runs a Supabase [request], reporting its outcome to [connectivity].
///
/// Throws [NetworkException] if the server can't be reached or doesn't answer
/// within [timeout], and [ServerException] if it refuses the request.
Future<T> runSupabaseRequest<T>(
  ConnectivityRepository connectivity,
  Future<T> Function() request, {
  required Duration timeout,
}) => connectivity.track(() async {
  try {
    return await request().timeout(timeout);
  } on ClientException {
    throw const NetworkException();
  } on TimeoutException {
    throw const NetworkException();
  } on AuthRetryableFetchException catch (error) {
    // Also thrown before a data request, when an expired token can't be
    // refreshed. No status code means the server was never reached.
    if (error.statusCode == null) throw const NetworkException();
    throw const ServerException();
  } on AuthException {
    throw const ServerException();
  } on PostgrestException {
    throw const ServerException();
  }
});
