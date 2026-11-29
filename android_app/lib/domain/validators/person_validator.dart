import '../../core/errors.dart';
import '../../core/phone.dart';

class ValidatedPersonData {
  final String name;
  final String? phone;

  const ValidatedPersonData({required this.name, this.phone});
}

class PersonValidator {
  static const int minNameLength = 1;
  static const int maxNameLength = 60;

  /// Validates contact name. Returns error message or null if valid.
  static String? validateName(String? name) {
    if (name == null || name.trim().isEmpty) {
      return 'Enter a name';
    }
    final trimmed = name.trim();
    if (trimmed.length > maxNameLength) {
      return 'Up to 60 characters';
    }
    return null;
  }

  /// Validates Indian phone. Returns error message or null if valid.
  /// Null or empty string is considered valid (phone is optional).
  static String? validatePhone(String? phone) {
    if (phone == null || phone.trim().isEmpty) {
      return null;
    }
    final normalized = PhoneUtils.normalizeIndianPhone(phone);
    if (normalized == null) {
      return 'Enter a valid 10-digit Indian mobile number starting with 6-9';
    }
    return null;
  }

  /// Validates both name and phone together, returning a sealed Result.
  static Result<ValidatedPersonData, ValidationError> validate({
    required String name,
    String? phone,
  }) {
    final nameError = validateName(name);
    if (nameError != null) {
      return Failure(ValidationError(nameError));
    }

    final phoneError = validatePhone(phone);
    if (phoneError != null) {
      return Failure(ValidationError(phoneError));
    }

    final normalizedPhone = (phone != null && phone.trim().isNotEmpty)
        ? PhoneUtils.normalizeIndianPhone(phone)
        : null;

    return Success(
      ValidatedPersonData(
        name: name.trim(),
        phone: normalizedPhone,
      ),
    );
  }
}
