import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:android_app/domain/models/entry_model.dart';
import 'package:android_app/domain/models/enums.dart';
import 'package:android_app/domain/models/person_model.dart';
import 'package:android_app/domain/models/profile_model.dart';
import 'package:android_app/domain/repositories/in_memory_repositories.dart';
import 'package:android_app/domain/services/backup_service.dart';

void main() {
  group('BackupService', () {
    late InMemoryPersonRepository personRepo;
    late InMemoryEntryRepository entryRepo;
    late InMemoryPromiseRepository promiseRepo;
    late InMemoryProfileRepository profileRepo;
    late BackupService service;

    setUp(() {
      personRepo = InMemoryPersonRepository();
      entryRepo = InMemoryEntryRepository();
      promiseRepo = InMemoryPromiseRepository();
      profileRepo = InMemoryProfileRepository();
      service = BackupService(
        personRepository: personRepo,
        entryRepository: entryRepo,
        promiseRepository: promiseRepo,
        profileRepository: profileRepo,
      );
    });

    test('exportJsonV1 exports valid version 1.0 JSON schema', () async {
      await profileRepo.saveProfile(
        ProfileModel(
          id: 'default',
          shopName: 'Shreeji Kirana',
          upiId: 'shreeji@upi',
          upiName: 'Shreeji',
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        ),
      );

      final person = PersonModel(
        id: 'p1',
        name: 'Ramesh Patel',
        phone: '9876543210',
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );
      await personRepo.insertPerson(person);

      final entry = EntryModel(
        id: 'e1',
        personId: 'p1',
        type: EntryType.gave,
        amountPaise: 25000,
        note: 'Grocery debt',
        createdAt: DateTime.now(),
      );
      await entryRepo.insertEntry(entry);

      final jsonStr = await service.exportJsonV1();
      expect(jsonStr, isNotEmpty);

      final decoded = jsonDecode(jsonStr) as Map<String, dynamic>;
      expect(decoded['version'], equals('1.0'));
      expect(decoded['people'], hasLength(1));
      expect(decoded['entries'], hasLength(1));
      expect(decoded['profile']['shopName'], equals('Shreeji Kirana'));
    });

    test('importJson seamlessly imports web v2 JSON with amountCents -> amountPaise migration', () async {
      // Sample Web V2 backup payload
      final webV2Json = jsonEncode({
        'version': 'chai_ledger_backup_v2',
        'exportedAt': '2026-11-20T10:00:00.000Z',
        'owner': {
          'email': 'owner@example.com',
          'shopName': 'Corner Shop',
          'upiId': 'cornershop@okaxis',
          'upiName': 'Corner Shop Owner',
        },
        'people': [
          {
            'id': 'web-person-1',
            'name': 'Gopal Bhai',
            'phone': '9876543210',
            'promiseDate': '2026-12-05',
            'createdAt': '2026-11-01T10:00:00.000Z',
            'updatedAt': '2026-11-01T10:00:00.000Z',
          }
        ],
        'entries': [
          {
            'id': 'web-entry-1',
            'personId': 'web-person-1',
            'type': 'GAVE',
            'amountCents': 75000, // ₹750.00 in web amountCents
            'note': 'Chai packet & milk',
            'dueDate': '2026-12-05',
            'createdAt': '2026-11-01T10:00:00.000Z',
          }
        ],
        'promises': [
          {
            'id': 'web-promise-1',
            'personId': 'web-person-1',
            'promiseDate': '2026-12-05',
            'note': 'Pay on Saturday',
            'status': 'PENDING',
            'createdAt': '2026-11-01T10:00:00.000Z',
          }
        ],
      });

      final res = await service.importJson(webV2Json);

      expect(res.isSuccess, isTrue);
      final stats = res.dataOrNull!;
      expect(stats.peopleCount, equals(1));
      expect(stats.entriesCount, equals(1));
      expect(stats.promisesCount, equals(1));

      // Assert amountCents was migrated to amountPaise
      final activeEntries = await entryRepo.getAllActiveEntries();
      expect(activeEntries, hasLength(1));
      expect(activeEntries[0].amountPaise, equals(75000));
      expect(activeEntries[0].note, equals('Chai packet & milk'));

      // Assert profile was restored
      final profile = await profileRepo.getProfile();
      expect(profile?.shopName, equals('Corner Shop'));
      expect(profile?.upiId, equals('cornershop@okaxis'));
    });

    test('exportCsv applies formula neutralization defense to dangerous text cells', () {
      final person = PersonModel(
        id: 'p1',
        name: '=SUM(A1:A10)', // Malicious formula name
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      final entries = [
        EntryModel(
          id: 'e1',
          personId: 'p1',
          type: EntryType.gave,
          amountPaise: 50000,
          note: '+cmd|\' /C calc\'!A0', // Dangerous command injection in note
          createdAt: DateTime.parse('2026-06-01T10:00:00Z'),
        ),
      ];

      final csv = BackupService.exportCsv(
        person: person,
        entries: entries,
      );

      // Must start with UTF-8 BOM
      expect(csv.startsWith('\uFEFF'), isTrue);
      // Must contain CRLF
      expect(csv.contains('\r\n'), isTrue);

      // Formula in name must be neutralized with leading single quote (')
      expect(csv, contains('\'=SUM(A1:A10)'));

      // Formula in note must be neutralized with leading single quote (')
      expect(csv, contains('"\'+cmd|\' /C calc\'!A0"'));

      // CRITICAL AUDIT: Numeric amounts must NOT be neutralized!
      expect(csv, contains('"500.00"'));
    });

    test('importCsv strips formula escapes and parses valid rows', () {
      final sampleCsv = '\uFEFF'
          '"Date (IST)","Type","Amount (INR)","Running Balance (INR)","Note","Due Date","Status"\r\n'
          '"2026-06-01","Udhar (Gave)","150.00","150.00","\'=1+1 neutralized note","2026-06-10","Recorded"\r\n'
          '"2026-06-02","Received","50.00","100.00","Regular cash","-","Recorded"\r\n';

      final preview = BackupService.importCsv(sampleCsv);

      expect(preview.totalRows, equals(2));
      expect(preview.validCount, equals(2));
      expect(preview.errorCount, equals(0));

      final row1 = preview.rows[0];
      // Note must have leading single quote stripped
      expect(row1.note, equals('=1+1 neutralized note'));
      expect(row1.amountPaise, equals(15000));
      expect(row1.type, equals(EntryType.gave));

      final row2 = preview.rows[1];
      expect(row2.amountPaise, equals(5000));
      expect(row2.type, equals(EntryType.received));
    });

    test('importJson runs in transaction and skips entries exceeding Money.maxPaise', () async {
      bool ranInTx = false;
      final txService = BackupService(
        personRepository: personRepo,
        entryRepository: entryRepo,
        promiseRepository: promiseRepo,
        profileRepository: profileRepo,
        runInTransaction: <T>(action) async {
          ranInTx = true;
          return await action();
        },
      );

      final payload = '''
      {
        "version": "1.0",
        "people": [{"id": "p1", "name": "Test Person"}],
        "entries": [
          {"id": "e1", "personId": "p1", "type": "GAVE", "amountPaise": 1000000000},
          {"id": "e2", "personId": "p1", "type": "GAVE", "amountPaise": 5000}
        ],
        "promises": []
      }
      ''';

      final res = await txService.importJson(payload);
      expect(res.isSuccess, isTrue);
      expect(ranInTx, isTrue);
      expect(res.dataOrNull!.entriesCount, equals(1));
      final entries = await entryRepo.getAllActiveEntries();
      expect(entries.single.amountPaise, equals(5000));
    });

    test('exportXlsx -> previewXlsx -> importXlsx round-trips contacts, entries, and profile', () async {
      await profileRepo.saveProfile(ProfileModel(
        id: 'default',
        shopName: 'Patel Chai',
        upiId: 'patel@okaxis',
        upiName: 'Patel',
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      ));
      await personRepo.insertPerson(PersonModel(
        id: 'p1',
        name: 'Ramesh',
        phone: '9876543210',
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      ));
      await entryRepo.insertEntry(EntryModel(
        id: 'e1',
        personId: 'p1',
        type: EntryType.gave,
        amountPaise: 25050,
        note: 'Tea & snacks',
        createdAt: DateTime.now(),
      ));

      final xlsxBytes = await service.exportXlsx();
      expect(xlsxBytes, isNotEmpty);

      final preview = BackupService.previewXlsx(xlsxBytes);
      expect(preview.totalRows, equals(1));
      expect(preview.validCount, equals(1));
      expect(preview.rows.first.amountPaise, equals(25050));

      // Import into fresh repositories
      final freshPeople = InMemoryPersonRepository();
      final freshEntries = InMemoryEntryRepository();
      final freshPromises = InMemoryPromiseRepository();
      final freshProfile = InMemoryProfileRepository();
      final freshService = BackupService(
        personRepository: freshPeople,
        entryRepository: freshEntries,
        promiseRepository: freshPromises,
        profileRepository: freshProfile,
      );

      final importRes = await freshService.importXlsx(xlsxBytes);
      expect(importRes.isSuccess, isTrue);
      expect(importRes.dataOrNull!.peopleCount, equals(1));
      expect(importRes.dataOrNull!.entriesCount, equals(1));
      expect((await freshProfile.getProfile())?.shopName, equals('Patel Chai'));
      expect((await freshEntries.getAllActiveEntries()).single.amountPaise, equals(25050));
    });
  });
}
