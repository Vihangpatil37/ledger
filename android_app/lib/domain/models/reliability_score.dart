import 'enums.dart';

class ReliabilityScore {
  final int score;
  final ReliabilityTier tier;
  final String label;
  final int onTimeRate;
  final double avgRepayDays;
  final int totalSettledCount;
  final int brokenPromisesCount;

  const ReliabilityScore({
    required this.score,
    required this.tier,
    required this.label,
    required this.onTimeRate,
    required this.avgRepayDays,
    required this.totalSettledCount,
    required this.brokenPromisesCount,
  });

  Map<String, dynamic> toJson() {
    return {
      'score': score,
      'tier': tier.code,
      'label': label,
      'onTimeRate': onTimeRate,
      'avgRepayDays': avgRepayDays,
      'totalSettledCount': totalSettledCount,
      'brokenPromisesCount': brokenPromisesCount,
    };
  }

  @override
  String toString() =>
      'ReliabilityScore(score: $score, tier: ${tier.code}, onTimeRate: $onTimeRate%, avgDays: $avgRepayDays, settled: $totalSettledCount, brokenPromises: $brokenPromisesCount)';
}
