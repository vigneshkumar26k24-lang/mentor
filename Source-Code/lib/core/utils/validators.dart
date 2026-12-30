/// Reusable form field validators returning `null` when valid.
abstract final class Validators {
  static final RegExp _emailPattern = RegExp(
    r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
  );
  static final RegExp _phoneAllowedChars = RegExp(r'^[0-9+\-\s()]+$');
  static final RegExp _nonDigits = RegExp(r'\D');

  static String? required(String? value, {String fieldName = 'This field'}) {
    if (value == null || value.trim().isEmpty) {
      return '$fieldName is required.';
    }
    return null;
  }

  static String? email(String? value) {
    final requiredError = required(value, fieldName: 'Email');
    if (requiredError != null) {
      return requiredError;
    }
    if (!_emailPattern.hasMatch(value!.trim())) {
      return 'Enter a valid email address.';
    }
    return null;
  }

  static String? minLength(
    String? value,
    int length, {
    String fieldName = 'This field',
  }) {
    if (value == null || value.trim().length < length) {
      return '$fieldName must be at least $length characters.';
    }
    return null;
  }

  /// Validates a phone number containing 7–15 digits and standard formatting
  /// characters (`+`, `-`, spaces, parentheses).
  static String? phone(String? value, {String fieldName = 'Phone number'}) {
    final requiredError = required(value, fieldName: fieldName);
    if (requiredError != null) {
      return requiredError;
    }
    final trimmed = value!.trim();
    if (!_phoneAllowedChars.hasMatch(trimmed)) {
      return 'Enter a valid $fieldName.';
    }
    final digitCount = trimmed.replaceAll(_nonDigits, '').length;
    if (digitCount < 7 || digitCount > 15) {
      return '$fieldName must contain between 7 and 15 digits.';
    }
    return null;
  }

  /// Validates a Firebase Auth email/password password (minimum 6 characters).
  static String? password(
    String? value, {
    int minCharacters = 6,
    String fieldName = 'Password',
  }) {
    final requiredError = required(value, fieldName: fieldName);
    if (requiredError != null) {
      return requiredError;
    }
    if (value!.trim().length < minCharacters) {
      return '$fieldName must be at least $minCharacters characters.';
    }
    return null;
  }
}
