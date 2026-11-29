import 'package:flutter_test/flutter_test.dart';
import 'package:android_app/domain/models/entry_model.dart';
import 'package:android_app/domain/models/enums.dart';
import 'package:android_app/domain/services/overdue_service.dart';

void main() {
  group('OverdueService (FIFO Chronological Engine)', () {
    final refDate = DateTime.parse('2026-06-15T12:00:00+05:30');

    test('returns zero result for empty entries', () {
      final res = OverdueService.calculateOverdue([], referenceDate: refDate);
      expect(res.isOverdue, isFalse);
      expect(res.overduePaise, equals(0));
      expect(res.daysOverdue, equals(0));
      expect(res.oldestOverdueEntry, isNull);
    });

    test('settles loans in strict FIFO order', () {
      final entries = [
        // Loan 1: ₹100, due 2026-06-01 (overdue past 2026-06-15)
        EntryModel(
          id: 'l1',
          personId: 'p1',
          type: EntryType.gave,
          amountPaise: 10000,
          dueDate: '2026-06-01',
          createdAt: DateTime.parse('2026-05-01T10:00:00Z'),
        ),
        // Loan 2: ₹200, due 2026-06-10 (overdue past 2026-06-15)
        EntryModel(
          id: 'l2',
          personId: 'p1',
          type: EntryType.gave,
          amountPaise: 20000,
          dueDate: '2026-06-10',
          createdAt: DateTime.parse('2026-05-05T10:00:00Z'),
        ),
        // Payment: ₹150 -> clears Loan 1 (₹100) and ₹50 of Loan 2
        EntryModel(
          id: 'r1',
          personId: 'p1',
          type: EntryType.received,
          amountPaise: 15000,
          createdAt: DateTime.parse('2026-05-10T10:00:00Z'),
        ),
      ];

      final res = OverdueService.calculateOverdue(entries, referenceDate: refDate);

      expect(res.isOverdue, isTrue);
      // Unpaid balance on Loan 2 is ₹150 (15000 paise)
      expect(res.overduePaise, equals(15000));
      expect(res.totalUnpaidPaise, equals(15000));
      expect(res.oldestOverdueEntry?.id, equals('l2'));
      // 2026-06-15 vs 2026-06-10 -> 5 days overdue
      expect(res.daysOverdue, equals(5));
    });

    test('solves naive lifetime-sum bug correctly via FIFO', () {
      // Scenario:
      // Loan 1 (earlier): ₹500 without dueDate (or future dueDate)
      // Loan 2 (later): ₹500 with past dueDate (2026-06-05)
      // Payment: ₹500
      // In naive sum: overdueGave (500) <= totalReceived (500) -> false negative!
      // In FIFO: Payment covers Loan 1 first. Loan 2 is completely unpaid and overdue!
      final entries = [
        EntryModel(
          id: 'l1',
          personId: 'p1',
          type: EntryType.gave,
          amountPaise: 50000,
          dueDate: null, // open-ended loan
          createdAt: DateTime.parse('2026-05-01T10:00:00Z'),
        ),
        EntryModel(
          id: 'l2',
          personId: 'p1',
          type: EntryType.gave,
          amountPaise: 50000,
          dueDate: '2026-06-05', // overdue relative to 2026-06-15
          createdAt: DateTime.parse('2026-05-10T10:00:00Z'),
        ),
        EntryModel(
          id: 'r1',
          personId: 'p1',
          type: EntryType.received,
          amountPaise: 50000,
          createdAt: DateTime.parse('2026-05-15T10:00:00Z'),
        ),
      ];

      final res = OverdueService.calculateOverdue(entries, referenceDate: refDate);

      expect(res.isOverdue, isTrue);
      expect(res.overduePaise, equals(50000));
      expect(res.oldestOverdueEntry?.id, equals('l2'));
    });

    test('evaluates entries beyond 365 days without truncation', () {
      // 450 days ago in 2025
      final entries = [
        EntryModel(
          id: 'old-loan',
          personId: 'p1',
          type: EntryType.gave,
          amountPaise: 10000,
          dueDate: '2025-01-01',
          createdAt: DateTime.parse('2024-12-01T10:00:00Z'),
        ),
      ];

      final res = OverdueService.calculateOverdue(entries, referenceDate: refDate);
      expect(res.isOverdue, isTrue);
      expect(res.overduePaise, equals(10000));
      expect(res.daysOverdue, greaterThan(365));
    });

    test('returns not overdue when repayment covers entire loan', () {
      final entries = [
        EntryModel(
          id: 'l1',
          personId: 'p1',
          type: EntryType.gave,
          amountPaise: 25000,
          dueDate: '2026-06-01',
          createdAt: DateTime.parse('2026-05-01T10:00:00Z'),
        ),
        EntryModel(
          id: 'r1',
          personId: 'p1',
          type: EntryType.received,
          amountPaise: 25000,
          createdAt: DateTime.parse('2026-06-02T10:00:00Z'),
        ),
      ];

      final res = OverdueService.calculateOverdue(entries, referenceDate: refDate);
      expect(res.isOverdue, isFalse);
      expect(res.overduePaise, equals(0));
    });
  });
}
