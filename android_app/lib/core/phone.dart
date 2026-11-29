/// Indian phone number validation and normalization according to TRAI standards.
///
/// Rules:
/// - Strips whitespace, hyphens, dots, parentheses, and leading '+'.
/// - Extracts 10 digits from national 10-digit, 11-digit with '0' trunk prefix,
///   or 12-digit with '91' country code.
/// - Requires leading digit 6, 7, 8, or 9.
/// - Preserves 10-digit national string for database storage.
class PhoneUtils {
  static final RegExp _digitsOnly = RegExp(r'^\d+$');
  static final RegExp _traiValid = RegExp(r'^[6-9]\d{9}$');

  /// Normalizes an input phone into a 10-digit national phone string.
  ///
  /// Returns null if the phone number is invalid.
  static String? normalizeIndianPhone(String? raw) {
    if (raw == null) return null;
    var cleaned = raw.trim().replaceAll(RegExp(r'[\s\-().]'), '');
    if (cleaned.startsWith('+')) {
      cleaned = cleaned.substring(1);
    }
    if (!_digitsOnly.hasMatch(cleaned)) return null;

    String tenDigits;
    if (cleaned.length == 10) {
      tenDigits = cleaned;
    } else if (cleaned.length == 11 && cleaned.startsWith('0')) {
      tenDigits = cleaned.substring(1);
    } else if (cleaned.length == 12 && cleaned.startsWith('91')) {
      tenDigits = cleaned.substring(2);
    } else {
      return null;
    }

    if (!_traiValid.hasMatch(tenDigits)) {
      return null;
    }

    return tenDigits;
  }

  /// Returns true if [phone] is a valid 10-digit Indian mobile number.
  static bool isValidIndianPhone(String? phone) {
    return normalizeIndianPhone(phone) != null;
  }

  /// Formats a 10-digit Indian phone string into "+91 XXXXX XXXXX" for UI display.
  static String formatIndianPhone(String phone) {
    final normalized = normalizeIndianPhone(phone) ?? phone;
    if (normalized.length == 10) {
      return '+91 ${normalized.substring(0, 5)} ${normalized.substring(5)}';
    }
    return phone;
  }

  /// Returns wa.me international digits (e.g. "919876543210") for WhatsApp URL launching.
  static String? toWaMeDigits(String? phone) {
    final normalized = normalizeIndianPhone(phone);
    if (normalized == null) return null;
    return '91$normalized';
  }
}
