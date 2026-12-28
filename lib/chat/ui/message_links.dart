/// A URL inside a message: where it is in the text and what it opens.
typedef MessageLink = ({int start, int end, Uri uri});

/// An address with a scheme or `www.`, or a domain followed by a path. A bare
/// domain is left alone, as it is too easily a file name or a missing space.
final _url = RegExp(
  r'(?<![\w@.\-/])'
  r'(?:https?://|www\.|(?:[a-z0-9\-]+\.)+[a-z]{2,}/)'
  r'[^\s<>"]*',
  caseSensitive: false,
);

final _scheme = RegExp('https?://', caseSensitive: false);
const _trailing = ".,;:!?'*_~”’…。";
const _brackets = {')': '(', ']': '[', '}': '{'};

/// The URLs in [body], in order.
List<MessageLink> findLinks(String body) {
  final links = <MessageLink>[];
  for (final match in _url.allMatches(body)) {
    final text = _trim(match[0]!);
    final hasScheme = text.startsWith(_scheme);
    final uri = Uri.tryParse(hasScheme ? text : 'https://$text');
    if (uri == null || !uri.host.contains(RegExp(r'[^.]\.[^.]'))) continue;
    links.add((start: match.start, end: match.start + text.length, uri: uri));
  }
  return links;
}

/// Drops the punctuation of the sentence around a URL.
String _trim(String url) {
  var text = url;
  while (text.isNotEmpty) {
    final last = text[text.length - 1];
    final open = _brackets[last];
    final unmatched =
        open != null &&
        last.allMatches(text).length > open.allMatches(text).length;
    if (!_trailing.contains(last) && !unmatched) break;
    text = text.substring(0, text.length - 1);
  }
  return text;
}
