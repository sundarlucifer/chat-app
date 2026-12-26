import 'dart:convert';

/// Why a new password can't be used.
enum PasswordError {
  tooShort,
  tooLong;

  static const minLength = 8;

  /// What bcrypt, which the server hashes with, can take.
  static const maxBytes = 72;

  /// Null when [password] is acceptable.
  static PasswordError? of(String password) => password.length < minLength
      ? tooShort
      : utf8.encode(password).length > maxBytes
      ? tooLong
      : null;
}
