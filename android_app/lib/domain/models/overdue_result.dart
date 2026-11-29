import 'entry_model.dart';

class OverdueResult {
  final bool isOverdue;
  final int overduePaise;
  final int totalUnpaidPaise;
  final EntryModel? oldestOverdueEntry;
  final int daysOverdue;

  const OverdueResult({
    required this.isOverdue,
    required this.overduePaise,
    required this.totalUnpaidPaise,
    this.oldestOverdueEntry,
    this.daysOverdue = 0,
  });

  static const zero = OverdueResult(
    isOverdue: false,
    overduePaise: 0,
    totalUnpaidPaise: 0,
    oldestOverdueEntry: null,
    daysOverdue: 0,
  );

  @override
  String toString() =>
      'OverdueResult(isOverdue: $isOverdue, overduePaise: $overduePaise, days: $daysOverdue, oldestDue: ${oldestOverdueEntry?.dueDate})';
}
