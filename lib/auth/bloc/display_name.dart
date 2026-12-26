/// The display-name rule, for signup and Settings (Q9, Q48).
abstract final class DisplayName {
  /// In code points, as the database counts it.
  static const maxLength = 30;

  /// Whether [trimmed], already stripped of surrounding space, can be saved.
  static bool isValid(String trimmed) =>
      trimmed.isNotEmpty && trimmed.runes.length <= maxLength;
}
