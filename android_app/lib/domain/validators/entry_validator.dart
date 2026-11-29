import '../../core/dates.dart';
import '../../core/errors.dart';
import '../../core/money.dart';
import '../models/enums.dart';

class ValidatedEntryData {
  final String personId;
  final EntryType type;
  final int amountPaise;
  final String? note;
  final String? dueDate;

  const ValidatedEntryData({
    required this.personId,
    required this.type,
    required this.amountPaise,
    this.note,
    this.dueDate,
  });
}

class EntryValidator {
  static const int maxNoteLength = 200;
  static final RegExp _uuidRegex = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
  );

  /// Validates personId.
  static String? validatePersonId(String? personId) {
    if (personId == null || personId.trim().isEmpty) {
      return 'Pick a person';
    }
    if (!_uuidRegex.hasMatch(personId.trim())) {
      return 'Invalid person ID';
    }
    return null;
  }

  /// Validates amount in integer paise.
  static String? validateAmountPaise(int? amountPaise) {
    if (amountPaise == null) {
      return 'Amount is required';
    }
    if (amountPaise <= 0) {
      return 'Amount must be more than 0';
    }
    if (amountPaise > Money.maxPaise) {
      return 'Amount exceeds maximum allowed limit (₹99,99,999.99)';
    }
    return null;
  }

  /// Validates amount decimal string (e.g. "250" or "250.50").
  static String? validateAmountString(String? amountStr) {
    if (amountStr == null || amountStr.trim().isEmpty) {
      return 'Amount is required';
    }
    try {
      final paise = Money.parsePaise(amountStr);
      return validateAmountPaise(paise);
    } on FormatException catch (e) {
      return e.message;
    }
  }

  /// Validates note (max 200 chars).
  static String? validateNote(String? note) {
    if (note == null || note.trim().isEmpty) {
      return null;
    }
    if (note.trim().length > maxNoteLength) {
      return 'Up to 200 characters';
    }
    return null;
  }

  /// Validates dueDate string (must be valid calendar date YYYY-MM-DD).
  static String? validateDueDate(String? dueDate) {
    if (dueDate == null || dueDate.trim().isEmpty) {
      return null;
    }
    if (!Dates.isValidDateString(dueDate)) {
      return 'Enter a valid calendar date (YYYY-MM-DD)';
    }
    return null;
  }

  /// Validates all entry fields together.
  static Result<ValidatedEntryData, ValidationError> validate({
    required String personId,
    required EntryType type,
    required dynamic amount, // int paise or String decimal
    String? note,
    String? dueDate,
  }) {
    final personError = validatePersonId(personId);
    if (personError != null) {
      return Failure(ValidationError(personError));
    }

    int paise;
    if (amount is int) {
      final err = validateAmountPaise(amount);
      if (err != null) return Failure(ValidationError(err));
      paise = amount;
    } else if (amount is String) {
      final err = validateAmountString(amount);
      if (err != null) return Failure(ValidationError(err));
      paise = Money.parsePaise(amount);
    } else {
      return const Failure(ValidationError('Invalid amount value'));
    }

    final noteError = validateNote(note);
    if (noteError != null) {
      return Failure(ValidationError(noteError));
    }

    final dueError = validateDueDate(dueDate);
    if (dueError != null) {
      return Failure(ValidationError(dueError));
    }

    final trimmedNote = (note != null && note.trim().isNotEmpty) ? note.trim() : null;
    final trimmedDue = (dueDate != null && dueDate.trim().isNotEmpty) ? dueDate.trim() : null;

    return Success(
      ValidatedEntryData(
        personId: personId.trim(),
        type: type,
        amountPaise: paise,
        note: trimmedNote,
        dueDate: trimmedDue,
      ),
    );
  }
}
