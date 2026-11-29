import 'package:flutter_test/flutter_test.dart';
import 'package:android_app/domain/validators/person_validator.dart';

void main() {
  group('PersonValidator', () {
    test('validates valid person with name and TRAI phone', () {
      final res = PersonValidator.validate(
        name: 'Ramesh Kumar',
        phone: '+91 98765-43210',
      );

      expect(res.isSuccess, isTrue);
      expect(res.dataOrNull!.name, equals('Ramesh Kumar'));
      expect(res.dataOrNull!.phone, equals('9876543210'));
    });

    test('validates person without phone (optional)', () {
      final res = PersonValidator.validate(
        name: 'Suresh Patel',
        phone: null,
      );

      expect(res.isSuccess, isTrue);
      expect(res.dataOrNull!.name, equals('Suresh Patel'));
      expect(res.dataOrNull!.phone, isNull);

      final resEmpty = PersonValidator.validate(
        name: 'Suresh Patel',
        phone: '   ',
      );
      expect(resEmpty.isSuccess, isTrue);
      expect(resEmpty.dataOrNull!.phone, isNull);
    });

    test('rejects empty or whitespace-only name', () {
      final resEmpty = PersonValidator.validate(name: '');
      expect(resEmpty.isFailure, isTrue);
      expect(resEmpty.errorOrNull!.message, equals('Enter a name'));

      final resWhitespace = PersonValidator.validate(name: '   ');
      expect(resWhitespace.isFailure, isTrue);
      expect(resWhitespace.errorOrNull!.message, equals('Enter a name'));
    });

    test('rejects name exceeding 60 characters', () {
      final longName = 'A' * 61;
      final res = PersonValidator.validate(name: longName);
      expect(res.isFailure, isTrue);
      expect(res.errorOrNull!.message, equals('Up to 60 characters'));
    });

    test('normalizes Indian phone prefixes (+91, 91, 0) correctly', () {
      expect(PersonValidator.validate(name: 'A', phone: '9876543210').dataOrNull!.phone, equals('9876543210'));
      expect(PersonValidator.validate(name: 'A', phone: '09876543210').dataOrNull!.phone, equals('9876543210'));
      expect(PersonValidator.validate(name: 'A', phone: '+919876543210').dataOrNull!.phone, equals('9876543210'));
      expect(PersonValidator.validate(name: 'A', phone: '919876543210').dataOrNull!.phone, equals('9876543210'));
      expect(PersonValidator.validate(name: 'A', phone: '(098) 765-43210').dataOrNull!.phone, equals('9876543210'));
    });

    test('rejects non-TRAI phone numbers', () {
      // Starts with 5 (must start with 6, 7, 8, or 9)
      final res5 = PersonValidator.validate(name: 'A', phone: '5555555555');
      expect(res5.isFailure, isTrue);
      expect(res5.errorOrNull!.message, contains('starting with 6-9'));

      // Too few digits
      final resShort = PersonValidator.validate(name: 'A', phone: '987654321');
      expect(resShort.isFailure, isTrue);

      // Too many digits
      final resLong = PersonValidator.validate(name: 'A', phone: '987654321000');
      expect(resLong.isFailure, isTrue);

      // Letters in phone
      final resAlpha = PersonValidator.validate(name: 'A', phone: '98765abcde');
      expect(resAlpha.isFailure, isTrue);
    });
  });
}
