import 'package:flutter_test/flutter_test.dart';
import 'package:android_app/core/phone.dart';

void main() {
  group('PhoneUtils.normalizeIndianPhone', () {
    test('normalizes 10-digit national number', () {
      expect(PhoneUtils.normalizeIndianPhone('9876543210'), '9876543210');
      expect(PhoneUtils.normalizeIndianPhone('6123456789'), '6123456789');
    });

    test('normalizes numbers with 91, +91 or 0 prefix', () {
      expect(PhoneUtils.normalizeIndianPhone('+919876543210'), '9876543210');
      expect(PhoneUtils.normalizeIndianPhone('+91 98765 43210'), '9876543210');
      expect(PhoneUtils.normalizeIndianPhone('919876543210'), '9876543210');
      expect(PhoneUtils.normalizeIndianPhone('09876543210'), '9876543210');
    });

    test('rejects non-TRAI numbers (starting with 1-5 or wrong length)', () {
      expect(PhoneUtils.normalizeIndianPhone('5876543210'), isNull);
      expect(PhoneUtils.normalizeIndianPhone('123456'), isNull);
      expect(PhoneUtils.normalizeIndianPhone('987654321012'), isNull);
      expect(PhoneUtils.normalizeIndianPhone('abcd-efgh-ij'), isNull);
    });

    test('formatIndianPhone displays +91 XXXXX XXXXX', () {
      expect(PhoneUtils.formatIndianPhone('9876543210'), '+91 98765 43210');
    });

    test('toWaMeDigits returns 91xxxxxxxxxx', () {
      expect(PhoneUtils.toWaMeDigits('9876543210'), '919876543210');
    });
  });
}
