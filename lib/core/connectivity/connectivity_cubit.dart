import 'dart:async';

import 'package:chat_app/core/connectivity/connectivity_repository.dart';
import 'package:chat_app/core/connectivity/connectivity_status.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class ConnectivityCubit extends Cubit<ConnectivityStatus> {
  new(ConnectivityRepository repository) : super(repository.status) {
    _subscription = repository.changes.listen(emit);
  }

  late final StreamSubscription<ConnectivityStatus> _subscription;

  @override
  Future<void> close() async {
    await _subscription.cancel();
    await super.close();
  }
}
