import 'package:flutter_test/flutter_test.dart';
import 'package:android_app/core/amount_calculator.dart';

void main() {
  group('AmountCalculator', () {
    test('evaluates plain numbers', () {
      expect(AmountCalculator.evaluateToPaise('150'), 15000);
      expect(AmountCalculator.evaluateToPaise('12.50'), 1250);
    });

    test('evaluates +, -, *, / with standard operator precedence', () {
      expect(AmountCalculator.evaluateToPaise('100+50'), 15000);
      expect(AmountCalculator.evaluateToPaise('120+80*2'), 28000);
      expect(AmountCalculator.evaluateToPaise('500-125.50'), 37450);
      expect(AmountCalculator.evaluateToPaise('300÷4'), 7500);
      expect(AmountCalculator.evaluateToPaise('25×3+25'), 10000);
    });

    test('rejects invalid expressions, division by zero, and <= 0 results', () {
      expect(AmountCalculator.evaluateToPaise('100+'), isNull);
      expect(AmountCalculator.evaluateToPaise('100/0'), isNull);
      expect(AmountCalculator.evaluateToPaise('50-100'), isNull);
      expect(AmountCalculator.evaluateToPaise('50-50'), isNull);
      expect(AmountCalculator.evaluateToPaise('10000000*2'), isNull);
    });
  });
}
