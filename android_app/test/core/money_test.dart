import 'package:flutter_test/flutter_test.dart';
import 'package:android_app/core/money.dart';

void main() {
  group('Money.parsePaise', () {
    test('parses valid integer rupee strings', () {
      expect(Money.parsePaise('1'), 100);
      expect(Money.parsePaise('250'), 25000);
      expect(Money.parsePaise('1000'), 100000);
    });

    test('parses valid decimal rupee strings', () {
      expect(Money.parsePaise('0.5'), 50);
      expect(Money.parsePaise('0.05'), 5);
      expect(Money.parsePaise('250.50'), 25050);
      expect(Money.parsePaise('250.5'), 25050);
      expect(Money.parsePaise('9999999.99'), 999999999);
    });

    test('rejects <= 0', () {
      expect(() => Money.parsePaise('0'), throwsFormatException);
      expect(() => Money.parsePaise('0.0'), throwsFormatException);
      expect(() => Money.parsePaise('0.00'), throwsFormatException);
    });

    test('rejects whitespace, signs, commas, scientific notation', () {
      expect(() => Money.parsePaise(''), throwsFormatException);
      expect(() => Money.parsePaise('   '), throwsFormatException);
      expect(() => Money.parsePaise('+100'), throwsFormatException);
      expect(() => Money.parsePaise('-100'), throwsFormatException);
      expect(() => Money.parsePaise('5,000'), throwsFormatException);
      expect(() => Money.parsePaise('1e-7'), throwsFormatException);
      expect(() => Money.parsePaise('1e5'), throwsFormatException);
      expect(() => Money.parsePaise('1.234'), throwsFormatException);
      expect(() => Money.parsePaise('abc'), throwsFormatException);
    });

    test('enforces max 999,999,999 paise limit', () {
      expect(() => Money.parsePaise('10000000'), throwsFormatException);
    });
  });

  group('Money.formatPaise & formatInr', () {
    test('formatPaise', () {
      expect(Money.formatPaise(100), '1.00');
      expect(Money.formatPaise(125050), '1250.50');
      expect(Money.formatPaise(-500), '-5.00');
    });

    test('formatInr with Indian numbering grouping', () {
      expect(Money.formatInr(100000), '₹1,000.00');
      expect(Money.formatInr(10000000), '₹1,00,000.00');
      expect(Money.formatInr(999999999), '₹99,99,999.99');
      expect(Money.formatInr(-50000), '-₹500.00');
    });

    test('calculateSettleSplits', () {
      final splits = Money.calculateSettleSplits(125050);
      expect(splits.absPaise, 125050);
      expect(splits.fullAmount, '1250.50');
      expect(splits.halfPaise, 62525);
      expect(splits.halfAmount, '625.25');
    });
  });
}
