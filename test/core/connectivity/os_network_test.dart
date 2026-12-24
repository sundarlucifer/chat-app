import 'package:chat_app/core/connectivity/os_network.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockConnectivity extends Mock implements Connectivity;

void main() {
  test('reports whether the OS has any network', () {
    final connectivity = _MockConnectivity();
    when(() => connectivity.onConnectivityChanged).thenAnswer(
      (_) => Stream.fromIterable([
        [ConnectivityResult.none],
        [ConnectivityResult.wifi],
        [ConnectivityResult.mobile, ConnectivityResult.vpn],
      ]),
    );

    expect(
      osHasNetwork(connectivity),
      emitsInOrder([false, true, true, emitsDone]),
    );
  });
}
