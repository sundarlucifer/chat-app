import 'dart:convert';
import 'dart:io';

import 'package:chat_app/core/config/app_config.dart';
import 'package:flutter_test/flutter_test.dart';

AppConfig readFile(Map<String, dynamic> json) => AppConfig.fromValues(
  supabaseUrl: json['SUPABASE_URL'] as String,
  supabaseAnonKey: json['SUPABASE_ANON_KEY'] as String,
);

void main() {
  group('AppConfig', () {
    test('reads local values', () {
      final config = AppConfig.fromValues(
        supabaseUrl: 'http://10.0.2.2:54321',
        supabaseAnonKey: 'local-key',
      );

      expect(config.supabaseUrl, Uri.parse('http://10.0.2.2:54321'));
      expect(config.supabaseAnonKey, 'local-key');
    });

    test('reads hosted values', () {
      final config = AppConfig.fromValues(
        supabaseUrl: 'https://abc.supabase.co',
        supabaseAnonKey: 'hosted-key',
      );

      expect(config.supabaseUrl, Uri.parse('https://abc.supabase.co'));
      expect(config.supabaseAnonKey, 'hosted-key');
    });

    test('the committed example file points at the local Supabase', () {
      final json = jsonDecode(
        File('config/example.json').readAsStringSync(),
      ) as Map<String, dynamic>;

      expect(readFile(json).supabaseUrl.host, '10.0.2.2');
    });

    for (final url in ['', 'not a url', '10.0.2.2:54321', 'ftp://host']) {
      test('rejects the URL "$url"', () {
        expect(
          () => AppConfig.fromValues(supabaseUrl: url, supabaseAnonKey: 'k'),
          throwsA(isA<ConfigException>()),
        );
      });
    }

    test('rejects an empty anon key', () {
      expect(
        () => AppConfig.fromValues(
          supabaseUrl: 'https://abc.supabase.co',
          supabaseAnonKey: '',
        ),
        throwsA(isA<ConfigException>()),
      );
    });

    test('fails when no config file was passed at build time', () {
      expect(AppConfig.fromEnvironment, throwsA(isA<ConfigException>()));
    }, skip: const bool.hasEnvironment('SUPABASE_URL'));
  });
}
