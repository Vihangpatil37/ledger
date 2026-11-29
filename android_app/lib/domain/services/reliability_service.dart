import 'dart:math' as math;
import '../../core/dates.dart';
import '../models/entry_model.dart';
import '../models/enums.dart';
import '../models/reliability_score.dart';

class _OpenLoan {
  final int amountPaise;
  int unpaidPaise;
  final DateTime createdAt;
  final String? dueDate;

  _OpenLoan({
    required this.amountPaise,
    required this.unpaidPaise,
    required this.createdAt,
    this.dueDate,
  });
}

/// Customer Reliability Scoring Engine.
///
/// Features:
/// - 0 to 100 algorithmic score.
/// - Matches repayments against loans in chronological FIFO order across lifetime active entries.
/// - Calculates on-time rate (60% weight) and turnaround speed (40% weight).
/// - Deducts 15 points per broken promise (-15 penalty).
/// - Classifies as NEW tier when customer has < 2 settled loans and 0 overdue loans.
/// - Tiers: EXCELLENT (>= 85), MODERATE (60..84), RISKY (< 60).
class ReliabilityService {
  static ReliabilityScore computeScore({
    required List<EntryModel> entries,
    int brokenPromisesCount = 0,
    DateTime? referenceDate,
  }) {
    final active = entries.where((e) => !e.isDeleted).toList();

    if (active.isEmpty) {
      return ReliabilityScore(
        score: 100,
        tier: ReliabilityTier.newCustomer,
        label: ReliabilityTier.newCustomer.label,
        onTimeRate: 100,
        avgRepayDays: 0.0,
        totalSettledCount: 0,
        brokenPromisesCount: brokenPromisesCount,
      );
    }

    // Sort chronological (oldest first)
    final sorted = List<EntryModel>.from(active)
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));

    final openLoans = <_OpenLoan>[];
    int settledCount = 0;
    int onTimeCount = 0;
    int totalTurnaroundDays = 0;

    for (final entry in sorted) {
      if (entry.type == EntryType.gave) {
        openLoans.add(
          _OpenLoan(
            amountPaise: entry.amountPaise,
            unpaidPaise: entry.amountPaise,
            createdAt: entry.createdAt,
            dueDate: entry.dueDate,
          ),
        );
      } else if (entry.type == EntryType.received) {
        int paymentLeft = entry.amountPaise;

        for (final loan in openLoans) {
          if (loan.unpaidPaise <= 0) continue;

          final applied = math.min(paymentLeft, loan.unpaidPaise);
          loan.unpaidPaise -= applied;
          paymentLeft -= applied;

          // If this payment completely settled this loan
          if (loan.unpaidPaise == 0) {
            settledCount += 1;
            final diffMs = entry.createdAt.difference(loan.createdAt).inMilliseconds;
            final days = math.max(0, (diffMs / (1000 * 60 * 60 * 24)).round());
            totalTurnaroundDays += days;

            // Check if settled on time
            if (loan.dueDate != null && loan.dueDate!.trim().isNotEmpty) {
              final paymentDateIst = Dates.formatDate(Dates.nowIst(entry.createdAt));
              if (paymentDateIst.compareTo(loan.dueDate!.trim()) <= 0) {
                onTimeCount += 1;
              }
            } else {
              // No due date set: default counts as on-time
              onTimeCount += 1;
            }
          }

          if (paymentLeft <= 0) break;
        }
      }
    }

    // Check open loans that are already overdue past referenceDate
    final todayIst = Dates.todayIst(referenceDate);
    int overdueOpenLoans = 0;
    for (final loan in openLoans) {
      if (loan.unpaidPaise > 0 && loan.dueDate != null && loan.dueDate!.trim().isNotEmpty) {
        if (loan.dueDate!.trim().compareTo(todayIst) < 0) {
          overdueOpenLoans += 1;
        }
      }
    }

    // If fewer than 2 settled transactions and 0 overdue loans -> NEW tier
    if (settledCount < 2 && overdueOpenLoans == 0) {
      final avgDays = settledCount > 0
          ? (totalTurnaroundDays / settledCount)
          : 0.0;
      return ReliabilityScore(
        score: 100,
        tier: ReliabilityTier.newCustomer,
        label: ReliabilityTier.newCustomer.label,
        onTimeRate: 100,
        avgRepayDays: (avgDays * 10).round() / 10.0,
        totalSettledCount: settledCount,
        brokenPromisesCount: brokenPromisesCount,
      );
    }

    final totalEvaluated = settledCount + overdueOpenLoans;
    final onTimeRate =
        totalEvaluated > 0 ? ((onTimeCount / totalEvaluated) * 100).round() : 100;
    final avgRepayDays = settledCount > 0
        ? ((totalTurnaroundDays / settledCount) * 10).round() / 10.0
        : 0.0;

    // Turnaround speed scoring (0-100)
    int turnaroundScore = 100;
    if (avgRepayDays <= 7) {
      turnaroundScore = 100;
    } else if (avgRepayDays <= 15) {
      turnaroundScore = 85;
    } else if (avgRepayDays <= 30) {
      turnaroundScore = 70;
    } else if (avgRepayDays <= 60) {
      turnaroundScore = 50;
    } else {
      turnaroundScore = 30;
    }

    // 60% on-time rate, 40% speed, -15 penalty per broken promise
    final rawScore =
        (0.6 * onTimeRate + 0.4 * turnaroundScore).round() - (brokenPromisesCount * 15);
    final score = rawScore.clamp(0, 100);

    ReliabilityTier tier;
    if (score >= 85) {
      tier = ReliabilityTier.excellent;
    } else if (score < 60) {
      tier = ReliabilityTier.risky;
    } else {
      tier = ReliabilityTier.moderate;
    }

    return ReliabilityScore(
      score: score,
      tier: tier,
      label: tier.label,
      onTimeRate: onTimeRate,
      avgRepayDays: avgRepayDays,
      totalSettledCount: settledCount,
      brokenPromisesCount: brokenPromisesCount,
    );
  }
}
