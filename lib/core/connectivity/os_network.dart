import 'package:connectivity_plus/connectivity_plus.dart';

/// Whether the OS reports a network, now and on every change.
///
/// A network isn't proof of being online (Q59).
Stream<bool> osHasNetwork(Connectivity connectivity) =>
    connectivity.onConnectivityChanged.map(
      (results) => results.any((result) => result != ConnectivityResult.none),
    );
