import 'package:flutter_test/flutter_test.dart';
import 'package:android_app/domain/models/entry_model.dart';
import 'package:android_app/domain/models/enums.dart';
import 'package:android_app/domain/services/reliability_service.dart';

void main() {
  group('ReliabilityService', () {
    final refDate = DateTime.parse('2026-06-15T12:00:00+05:30');

    test('returns NEW tier when customer has no transactions or < 2 settled loans without overdue', () {
      final emptyResult = ReliabilityService.computeScore(
        entries: [],
        brokenPromisesCount: 0,
        referenceDate: refDate,
      );
      expect(emptyResult.tier, equals(ReliabilityTier.newCustomer));
      expect(emptyResult.score, equals(100));
      expect(emptyResult.totalSettledCount, equals(0));

      // 1 open loan, not yet overdue (due 2026-06-20)
      final oneLoan = ReliabilityService.computeScore(
        entries: [
          EntryModel(
            id: 'l1',
            personId: 'p1',
            type: EntryType.gave,
            amountPaise: 50000,
            dueDate: '2026-06-20',
            createdAt: DateTime.parse('2026-06-01T10:00:00Z'),
          ),
        ],
        brokenPromisesCount: 0,
        referenceDate: refDate,
      );
      expect(oneLoan.tier, equals(ReliabilityTier.newCustomer));
      expect(oneLoan.totalSettledCount, equals(0));
    });

    test('calculates 100% on-time and EXCELLENT tier (>=85) for prompt repayments', () {
      final entries = [
        // Loan 1: ₹1,000, due 2026-01-10
        EntryModel(
          id: 'l1',
          personId: 'p1',
          type: EntryType.gave,
          amountPaise: 100000,
          dueDate: '2026-01-10',
          createdAt: DateTime.parse('2026-01-01T00:00:00Z'),
        ),
        // Repayment 1: 4 days later (on-time)
        EntryModel(
          id: 'r1',
          personId: 'p1',
          type: EntryType.received,
          amountPaise: 100000,
          createdAt: DateTime.parse('2026-01-05T00:00:00Z'),
        ),
        // Loan 2: ₹500, due 2026-01-20
        EntryModel(
          id: 'l2',
          personId: 'p1',
          type: EntryType.gave,
          amountPaise: 50000,
          dueDate: '2026-01-20',
          createdAt: DateTime.parse('2026-01-12T00:00:00Z'),
        ),
        // Repayment 2: 3 days later (on-time)
        EntryModel(
          id: 'r2',
          personId: 'p1',
          type: EntryType.received,
          amountPaise: 50000,
          createdAt: DateTime.parse('2026-01-15T00:00:00Z'),
        ),
      ];

      final res = ReliabilityService.computeScore(
        entries: entries,
        brokenPromisesCount: 0,
        referenceDate: DateTime.parse('2026-01-25T00:00:00Z'),
      );

      expect(res.tier, equals(ReliabilityTier.excellent));
      expect(res.onTimeRate, equals(100));
      expect(res.score, greaterThanOrEqualTo(85));
      expect(res.totalSettledCount, equals(2));
      expect(res.avgRepayDays, closeTo(3.5, 0.1));
    });

    test('classifies as RISKY (<60) or MODERATE when repayment was late and dueDate breached', () {
      final entries = [
        EntryModel(
          id: 'l1',
          personId: 'p1',
          type: EntryType.gave,
          amountPaise: 100000,
          dueDate: '2026-01-05',
          createdAt: DateTime.parse('2026-01-01T00:00:00Z'),
        ),
        // Paid 20 days late on Jan 25
        EntryModel(
          id: 'r1',
          personId: 'p1',
          type: EntryType.received,
          amountPaise: 100000,
          createdAt: DateTime.parse('2026-01-25T00:00:00Z'),
        ),
        EntryModel(
          id: 'l2',
          personId: 'p1',
          type: EntryType.gave,
          amountPaise: 100000,
          dueDate: '2026-02-05',
          createdAt: DateTime.parse('2026-02-01T00:00:00Z'),
        ),
        // Paid 23 days late on Feb 28
        EntryModel(
          id: 'r2',
          personId: 'p1',
          type: EntryType.received,
          amountPaise: 100000,
          createdAt: DateTime.parse('2026-02-28T00:00:00Z'),
        ),
      ];

      final res = ReliabilityService.computeScore(
        entries: entries,
        brokenPromisesCount: 0,
        referenceDate: DateTime.parse('2026-03-01T00:00:00Z'),
      );

      expect(res.onTimeRate, equals(0));
      expect(res.score, lessThan(60));
      expect(res.tier, equals(ReliabilityTier.risky));
    });

    test('penalizes score heavily (-15 per broken promise)', () {
      final entries = [
        EntryModel(
          id: 'l1',
          personId: 'p1',
          type: EntryType.gave,
          amountPaise: 100000,
          dueDate: '2026-01-10',
          createdAt: DateTime.parse('2026-01-01T00:00:00Z'),
        ),
        EntryModel(
          id: 'r1',
          personId: 'p1',
          type: EntryType.received,
          amountPaise: 100000,
          createdAt: DateTime.parse('2026-01-06T00:00:00Z'),
        ),
        EntryModel(
          id: 'l2',
          personId: 'p1',
          type: EntryType.gave,
          amountPaise: 100000,
          dueDate: '2026-01-20',
          createdAt: DateTime.parse('2026-01-12T00:00:00Z'),
        ),
        EntryModel(
          id: 'r2',
          personId: 'p1',
          type: EntryType.received,
          amountPaise: 100000,
          createdAt: DateTime.parse('2026-01-16T00:00:00Z'),
        ),
      ];

      final cleanResult = ReliabilityService.computeScore(
        entries: entries,
        brokenPromisesCount: 0,
        referenceDate: DateTime.parse('2026-01-25T00:00:00Z'),
      );

      final penalizedResult = ReliabilityService.computeScore(
        entries: entries,
        brokenPromisesCount: 2, // -30 penalty
        referenceDate: DateTime.parse('2026-01-25T00:00:00Z'),
      );

      expect(penalizedResult.score, equals(cleanResult.score - 30));
    });
  });
}
