import 'package:flutter/services.dart';

/// Lowercases `A-Z` as they are typed. Other characters keep their length, so
/// the cursor stays put, and are rejected on submit.
class LowercaseFormatter extends TextInputFormatter {
  const new();

  static final _upper = RegExp('[A-Z]');

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) => newValue.copyWith(
    text: newValue.text.replaceAllMapped(
      _upper,
      (match) => match[0]!.toLowerCase(),
    ),
  );
}
