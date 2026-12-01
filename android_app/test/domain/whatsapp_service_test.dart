import 'package:flutter_test/flutter_test.dart';
import 'package:android_app/domain/models/entry_model.dart';
import 'package:android_app/domain/models/enums.dart';
import 'package:android_app/domain/models/person_model.dart';
import 'package:android_app/domain/models/profile_model.dart';
import 'package:android_app/domain/services/whatsapp_service.dart';

void main() {
  group('WhatsAppService', () {
    final refDate = DateTime.parse('2026-06-15T12:00:00+05:30');

    test('normalizeWaPhone normalizes standard Indian numbers', () {
      expect(WhatsAppService.normalizeWaPhone('9876543210'), equals('919876543210'));
      expect(WhatsAppService.normalizeWaPhone('+91 98765 43210'), equals('919876543210'));
      expect(WhatsAppService.normalizeWaPhone('09876543210'), equals('919876543210'));
      expect(WhatsAppService.normalizeWaPhone('invalid'), isNull);
      expect(WhatsAppService.normalizeWaPhone(null), isNull);
    });

    test('universalWaLink encodes message parameter correctly', () {
      final link = WhatsAppService.universalWaLink('Hello Ramesh ji!', '9876543210');
      expect(link, startsWith('https://wa.me/919876543210?text=Hello%20Ramesh%20ji!'));

      final linkNoPhone = WhatsAppService.universalWaLink('Hello world');
      expect(linkNoPhone, startsWith('https://api.whatsapp.com/send?text=Hello%20world'));
    });

    test('generates polite reminderMessage with FIFO overdue notice', () {
      final person = PersonModel(
        id: 'p1',
        name: 'Ramesh Kumar',
        phone: '9876543210',
        createdAt: DateTime.parse('2026-01-01T10:00:00Z'),
        updatedAt: DateTime.parse('2026-01-01T10:00:00Z'),
      );

      final entries = [
        EntryModel(
          id: 'l1',
          personId: 'p1',
          type: EntryType.gave,
          amountPaise: 100000, // ₹1,000.00
          dueDate: '2026-06-01', // Overdue relative to 2026-06-15
          createdAt: DateTime.parse('2026-05-01T10:00:00Z'),
        ),
      ];

      final profile = ProfileModel(
        id: 'default',
        shopName: 'Chai & Snacks Corner',
        upiId: 'chaicorner@upi',
        upiName: 'Sunil Shopkeeper',
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      final msg = WhatsAppService.reminderMessage(
        person: person,
        entries: entries,
        profile: profile,
        referenceDate: refDate,
      );

      expect(msg, contains('📋 *Ledger Reminder* · Chai & Snacks Corner'));
      expect(msg, contains('Hello *Ramesh Kumar*'));
      expect(msg, contains('💰 *Balance Due:* *₹1,000.00*'));
      expect(msg, contains('⚠️ *Overdue:* Due on 2026-06-01 (Overdue by 14 days)'));
      expect(msg, contains('UPI ID: *chaicorner@upi*'));
      expect(msg, contains('— *Chai & Snacks Corner*'));
    });

    test('prioritizes broken promise notice over overdue loan notice in reminder', () {
      final person = PersonModel(
        id: 'p1',
        name: 'Suresh Bhai',
        phone: '9876543210',
        promiseDate: '2026-06-10', // Broken promise relative to 2026-06-15
        createdAt: DateTime.parse('2026-01-01T10:00:00Z'),
        updatedAt: DateTime.parse('2026-01-01T10:00:00Z'),
      );

      final entries = [
        EntryModel(
          id: 'l1',
          personId: 'p1',
          type: EntryType.gave,
          amountPaise: 50000,
          dueDate: '2026-06-05',
          createdAt: DateTime.parse('2026-05-01T10:00:00Z'),
        ),
      ];

      final msg = WhatsAppService.reminderMessage(
        person: person,
        entries: entries,
        referenceDate: refDate,
      );

      expect(msg, contains('⚠️ *Promise Reminder:* Promised by 2026-06-10, please clear the balance'));
    });

    test('generates clean statementMessage with transaction history', () {
      final person = PersonModel(
        id: 'p1',
        name: 'Geeta Ben',
        phone: '9876543210',
        createdAt: DateTime.parse('2026-01-01T10:00:00Z'),
        updatedAt: DateTime.parse('2026-01-01T10:00:00Z'),
      );

      final entries = [
        EntryModel(
          id: 'l1',
          personId: 'p1',
          type: EntryType.gave,
          amountPaise: 50000,
          note: 'Grocery items',
          createdAt: DateTime.parse('2026-06-01T10:00:00Z'),
        ),
        EntryModel(
          id: 'r1',
          personId: 'p1',
          type: EntryType.received,
          amountPaise: 20000,
          note: 'Cash payment',
          createdAt: DateTime.parse('2026-06-05T10:00:00Z'),
        ),
      ];

      final profile = ProfileModel(
        id: 'default',
        shopName: 'Shreeji Kirana',
        upiId: 'shreeji@okaxis',
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      final stmt = WhatsAppService.statementMessage(
        person: person,
        entries: entries,
        profile: profile,
        openingBalancePaise: 10000,
        referenceDate: refDate,
      );

      expect(stmt, contains('📒 *Ledger Statement: Geeta Ben*'));
      expect(stmt, contains('Account: Shreeji Kirana'));
      expect(stmt, contains('💰 *Net Balance:* *₹300.00* (Balance Due)'));
      expect(stmt, contains('Opening Balance: ₹100.00'));
      expect(stmt, contains('Given ₹500.00 - Grocery items'));
      expect(stmt, contains('Received ₹200.00 - Cash payment'));
      expect(stmt, contains('💳 *UPI ID:* shreeji@okaxis (Shreeji Kirana)'));
    });

    test('buildFollowUpMessage handles different urgency types and languages (en, hi, gu)', () {
      final brokenMsgEn = WhatsAppService.buildFollowUpMessage(
        customerName: 'Anil',
        balancePaise: 50000,
        urgency: FollowUpUrgency.brokenPromise,
        promiseDate: '2026-06-10',
        languageCode: 'en',
      );
      expect(brokenMsgEn, contains('You had promised to settle the balance by 2026-06-10.'));

      final overdueMsgHi = WhatsAppService.buildFollowUpMessage(
        customerName: 'Anil',
        balancePaise: 50000,
        urgency: FollowUpUrgency.overdue,
        languageCode: 'hi',
      );
      expect(overdueMsgHi, contains('नमस्ते *Anil* जी'));
      expect(overdueMsgHi, contains('आपका पिछला बकाया समय सीमा से अधिक हो गया है।'));

      final dueTodayGu = WhatsAppService.buildFollowUpMessage(
        customerName: 'Anil',
        balancePaise: 50000,
        urgency: FollowUpUrgency.dueToday,
        languageCode: 'gu',
      );
      expect(dueTodayGu, contains('નમસ્તે *Anil* જી'));
      expect(dueTodayGu, contains('તમારો બાકી હિસાબ આજે ચૂકવવાનો છે.'));
    });
  });
}
