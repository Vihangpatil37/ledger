/// Strict money utility for Chai Ledger.
///
/// Rules:
/// - Rejects whitespace-only, signs (+/-), commas, scientific notation (1e-7),
///   more than 2 decimal places, values <= 0, and values > 999,999,999 paise (₹99,99,999.99).
/// - Internal representation is integer paise to eliminate floating-point drift.
class Money {
  static const int maxPaise = 999999999; // ₹99,99,999.99 cap

  static final RegExp _amountRegex = RegExp(r'^\d{1,7}(\.\d{1,2})?$');

  /// Parses a decimal rupee string into exact integer paise.
  ///
  /// Throws [FormatException] if input is invalid or violates constraints.
  static int parsePaise(String input) {
    final trimmed = input.trim();
    if (trimmed.isEmpty) {
      throw const FormatException('Amount is required');
    }

    if (!_amountRegex.hasMatch(trimmed)) {
      throw const FormatException(
        'Invalid amount format. Use positive numbers like 250 or 250.50 (max 7 digits before decimal, max 2 decimals)',
      );
    }

    final parts = trimmed.split('.');
    final rupees = int.parse(parts[0]);
    final paise = parts.length > 1 ? int.parse(parts[1].padRight(2, '0')) : 0;
    final total = rupees * 100 + paise;

    if (total <= 0) {
      throw const FormatException('Amount must be greater than zero');
    }

    if (total > maxPaise) {
      throw const FormatException('Amount exceeds maximum allowed limit (₹99,99,999.99)');
    }

    return total;
  }

  /// Tries to parse a decimal rupee string into integer paise.
  ///
  /// Returns `null` if invalid or out of range.
  static int? tryParsePaise(String input) {
    try {
      return parsePaise(input);
    } catch (_) {
      return null;
    }
  }

  /// Converts integer paise into a canonical 2-decimal rupee string (e.g. 125050 -> "1250.50").
  static String formatPaise(int paise) {
    final isNegative = paise < 0;
    final absPaise = paise.abs();
    final rupees = absPaise ~/ 100;
    final cents = (absPaise % 100).toString().padLeft(2, '0');
    return '${isNegative ? '-' : ''}$rupees.$cents';
  }

  /// Formats integer paise using standard Indian numbering grouping with Latin digits.
  ///
  /// Examples:
  /// - 100000 -> "₹1,000.00"
  /// - 10000000 -> "₹1,00,000.00"
  /// - -50000 -> "-₹500.00"
  static String formatInr(int paise) {
    final isNegative = paise < 0;
    final absPaise = paise.abs();
    final rupees = absPaise ~/ 100;
    final cents = (absPaise % 100).toString().padLeft(2, '0');

    final rupeesStr = rupees.toString();
    String groupedRupees;

    if (rupeesStr.length <= 3) {
      groupedRupees = rupeesStr;
    } else {
      final lastThree = rupeesStr.substring(rupeesStr.length - 3);
      var remaining = rupeesStr.substring(0, rupeesStr.length - 3);
      final groups = <String>[];

      while (remaining.length > 2) {
        groups.insert(0, remaining.substring(remaining.length - 2));
        remaining = remaining.substring(0, remaining.length - 2);
      }
      if (remaining.isNotEmpty) {
        groups.insert(0, remaining);
      }
      groupedRupees = '${groups.join(',')},$lastThree';
    }

    return '${isNegative ? '-' : ''}₹$groupedRupees.$cents';
  }

  /// Calculates 100% and 50% split amounts for settling balance without fractional drift.
  static SettleSplits calculateSettleSplits(int balancePaise) {
    final absPaise = balancePaise.abs();
    final halfPaise = absPaise ~/ 2;
    return SettleSplits(
      absPaise: absPaise,
      fullAmount: formatPaise(absPaise),
      halfPaise: halfPaise,
      halfAmount: formatPaise(halfPaise),
    );
  }
}

class SettleSplits {
  final int absPaise;
  final String fullAmount;
  final int halfPaise;
  final String halfAmount;

  const SettleSplits({
    required this.absPaise,
    required this.fullAmount,
    required this.halfPaise,
    required this.halfAmount,
  });
}
