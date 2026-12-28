import 'dart:async';

import 'package:chat_app/core/connectivity/connectivity_repository.dart';
import 'package:chat_app/core/errors/network_exception.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Emits on each [event] broadcast to the private channel [topic] (Q80), and
/// each time it is joined, since what was broadcast before then is missed.
///
/// A lost connection reports [connectivity] offline and is joined again with
/// the socket. A channel the server refuses or closes is left and joined again
/// after [rejoinDelay].
Stream<void> watchPrivateBroadcast(
  SupabaseClient client,
  ConnectivityRepository connectivity, {
  required String topic,
  required String event,
  required Duration rejoinDelay,
}) {
  // The current channel; what an earlier one reports is ignored.
  RealtimeChannel? channel;
  Timer? rejoin;
  late final StreamController<void> events;

  void join() {
    final joining = client.channel(
      topic,
      opts: const RealtimeChannelConfig(private: true),
    );
    channel = joining;

    void rejoinLater() {
      rejoin ??= Timer(rejoinDelay, () async {
        rejoin = null;
        channel = null;
        // Leave first: the next channel has the same topic.
        await client.removeChannel(joining);
        if (!events.isClosed) join();
      });
    }

    joining
        .onBroadcast(
          event: event,
          callback: (_) {
            if (!events.isClosed) events.add(null);
          },
        )
        .subscribe((status, _) {
          if (events.isClosed || !identical(channel, joining)) return;
          switch (status) {
            case RealtimeSubscribeStatus.subscribed:
              rejoin?.cancel();
              rejoin = null;
              events.add(null);
            case RealtimeSubscribeStatus.channelError:
              if (client.realtime.isConnected) {
                rejoinLater();
              } else {
                connectivity.reportFailure(const NetworkException());
              }
            case RealtimeSubscribeStatus.timedOut:
              connectivity.reportFailure(const NetworkException());
            case RealtimeSubscribeStatus.closed:
              rejoinLater();
          }
        });
  }

  events = StreamController<void>(
    onListen: join,
    onCancel: () async {
      rejoin?.cancel();
      final current = channel;
      channel = null;
      unawaited(events.close());
      if (current != null) await client.removeChannel(current);
    },
  );
  return events.stream;
}
