import 'package:chat_app/chat/ui/message_links.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  List<(String, String)> links(String body) => [
    for (final link in findLinks(body))
      (body.substring(link.start, link.end), link.uri.toString()),
  ];

  test('finds URLs with a scheme', () {
    expect(links('see http://a.example and HTTPS://b.example/x?y=1#z'), [
      ('http://a.example', 'http://a.example'),
      ('HTTPS://b.example/x?y=1#z', 'https://b.example/x?y=1#z'),
    ]);
  });

  test('opens www and domain-with-path addresses over https', () {
    expect(links('www.example.com or example.com/cafe'), [
      ('www.example.com', 'https://www.example.com'),
      ('example.com/cafe', 'https://example.com/cafe'),
    ]);
  });

  test('takes a domain starting with http to be a domain', () {
    expect(links('httpbin.org/get http.cat/404 https.example.com/x'), [
      ('httpbin.org/get', 'https://httpbin.org/get'),
      ('http.cat/404', 'https://http.cat/404'),
      ('https.example.com/x', 'https://https.example.com/x'),
    ]);
  });

  test('leaves typographic punctuation out of a URL', () {
    for (final mark in ['\u201d', '\u2019', '\u2026', '\u3002']) {
      expect(links('https://a.example/b$mark'), [
        ('https://a.example/b', 'https://a.example/b'),
      ], reason: mark);
    }
  });

  test('leaves the punctuation around a URL out of it', () {
    expect(links('(at https://a.example/b). "www.c.example"!'), [
      ('https://a.example/b', 'https://a.example/b'),
      ('www.c.example', 'https://www.c.example'),
    ]);
    expect(links('https://a.example/b_(c),'), [
      ('https://a.example/b_(c)', 'https://a.example/b_(c)'),
    ]);
  });

  test('ignores text that only looks a bit like a URL', () {
    expect(
      links('e.g. notes.txt, and/or 1.5/2, me@example.com/x, https:// www.'),
      isEmpty,
    );
  });
}
