import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

/// An in-memory Realtime server for one channel, usable under `fakeAsync`.
///
/// Pass [connect] as the client's transport.
class FakeRealtimeServer {
  new({this.refusals = 0});

  /// How many joins are refused before one is accepted.
  final int refusals;

  /// How many joins were asked for.
  int joins = 0;

  _FakeSocket? _socket;
  String? _joinRef;
  String? _topic;

  /// The topic of the last join.
  String? get topic => _topic;

  WebSocketChannel connect(String url, Map<String, String> headers) =>
      _socket = _FakeSocket(_receive);

  /// Sends a broadcast of [event] to the joined channel.
  void broadcast(String event) => _send([
    null,
    null,
    _topic,
    'broadcast',
    {'type': 'broadcast', 'event': event, 'payload': <String, Object>{}},
  ]);

  /// Closes the channel, leaving the connection open.
  void closeChannel() =>
      _send([_joinRef, _joinRef, _topic, 'phx_close', <String, Object>{}]);

  /// Drops the connection.
  void drop() => unawaited(_socket!.incoming.close());

  void _receive(String frame) {
    final [joinRef as String?, ref, topic as String, event, _] =
        jsonDecode(frame) as List<dynamic>;
    var status = 'ok';
    var response = <String, Object>{};
    if (event == 'phx_join') {
      joins++;
      _joinRef = joinRef;
      _topic = topic;
      if (joins <= refusals) {
        status = 'error';
        response = {'reason': 'Unauthorized'};
      }
    }
    _send([
      joinRef,
      ref,
      topic,
      'phx_reply',
      {'status': status, 'response': response},
    ]);
  }

  void _send(List<Object?> message) =>
      _socket!.incoming.add(jsonEncode(message));
}

class _FakeSocket extends Fake implements WebSocketChannel {
  new(void Function(String frame) onFrame) : sink = _FakeSink(onFrame);

  final incoming = StreamController<dynamic>();

  @override
  final WebSocketSink sink;

  @override
  Future<void> get ready => Future.value();

  @override
  Stream<dynamic> get stream => incoming.stream;

  @override
  int? get closeCode => null;

  @override
  String? get closeReason => null;
}

class _FakeSink extends Fake implements WebSocketSink {
  new(this._onFrame);

  final void Function(String frame) _onFrame;

  @override
  void add(dynamic data) => _onFrame(data as String);

  @override
  Future<void> close([int? closeCode, String? closeReason]) => Future.value();
}
