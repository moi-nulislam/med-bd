// lib/core/extensions/string_extensions.dart

extension StringExtensions on String {
  /// Capitalizes only the first letter of a string.
  String get capitalized {
    if (isEmpty) return this;
    return '${this[0].toUpperCase()}${substring(1).toLowerCase()}';
  }

  /// Converts snake_case to Title Case.
  String get snakeToTitle {
    return split('_').map((w) => w.capitalized).join(' ');
  }

  /// Returns initials for a full name (e.g., "Ahmed Hossain" → "AH")
  String get initials {
    final parts = trim().split(' ');
    if (parts.isEmpty) return '';
    if (parts.length == 1) return parts[0][0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  /// Masks an email for privacy display (e.g., "ra***@gmail.com")
  String get maskedEmail {
    final atIndex = indexOf('@');
    if (atIndex <= 2) return this;
    return '${substring(0, 2)}***${substring(atIndex)}';
  }

  bool get isValidEmail {
    return RegExp(r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$')
        .hasMatch(this);
  }

  bool get isValidBdPhone {
    return RegExp(r'^(\+880|0)[0-9]{10}$').hasMatch(this);
  }

  bool get isValidPassword {
    // Min 8 chars, 1 uppercase, 1 digit, 1 special char
    return RegExp(r'^(?=.*[A-Z])(?=.*[0-9])(?=.*[!@#\$&*]).{8,}$')
        .hasMatch(this);
  }
}
