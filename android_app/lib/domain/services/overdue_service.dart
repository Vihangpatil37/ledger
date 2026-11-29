import 'dart:math' as math;
import '../../core/dates.dart';
import '../models/entry_model.dart';
import '../models/enums.dart';
import '../models/overdue_result.dart';

/// Chronological FIFO Overdue Calculation Engine.
///
/// Rules:
/// - Evaluates over all active entries without any 365-day truncation or cutoff.
/// - pool = sum(all active RECEIVED entries).
/// - Active GAVE entries are sorted chronologically (oldest createdAt first).
/// - Payments from pool settle loans in strict FIFO order.
/// - Any remaining balance on a loan is overdue if its dueDate < today in IST.
class OverdueService {
  /// Calculates overdue status and amounts using chronological FIFO matching.
  static OverdueResult calculateOverdue(
    List<EntryModel> entries, {
    DateTime? referenceDate,
  }) {
    final active = entries.where((e) => !e.isDeleted).toList();
    if (active.isEmpty) {
      return OverdueResult.zero;
    }

    // 1. Total payment pool from all active RECEIVED entries
    final totalReceived = active
        .where((e) => e.type == EntryType.received)
        .fold<int>(0, (sum, e) => sum + e.amountPaise);

    int pool = totalReceived;

    // 2. Active GAVE entries sorted chronologically (oldest first)
    final gaveEntries = active
        .where((e) => e.type == EntryType.gave)
        .toList()
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));

    int overduePaise = 0;
    int totalUnpaidPaise = 0;
    EntryModel? oldestOverdueEntry;

    for (final entry in gaveEntries) {
      final loanAmount = entry.amountPaise;
      final covered = math.min(pool, loanAmount);
      final unpaid = loanAmount - covered;
      pool -= covered;

      totalUnpaidPaise += unpaid;

      if (unpaid > 0 && entry.dueDate != null && entry.dueDate!.trim().isNotEmpty) {
        if (Dates.isOverdue(entry.dueDate, referenceDate)) {
          overduePaise += unpaid;
          oldestOverdueEntry ??= entry;
        }
      }
    }

    final isOverdue = overduePaise > 0;
    int daysOverdue = 0;
    if (isOverdue && oldestOverdueEntry?.dueDate != null) {
      final diff = Dates.daysDiffFromToday(oldestOverdueEntry!.dueDate!, referenceDate);
      daysOverdue = diff < 0 ? diff.abs() : 0;
    }

    return OverdueResult(
      isOverdue: isOverdue,
      overduePaise: overduePaise,
      totalUnpaidPaise: totalUnpaidPaise,
      oldestOverdueEntry: oldestOverdueEntry,
      daysOverdue: daysOverdue,
    );
  }

  /// Quick boolean check whether a person's entries currently have an overdue balance.
  static bool isPersonOverdue(
    List<EntryModel> entries, {
    DateTime? referenceDate,
  }) {
    return calculateOverdue(entries, referenceDate: referenceDate).isOverdue;
  }
}
