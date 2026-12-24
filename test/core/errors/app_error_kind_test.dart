import 'dart:async';
import 'dart:io';

import 'package:chat_app/core/errors/app_error_kind.dart';
import 'package:chat_app/core/errors/network_exception.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AppErrorKind.of', () {
    final networkErrors = <Object>[
      const NetworkException(),
      const SocketException('Failed host lookup'),
      const HandshakeException('CERTIFICATE_VERIFY_FAILED'),
      const HttpException('Connection closed'),
      const WebSocketException('Connection refused'),
      TimeoutException('request'),
    ];
    for (final error in networkErrors) {
      test('maps ${error.runtimeType} to network', () {
        expect(AppErrorKind.of(error), AppErrorKind.network);
      });
    }

    final otherErrors = <Object>[
      Exception('duplicate key value violates unique constraint'),
      StateError('bad state'),
      const FormatException('status 500'),
      const FileSystemException('read-only'),
      'a thrown string',
    ];
    for (final error in otherErrors) {
      test('maps ${error.runtimeType} to unexpected', () {
        expect(AppErrorKind.of(error), AppErrorKind.unexpected);
      });
    }
  });

  test('messages are fixed text, never the exception or status code', () {
    final kind = AppErrorKind.of(Exception('HTTP 503: upstream secret'));

    expect(kind.message, 'Something went wrong. Try again.');
    expect(
      AppErrorKind.of(const SocketException('errno = 111')).message,
      'No connection',
    );
  });
}
