/// Domain enums for Chai Ledger.
library;

enum EntryType {
  gave('GAVE'),
  received('RECEIVED');

  final String value;
  const EntryType(this.value);

  static EntryType fromString(String raw) {
    final lower = raw.trim().toLowerCase();
    if (lower.contains('gave') ||
        lower.contains('udhar') ||
        lower.contains('debit') ||
        lower.contains('diya') ||
        lower.contains('out')) {
      return EntryType.gave;
    }
    if (lower.contains('received') ||
        lower.contains('jama') ||
        lower.contains('credit') ||
        lower.contains('liya') ||
        lower.contains('in') ||
        lower.contains('payment')) {
      return EntryType.received;
    }
    throw ArgumentError('Invalid EntryType: $raw');
  }

  static EntryType? tryFromString(String? raw) {
    if (raw == null) return null;
    try {
      return fromString(raw);
    } catch (_) {
      return null;
    }
  }
}

enum PromiseStatus {
  pending('PENDING'),
  kept('KEPT'),
  broken('BROKEN'),
  rescheduled('RESCHEDULED');

  final String value;
  const PromiseStatus(this.value);

  static PromiseStatus fromString(String raw) {
    final upper = raw.trim().toUpperCase();
    for (final s in PromiseStatus.values) {
      if (s.value == upper) return s;
    }
    return PromiseStatus.pending;
  }
}

enum PaymentMode {
  cash('CASH', 'Cash'),
  upi('UPI', 'UPI'),
  bank('BANK', 'Bank');

  final String value;
  final String label;
  const PaymentMode(this.value, this.label);

  static PaymentMode? tryFromString(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    final upper = raw.trim().toUpperCase();
    for (final m in PaymentMode.values) {
      if (m.value == upper) return m;
    }
    return null;
  }
}

enum ReliabilityTier {
  excellent('EXCELLENT', 'Excellent'),
  moderate('MODERATE', 'Moderate'),
  risky('RISKY', 'Risky'),
  newCustomer('NEW', 'New');

  final String code;
  final String label;
  const ReliabilityTier(this.code, this.label);
}

enum FollowUpUrgency {
  brokenPromise('BROKEN_PROMISE'),
  overdue('OVERDUE'),
  dueToday('DUE_TODAY'),
  dueSoon('DUE_SOON');

  final String value;
  const FollowUpUrgency(this.value);
}

enum TrashItemType {
  person('PERSON'),
  entry('ENTRY');

  final String value;
  const TrashItemType(this.value);
}
