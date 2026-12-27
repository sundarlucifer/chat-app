import 'dart:async';

import 'package:chat_app/core/connectivity/connectivity_repository.dart';
import 'package:chat_app/core/sync/sync_cubit.dart';
import 'package:chat_app/core/sync/sync_scope.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('syncs on open and again when the app is shown', (tester) async {
    var runs = 0;
    final connectivity = ConnectivityRepository(
      hasNetwork: const Stream.empty(),
    );
    await tester.pumpWidget(
      SyncScope(
        create: (_) =>
            SyncCubit(steps: [() async => runs++], connectivity: connectivity),
        child: const SizedBox(),
      ),
    );
    await tester.pump();
    expect(runs, 1);

    [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ].forEach(tester.binding.handleAppLifecycleStateChanged);
    await tester.pump();

    expect(runs, 2);
    await tester.pumpWidget(const SizedBox());
  });
}
