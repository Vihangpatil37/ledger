import 'package:flutter_test/flutter_test.dart';
import 'package:android_app/core/dates.dart';

void main() {
  group('Dates calendar validation', () {
    test('valid calendar dates pass', () {
      expect(Dates.isValidDateString('2026-11-29'), isTrue);
      expect(Dates.isValidDateString('2024-02-29'), isTrue); // leap year
    });

    test('invalid calendar dates fail round-trip', () {
      expect(Dates.isValidDateString('2026-02-30'), isFalse);
      expect(Dates.isValidDateString('2025-02-29'), isFalse);
      expect(Dates.isValidDateString('2026-04-31'), isFalse);
      expect(Dates.isValidDateString('not-a-date'), isFalse);
    });
  });

  group('Dates IST calculation', () {
    test('IST offset is +05:30', () {
      // 18:29 UTC on 2026-11-28 -> 23:59 IST on 2026-11-28
      final dt1 = DateTime.utc(2026, 11, 28, 18, 29);
      expect(Dates.todayIst(dt1), '2026-11-28');

      // 18:31 UTC on 2026-11-28 -> 00:01 IST on 2026-11-29
      final dt2 = DateTime.utc(2026, 11, 28, 18, 31);
      expect(Dates.todayIst(dt2), '2026-11-29');
    });

    test('isOverdue check against IST today', () {
      final ref = DateTime.utc(2026, 11, 29, 12, 0); // 2026-11-29 in IST
      expect(Dates.isOverdue('2026-11-28', ref), isTrue);
      expect(Dates.isOverdue('2026-11-29', ref), isFalse);
      expect(Dates.isOverdue('2026-11-30', ref), isFalse);
    });

    test('presets: +2d, +3d, +1w', () {
      final ref = DateTime.utc(2026, 11, 29, 0, 0); // 2026-11-29 IST (Sunday)
      expect(Dates.promisePlus2Days(ref), '2026-12-01');
      expect(Dates.promisePlus3Days(ref), '2026-12-02');
      expect(Dates.promisePlus1Week(ref), '2026-12-06');
    });

    test('formatDisplayDate and formatTodayHeader', () {
      final ref = DateTime.utc(2026, 12, 1, 6, 0); // 2026-12-01 IST (Tuesday)
      expect(Dates.formatDisplayDate('2026-12-01', ref), 'Today');
      expect(Dates.formatDisplayDate('2026-11-30', ref), 'Yesterday');
      expect(Dates.formatDisplayDate('2026-12-02', ref), 'Tomorrow');
      expect(Dates.formatDisplayDate('2026-11-15', ref), '15 Nov 2026');
      expect(Dates.formatTodayHeader(ref), 'Tue, 1 Dec 2026');
    });
  });
}
