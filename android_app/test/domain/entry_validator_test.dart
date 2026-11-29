import 'package:flutter_test/flutter_test.dart';
import 'package:android_app/core/money.dart';
import 'package:android_app/domain/models/enums.dart';
import 'package:android_app/domain/validators/entry_validator.dart';

void main() {
  group('EntryValidator', () {
    const validPersonId = '550e8400-e29b-41d4-a716-446655440000';

    test('validates valid entry with integer paise', () {
      final res = EntryValidator.validate(
        personId: validPersonId,
        type: EntryType.gave,
        amount: 25050, // ₹250.50
        note: 'Tea & snacks',
        dueDate: '2026-12-01',
      );

      expect(res.isSuccess, isTrue);
      final data = res.dataOrNull!;
      expect(data.personId, equals(validPersonId));
      expect(data.type, equals(EntryType.gave));
      expect(data.amountPaise, equals(25050));
      expect(data.note, equals('Tea & snacks'));
      expect(data.dueDate, equals('2026-12-01'));
    });

    test('validates valid entry with decimal string', () {
      final res = EntryValidator.validate(
        personId: validPersonId,
        type: EntryType.received,
        amount: '500.00',
      );

      expect(res.isSuccess, isTrue);
      expect(res.dataOrNull!.amountPaise, equals(50000));
      expect(res.dataOrNull!.note, isNull);
      expect(res.dataOrNull!.dueDate, isNull);
    });

    test('rejects amount <= 0', () {
      final resZero = EntryValidator.validate(
        personId: validPersonId,
        type: EntryType.gave,
        amount: 0,
      );
      expect(resZero.isFailure, isTrue);
      expect(resZero.errorOrNull!.message, contains('more than 0'));

      final resNegative = EntryValidator.validate(
        personId: validPersonId,
        type: EntryType.gave,
        amount: -500,
      );
      expect(resNegative.isFailure, isTrue);
    });

    test('rejects amount exceeding 999999999 paise (₹99,99,999.99 cap)', () {
      final resMax = EntryValidator.validate(
        personId: validPersonId,
        type: EntryType.gave,
        amount: Money.maxPaise,
      );
      expect(resMax.isSuccess, isTrue);

      final resExceed = EntryValidator.validate(
        personId: validPersonId,
        type: EntryType.gave,
        amount: Money.maxPaise + 1,
      );
      expect(resExceed.isFailure, isTrue);
      expect(resExceed.errorOrNull!.message, contains('maximum allowed limit'));
    });

    test('rejects invalid or empty personId', () {
      final resEmpty = EntryValidator.validate(
        personId: '',
        type: EntryType.gave,
        amount: 1000,
      );
      expect(resEmpty.isFailure, isTrue);
      expect(resEmpty.errorOrNull!.message, equals('Pick a person'));

      final resInvalidUuid = EntryValidator.validate(
        personId: 'not-a-uuid',
        type: EntryType.gave,
        amount: 1000,
      );
      expect(resInvalidUuid.isFailure, isTrue);
      expect(resInvalidUuid.errorOrNull!.message, equals('Invalid person ID'));
    });

    test('rejects note longer than 200 characters', () {
      final longNote = 'a' * 201;
      final res = EntryValidator.validate(
        personId: validPersonId,
        type: EntryType.gave,
        amount: 1000,
        note: longNote,
      );
      expect(res.isFailure, isTrue);
      expect(res.errorOrNull!.message, contains('Up to 200 characters'));
    });

    test('rejects invalid calendar dueDate', () {
      // Leap day in non-leap year
      final resLeap = EntryValidator.validate(
        personId: validPersonId,
        type: EntryType.gave,
        amount: 1000,
        dueDate: '2026-02-29',
      );
      expect(resLeap.isFailure, isTrue);
      expect(resLeap.errorOrNull!.message, contains('valid calendar date'));

      // Month overflow
      final resMonth = EntryValidator.validate(
        personId: validPersonId,
        type: EntryType.gave,
        amount: 1000,
        dueDate: '2026-13-01',
      );
      expect(resMonth.isFailure, isTrue);

      // Malformed date
      final resMalformed = EntryValidator.validate(
        personId: validPersonId,
        type: EntryType.gave,
        amount: 1000,
        dueDate: 'invalid-date',
      );
      expect(resMalformed.isFailure, isTrue);
    });
  });
}
