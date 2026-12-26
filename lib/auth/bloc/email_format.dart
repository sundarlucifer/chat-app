/// Dot-separated, non-empty parts on both sides of the `@`, and a dot in the
/// domain. The server has the final say.
final _email = RegExp(
  r"^[\w!#$%&'*+/=?^`{|}~-]+(\.[\w!#$%&'*+/=?^`{|}~-]+)*"
  r'@[A-Za-z0-9-]+(\.[A-Za-z0-9-]+)+$',
);

/// Whether [input] is worth asking the server to mail.
bool isEmailAddress(String input) => _email.hasMatch(input);
