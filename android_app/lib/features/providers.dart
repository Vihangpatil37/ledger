import 'dart:async' show unawaited;
import 'dart:io' show Platform;
import 'dart:ui' show PlatformDispatcher;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:drift/drift.dart' show Value;

import '../core/dates.dart';
import '../core/ids.dart';
import '../core/money.dart';
import '../core/phone.dart';
import '../core/security_service.dart';
import '../data/app_database.dart';
import '../data/repositories/drift_repositories.dart';
import '../domain/models/models.dart' hide EntryType, FollowUpUrgency, ReliabilityTier, ReliabilityScore;
import '../domain/models/enums.dart' as domain_enums;
import '../domain/services/backup_service.dart';
import '../domain/services/entry_service.dart';
import '../domain/services/overdue_service.dart';
import '../domain/services/person_service.dart';
import '../domain/services/promise_service.dart';
import '../domain/services/reliability_service.dart';
import '../domain/services/trash_service.dart';
import 'models/ui_models.dart';
import 'people/contact_picker_service.dart';

// --- Contact Picker Provider ---
final contactPickerServiceProvider = Provider<ContactPickerService>((ref) {
  return ContactPickerService();
});

// --- Database & Repository Providers ---
final databaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

final backupServiceProvider = Provider<BackupService>((ref) {
  final db = ref.watch(databaseProvider);
  return BackupService(
    personRepository: DriftPersonRepository(db.peopleDao),
    entryRepository: DriftEntryRepository(db.entriesDao),
    promiseRepository: DriftPromiseRepository(db.promisesDao),
    profileRepository: DriftProfileRepository(db.profileDao),
    runInTransaction: db.transaction,
  );
});

final personServiceProvider = Provider<PersonService>((ref) {
  final db = ref.watch(databaseProvider);
  return PersonService(
    personRepository: DriftPersonRepository(db.peopleDao),
    entryRepository: DriftEntryRepository(db.entriesDao),
  );
});

final entryServiceProvider = Provider<EntryService>((ref) {
  final db = ref.watch(databaseProvider);
  return EntryService(
    entryRepository: DriftEntryRepository(db.entriesDao),
    personRepository: DriftPersonRepository(db.peopleDao),
    promiseRepository: DriftPromiseRepository(db.promisesDao),
  );
});

final promiseServiceProvider = Provider<PromiseService>((ref) {
  final db = ref.watch(databaseProvider);
  return PromiseService(
    promiseRepository: DriftPromiseRepository(db.promisesDao),
    personRepository: DriftPersonRepository(db.peopleDao),
  );
});

final trashServiceProvider = Provider<TrashService>((ref) {
  final db = ref.watch(databaseProvider);
  return TrashService(
    personRepository: DriftPersonRepository(db.peopleDao),
    entryRepository: DriftEntryRepository(db.entriesDao),
    promiseRepository: DriftPromiseRepository(db.promisesDao),
    personService: ref.watch(personServiceProvider),
  );
});

// --- Theme & Locale Providers ---
const Set<String> supportedAppLanguageCodes = {'en', 'hi', 'gu'};

/// Resolves the effective [Locale] from a persisted preference ('system', 'en', 'hi', 'gu').
/// When 'system' or null, uses the device's OS locale if supported, otherwise falls back to 'en'.
Locale resolveAppLocale(String? storedLanguage, {Locale? systemLocale}) {
  if (storedLanguage == null || storedLanguage.isEmpty || storedLanguage == 'system') {
    final deviceCode = (systemLocale ?? PlatformDispatcher.instance.locale).languageCode.toLowerCase();
    if (supportedAppLanguageCodes.contains(deviceCode)) {
      return Locale(deviceCode);
    }
    return const Locale('en');
  }
  final code = storedLanguage.toLowerCase();
  return supportedAppLanguageCodes.contains(code) ? Locale(code) : const Locale('en');
}

final themeModeProvider = StateProvider<ThemeMode>((ref) => ThemeMode.system);
final localeProvider = StateProvider<Locale>((ref) => resolveAppLocale('system'));

ThemeMode _parseThemeMode(String? mode) {
  switch (mode) {
    case 'light':
      return ThemeMode.light;
    case 'dark':
      return ThemeMode.dark;
    case 'system':
    default:
      return ThemeMode.system;
  }
}

// --- Filter Providers ---
final searchQueryProvider = StateProvider<String>((ref) => '');
final homeFilterProvider = StateProvider<String>((ref) => 'ALL'); // ALL, DEBTORS, CREDITORS, SETTLED, OVERDUE
final personDateRangeProvider = StateProvider<String>((ref) => 'ALL'); // ALL, THIS_MONTH, LAST_30_DAYS
final personPaymentModeProvider = StateProvider<PaymentMode?>((ref) => null); // null = ALL, cash, upi, bank

// --- Profile Provider ---
class ProfileNotifier extends StateNotifier<ProfileData> {
  final Ref ref;
  static const _groqKeyStorageKey = 'groq_api_key';
  static const _proxyUrlStorageKey = 'voice_proxy_base_url';
  static const _secureStorage = FlutterSecureStorage();

  ProfileNotifier(this.ref) : super(const ProfileData()) {
    loadFromDb();
  }

  AppDatabase get _db => ref.read(databaseProvider);

  Future<void> loadFromDb() async {
    try {
      final row = await _db.profileDao.getOrCreateDefault();
      String? groqKey;
      String? proxyUrl;
      try {
        groqKey = await _secureStorage.read(key: _groqKeyStorageKey);
        proxyUrl = await _secureStorage.read(key: _proxyUrlStorageKey);
      } catch (_) {}

      final theme = _parseThemeMode(row.themeMode);
      final locale = resolveAppLocale(row.language);

      ref.read(themeModeProvider.notifier).state = theme;
      ref.read(localeProvider.notifier).state = locale;
      unawaited(SecurityService.setSecureScreen(row.blockScreenshots));

      state = ProfileData(
        shopName: row.shopName ?? 'Personal Khata',
        upiId: row.upiId,
        upiName: row.upiName,
        byoGroqKey: groqKey,
        language: row.language,
        themeMode: row.themeMode,
        activeBookId: row.activeBookId,
        blockScreenshots: row.blockScreenshots,
        proxyBaseUrl: proxyUrl,
      );
    } catch (e) {
      debugPrint('ProfileNotifier load error: $e');
    }
  }

  Future<void> update({
    String? shopName,
    String? upiId,
    String? upiName,
    String? byoGroqKey,
    String? language,
    String? themeMode,
    String? activeBookId,
    bool? blockScreenshots,
    String? proxyBaseUrl,
    bool clearUpiId = false,
    bool clearUpiName = false,
    bool clearByoGroqKey = false,
    bool clearProxyBaseUrl = false,
  }) async {
    try {
      if (clearByoGroqKey) {
        await _secureStorage.delete(key: _groqKeyStorageKey);
      } else if (byoGroqKey != null) {
        await _secureStorage.write(key: _groqKeyStorageKey, value: byoGroqKey);
      }
      if (clearProxyBaseUrl) {
        await _secureStorage.delete(key: _proxyUrlStorageKey);
      } else if (proxyBaseUrl != null) {
        await _secureStorage.write(key: _proxyUrlStorageKey, value: proxyBaseUrl);
      }
    } catch (_) {}

    if (language != null) {
      ref.read(localeProvider.notifier).state = resolveAppLocale(language);
    }
    if (themeMode != null) {
      ref.read(themeModeProvider.notifier).state = _parseThemeMode(themeMode);
    }
    if (blockScreenshots != null) {
      unawaited(SecurityService.setSecureScreen(blockScreenshots));
    }

    state = state.copyWith(
      shopName: shopName,
      upiId: upiId,
      upiName: upiName,
      byoGroqKey: byoGroqKey,
      language: language,
      themeMode: themeMode,
      activeBookId: activeBookId,
      blockScreenshots: blockScreenshots,
      proxyBaseUrl: proxyBaseUrl,
      clearUpiId: clearUpiId,
      clearUpiName: clearUpiName,
      clearByoGroqKey: clearByoGroqKey,
      clearProxyBaseUrl: clearProxyBaseUrl,
    );

    try {
      await _db.profileDao.updatePreferences(
        shopName: shopName,
        language: language,
        themeMode: themeMode,
        activeBookId: activeBookId,
        blockScreenshots: blockScreenshots,
      );
      if (upiId != null || upiName != null || clearUpiId || clearUpiName) {
        await _db.profileDao.updateUpi(
          upiId: state.upiId,
          upiName: state.upiName,
        );
      }
    } catch (e) {
      debugPrint('ProfileNotifier update DB error: $e');
    }
  }
}

final profileProvider = StateNotifierProvider<ProfileNotifier, ProfileData>((ref) {
  return ProfileNotifier(ref);
});

// --- Books Notifier ---
class BooksNotifier extends StateNotifier<List<BookItem>> {
  final Ref ref;

  BooksNotifier(this.ref) : super(const [BookItem(id: 'default', name: 'Personal')]) {
    loadFromDb();
  }

  AppDatabase get _db => ref.read(databaseProvider);

  Future<void> loadFromDb() async {
    try {
      await _db.booksDao.ensureDefaultBook();
      final rows = await _db.booksDao.getAllBooks();
      if (rows.isNotEmpty) {
        state = rows.map((b) => BookItem(id: b.id, name: b.name)).toList();
      }
    } catch (e) {
      debugPrint('BooksNotifier load error: $e');
    }
  }

  Future<void> switchBook(String bookId) async {
    if (ref.read(profileProvider).activeBookId == bookId) return;
    await ref.read(profileProvider.notifier).update(activeBookId: bookId);
    await ref.read(peopleProvider.notifier).loadFromDb();
    await ref.read(entriesProvider.notifier).loadFromDb();
    await ref.read(trashProvider.notifier).loadFromDb();
  }

  Future<BookItem> createBook(String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError('Book name cannot be empty');
    }
    final id = Ids.newId();
    final now = DateTime.now();
    await _db.booksDao.insertBook(BooksTableCompanion(
      id: Value(id),
      name: Value(trimmed),
      createdAt: Value(now),
      updatedAt: Value(now),
    ));
    final created = BookItem(id: id, name: trimmed);
    state = [...state, created];
    await switchBook(id);
    return created;
  }

  Future<void> renameBook(String id, String newName) async {
    final trimmed = newName.trim();
    if (trimmed.isEmpty) return;
    await _db.booksDao.renameBook(id, trimmed);
    state = [
      for (final b in state)
        if (b.id == id) BookItem(id: b.id, name: trimmed) else b,
    ];
  }

  Future<void> deleteBook(String id) async {
    if (state.length <= 1 || id == 'default') return;
    final activeId = ref.read(profileProvider).activeBookId;
    await _db.booksDao.deleteBook(id);
    // Clean up contacts & entries belonging to that deleted book
    final bookPeople = await _db.peopleDao.getAllPeople();
    for (final p in bookPeople.where((p) => p.bookId == id)) {
      await _db.entriesDao.hardDeleteEntriesForPerson(p.id);
      await _db.peopleDao.hardDeletePerson(p.id);
    }
    state = state.where((b) => b.id != id).toList();
    if (activeId == id) {
      await switchBook(state.first.id);
    }
  }
}

final booksProvider = StateNotifierProvider<BooksNotifier, List<BookItem>>((ref) {
  return BooksNotifier(ref);
});

final List<PersonItem> _defaultSeedPeople = [
  PersonItem(
    id: 'p1',
    name: 'Ramesh Patel',
    phone: '9876543210',
    balancePaise: 150000,
    isOverdue: true,
    reliability: const ReliabilityScore(
      score: 75,
      tier: ReliabilityTier.moderate,
      label: 'Moderate',
      onTimeRate: 75,
      avgRepayDays: 4,
      totalSettledCount: 3,
      brokenPromisesCount: 1,
    ),
    promiseDate: Dates.promisePlus2Days(),
    promiseNote: 'Chai & snacks settlement',
  ),
  PersonItem(
    id: 'p2',
    name: 'Suresh Sharma',
    phone: '9123456780',
    balancePaise: -50000,
    isOverdue: false,
    reliability: const ReliabilityScore(
      score: 95,
      tier: ReliabilityTier.excellent,
      label: 'Excellent',
      onTimeRate: 100,
      avgRepayDays: 1,
      totalSettledCount: 8,
      brokenPromisesCount: 0,
    ),
  ),
  PersonItem(
    id: 'p3',
    name: 'Priya Mehta',
    phone: '9988776655',
    balancePaise: 0,
    isOverdue: false,
    reliability: const ReliabilityScore(
      score: 100,
      tier: ReliabilityTier.excellent,
      label: 'Excellent',
      onTimeRate: 100,
      avgRepayDays: 2,
      totalSettledCount: 5,
      brokenPromisesCount: 0,
    ),
  ),
];

// --- People Notifier ---
class PeopleNotifier extends StateNotifier<List<PersonItem>> {
  final Ref ref;

  PeopleNotifier(this.ref) : super(_defaultSeedPeople) {
    loadFromDb();
  }

  AppDatabase get _db => ref.read(databaseProvider);

  Future<void> loadFromDb() async {
    try {
      final allPeople = await _db.peopleDao.getAllPeople();
      if (allPeople.isEmpty) {
        await _seedInitialData();
      }
      final activeBookId = ref.read(profileProvider).activeBookId;
      var people = await _db.peopleDao.getActivePeople(bookId: activeBookId);

      final allEntries = await _db.entriesDao.getAllActiveEntries();
      final allPromises = await _db.promisesDao.getAllPromises();

      final items = <PersonItem>[];
      for (final p in people) {
        final personEntries = allEntries.where((e) => e.personId == p.id).toList();
        final gave = personEntries
            .where((e) => e.type == 'GAVE')
            .fold<int>(0, (s, e) => s + e.amountPaise);
        final received = personEntries
            .where((e) => e.type == 'RECEIVED')
            .fold<int>(0, (s, e) => s + e.amountPaise);
        final balance = gave - received;

        // Domain models for overdue and reliability calculation (Issue 7)
        final entryModels = personEntries.map((e) => EntryModel(
          id: e.id,
          personId: e.personId,
          type: e.type == 'GAVE' ? domain_enums.EntryType.gave : domain_enums.EntryType.received,
          amountPaise: e.amountPaise,
          note: e.note,
          dueDate: e.dueDate != null ? Dates.formatDate(e.dueDate!) : null,
          editedAt: e.editedAt,
          deletedAt: e.deletedAt,
          deletedBatch: e.deletedBatch,
          createdAt: e.createdAt,
        )).toList();

        final overdueResult = OverdueService.calculateOverdue(entryModels);
        final brokenCount = allPromises.where((pr) => pr.personId == p.id && pr.status == 'BROKEN').length;
        final relScore = ReliabilityService.computeScore(
          entries: entryModels,
          brokenPromisesCount: brokenCount,
        );

        ReliabilityTier tier = ReliabilityTier.newContact;
        switch (relScore.tier) {
          case domain_enums.ReliabilityTier.excellent:
            tier = ReliabilityTier.excellent;
            break;
          case domain_enums.ReliabilityTier.moderate:
            tier = ReliabilityTier.moderate;
            break;
          case domain_enums.ReliabilityTier.risky:
            tier = ReliabilityTier.risky;
            break;
          case domain_enums.ReliabilityTier.newCustomer:
            tier = ReliabilityTier.newContact;
            break;
        }

        items.add(
          PersonItem(
            id: p.id,
            bookId: p.bookId,
            name: p.name,
            phone: p.phone,
            balancePaise: balance,
            isOverdue: overdueResult.isOverdue,
            reliability: ReliabilityScore(
              score: relScore.score,
              tier: tier,
              label: relScore.label,
              onTimeRate: relScore.onTimeRate,
              avgRepayDays: relScore.avgRepayDays.round(),
              totalSettledCount: relScore.totalSettledCount,
              brokenPromisesCount: relScore.brokenPromisesCount,
            ),
            promiseDate: p.promiseDate != null ? Dates.formatDate(p.promiseDate!) : null,
            promiseNote: p.promiseNote,
            lastRemindedAt: p.lastRemindedAt != null ? Dates.formatDate(p.lastRemindedAt!) : null,
          ),
        );
      }

      state = items;
    } catch (e) {
      debugPrint('PeopleNotifier load error: $e');
    }
  }

  bool _isSeedingPeople = false;

  Future<void> _seedInitialData() async {
    // Only seed demo fixtures under flutter test; fresh app installs start empty.
    if (!Platform.environment.containsKey('FLUTTER_TEST')) return;
    if (_isSeedingPeople) return;
    _isSeedingPeople = true;
    try {

      final existing = await _db.peopleDao.getAllPeople();
      if (existing.isNotEmpty) return;
      final now = DateTime.now();
      await _db.transaction(() async {
        const p1Id = '00000000-0000-4000-8000-000000000001';
        const p2Id = '00000000-0000-4000-8000-000000000002';
        const p3Id = '00000000-0000-4000-8000-000000000003';
        await _db.peopleDao.insertPerson(PeopleTableCompanion(
          id: const Value(p1Id),
          name: const Value('Ramesh Patel'),
          phone: const Value('9876543210'),
          promiseDate: Value(Dates.tryParseDate(Dates.promisePlus2Days())),
          promiseNote: const Value('Chai & snacks settlement'),
          createdAt: Value(now),
          updatedAt: Value(now),
        ));
        await _db.peopleDao.insertPerson(PeopleTableCompanion(
          id: const Value(p2Id),
          name: const Value('Suresh Sharma'),
          phone: const Value('9123456780'),
          createdAt: Value(now),
          updatedAt: Value(now),
        ));
        await _db.peopleDao.insertPerson(PeopleTableCompanion(
          id: const Value(p3Id),
          name: const Value('Priya Mehta'),
          phone: const Value('9988776655'),
          createdAt: Value(now),
          updatedAt: Value(now),
        ));
        await _db.entriesDao.insertEntry(EntriesTableCompanion(
          id: const Value('00000000-0000-4000-8000-000000000101'),
          personId: const Value(p1Id),
          type: const Value('GAVE'),
          amountPaise: const Value(150000),
          note: const Value('Grocery & snacks'),
          dueDate: Value(Dates.tryParseDate(Dates.promisePlus2Days())),
          createdAt: Value(now),
        ));
        await _db.entriesDao.insertEntry(EntriesTableCompanion(
          id: const Value('00000000-0000-4000-8000-000000000102'),
          personId: const Value(p2Id),
          type: const Value('RECEIVED'),
          amountPaise: const Value(50000),
          note: const Value('Advance for supplies'),
          createdAt: Value(now),
        ));
      });
    } finally {
      _isSeedingPeople = false;
    }
  }

  Future<void> addPerson(String name, String? phone) async {
    final cleanPhone = PhoneUtils.normalizeIndianPhone(phone);
    final activeBookId = ref.read(profileProvider).activeBookId;
    final now = DateTime.now();
    final newId = Ids.newId();
    final newPerson = PersonItem(
      id: newId,
      bookId: activeBookId,
      name: name.trim(),
      phone: cleanPhone,
      balancePaise: 0,
      reliability: ReliabilityScore.defaultNew,
    );
    state = [newPerson, ...state];

    try {
      await _db.peopleDao.insertPerson(PeopleTableCompanion(
        id: Value(newId),
        bookId: Value(activeBookId),
        name: Value(name.trim()),
        phone: Value(cleanPhone),
        createdAt: Value(now),
        updatedAt: Value(now),
      ));
    } catch (e) {
      debugPrint('addPerson DB error: $e');
      await loadFromDb();
      rethrow;
    }
  }

  Future<void> updatePerson(String id, String name, String? phone) async {
    final cleanPhone = PhoneUtils.normalizeIndianPhone(phone);
    state = [
      for (final p in state)
        if (p.id == id)
          p.copyWith(name: name.trim(), phone: cleanPhone)
        else
          p,
    ];

    try {
      final existing = await _db.peopleDao.getPersonById(id);
      if (existing != null) {
        await _db.peopleDao.updatePerson(PeopleTableCompanion(
          id: Value(id),
          bookId: Value(existing.bookId),
          name: Value(name.trim()),
          phone: Value(cleanPhone),
          promiseDate: Value(existing.promiseDate),
          promiseNote: Value(existing.promiseNote),
          lastRemindedAt: Value(existing.lastRemindedAt),
          deletedAt: Value(existing.deletedAt),
          deletedBatch: Value(existing.deletedBatch),
          createdAt: Value(existing.createdAt),
          updatedAt: Value(DateTime.now()),
        ));
      }
    } catch (e) {
      debugPrint('updatePerson DB error: $e');
      await loadFromDb();
      rethrow;
    }
  }

  Future<void> deletePerson(String id) async {
    final person = state.where((p) => p.id == id).firstOrNull;
    if (person == null) return;
    state = state.where((p) => p.id != id).toList();

    // Add to trash with dynamically computed 30 days
    ref.read(trashProvider.notifier).addItem(
      TrashItemData(
        id: person.id,
        kind: TrashKind.person,
        title: person.name,
        subtitle: person.phone != null ? PhoneUtils.formatIndianPhone(person.phone!) : null,
        amountPaise: person.balancePaise != 0 ? person.balancePaise : null,
        deletedAt: Dates.todayIst(),
        daysRemaining: 30,
      ),
    );

    try {
      await ref.read(personServiceProvider).deletePerson(id: id);
      await ref.read(entriesProvider.notifier).loadFromDb();
    } catch (e) {
      debugPrint('deletePerson DB error: $e');
    }
  }

  Future<void> restorePerson(TrashItemData item) async {
    try {
      await ref.read(personServiceProvider).restorePerson(id: item.id);
      await loadFromDb();
      await ref.read(entriesProvider.notifier).loadFromDb();
    } catch (e) {
      debugPrint('restorePerson DB error: $e');
    }
  }

  Future<void> setPromise(String personId, String promiseDate, String? note) async {
    state = [
      for (final p in state)
        if (p.id == personId)
          p.copyWith(
            promiseDate: promiseDate,
            promiseNote: note,
          )
        else
          p,
    ];

    try {
      await ref.read(promiseServiceProvider).setPromise(
        personId: personId,
        promiseDate: promiseDate,
        note: note,
      );
      await loadFromDb();
    } catch (e) {
      debugPrint('setPromise DB error: $e');
      await loadFromDb();
      rethrow;
    }
  }

  Future<void> clearPromise(String personId) async {
    state = [
      for (final p in state)
        if (p.id == personId)
          p.copyWith(
            promiseDate: null,
            promiseNote: null,
          )
        else
          p,
    ];

    try {
      await ref.read(promiseServiceProvider).clearPromise(personId: personId);
      await loadFromDb();
    } catch (e) {
      debugPrint('clearPromise DB error: $e');
      await loadFromDb();
      rethrow;
    }
  }

  Future<void> recordReminded(String personId) async {
    state = [
      for (final p in state)
        if (p.id == personId)
          p.copyWith(lastRemindedAt: Dates.todayIst())
        else
          p,
    ];

    try {
      await _db.peopleDao.updateLastReminded(personId, DateTime.now());
    } catch (e) {
      debugPrint('recordReminded DB error: $e');
    }
  }

  void adjustBalance(String personId, int deltaPaise) {
    state = [
      for (final p in state)
        if (p.id == personId)
          p.copyWith(balancePaise: p.balancePaise + deltaPaise)
        else
          p,
    ];
  }
}

final peopleProvider = StateNotifierProvider<PeopleNotifier, List<PersonItem>>((ref) {
  return PeopleNotifier(ref);
});

// --- Entries Provider ---
class EntriesNotifier extends StateNotifier<List<EntryItem>> {
  final Ref ref;

  EntriesNotifier(this.ref) : super([]) {
    loadFromDb();
  }

  AppDatabase get _db => ref.read(databaseProvider);

  Future<void> loadFromDb() async {
    try {
      final activeBookId = ref.read(profileProvider).activeBookId;
      final entries = await _db.entriesDao.getAllActiveEntries();
      final people = await _db.peopleDao.getAllPeople();
      final bookPeople = people.where((p) => p.bookId == activeBookId);
      final peopleMap = {for (final p in bookPeople) p.id: p.name};

      final items = <EntryItem>[];
      for (final e in entries.reversed) {
        if (!peopleMap.containsKey(e.personId)) continue;
        items.add(EntryItem(
          id: e.id,
          personId: e.personId,
          personName: peopleMap[e.personId] ?? 'Contact',
          type: e.type == 'GAVE' ? EntryType.gave : EntryType.received,
          amountPaise: e.amountPaise,
          paymentMode: domain_enums.PaymentMode.tryFromString(e.paymentMode),
          note: e.note,
          dueDate: e.dueDate != null ? Dates.formatDate(e.dueDate!) : null,
          createdAt: Dates.formatDate(e.createdAt),
          editedAt: e.editedAt != null ? Dates.formatDate(e.editedAt!) : null,
          runningBalancePaise: 0,
        ));
      }
      state = items;
    } catch (e) {
      debugPrint('EntriesNotifier load error: $e');
    }
  }

  Future<void> addEntry({
    required String personId,
    required String personName,
    required EntryType type,
    required int amountPaise,
    PaymentMode? paymentMode,
    String? note,
    String? dueDate,
  }) async {
    final delta = type == EntryType.gave ? amountPaise : -amountPaise;
    ref.read(peopleProvider.notifier).adjustBalance(personId, delta);

    try {
      final result = await ref.read(entryServiceProvider).addEntry(
        personId: personId,
        type: type == EntryType.gave ? domain_enums.EntryType.gave : domain_enums.EntryType.received,
        amount: amountPaise,
        paymentMode: paymentMode,
        note: note,
        dueDate: dueDate,
      );
      if (result.isFailure) {
        throw result.errorOrNull!;
      }
      await loadFromDb();
      await ref.read(peopleProvider.notifier).loadFromDb();
    } catch (e) {
      debugPrint('addEntry DB error: $e');
      await loadFromDb();
      await ref.read(peopleProvider.notifier).loadFromDb();
      rethrow;
    }
  }

  Future<void> editEntry({
    required String id,
    required EntryType type,
    required int amountPaise,
    PaymentMode? paymentMode,
    String? note,
    String? dueDate,
  }) async {
    final old = state.where((e) => e.id == id).firstOrNull;
    if (old == null) return;
    final oldDelta = old.type == EntryType.gave ? old.amountPaise : -old.amountPaise;
    final newDelta = type == EntryType.gave ? amountPaise : -amountPaise;
    final balanceDiff = newDelta - oldDelta;

    ref.read(peopleProvider.notifier).adjustBalance(old.personId, balanceDiff);

    state = [
      for (final e in state)
        if (e.id == id)
          EntryItem(
            id: id,
            personId: e.personId,
            personName: e.personName,
            type: type,
            amountPaise: amountPaise,
            paymentMode: paymentMode,
            note: note,
            dueDate: dueDate,
            createdAt: e.createdAt,
            editedAt: Dates.todayIst(),
            runningBalancePaise: e.runningBalancePaise + balanceDiff,
          )
        else
          e,
    ];

    try {
      final now = DateTime.now();
      await _db.entriesDao.updateEntry(EntriesTableCompanion(
        id: Value(id),
        personId: Value(old.personId),
        type: Value(type == EntryType.gave ? 'GAVE' : 'RECEIVED'),
        amountPaise: Value(amountPaise),
        paymentMode: Value(paymentMode?.value),
        note: Value(note),
        dueDate: Value(Dates.tryParseDate(dueDate)),
        editedAt: Value(now),
        createdAt: Value(Dates.tryParseDate(old.createdAt) ?? now),
      ));
      await ref.read(peopleProvider.notifier).loadFromDb();
    } catch (e) {
      debugPrint('editEntry DB error: $e');
      await loadFromDb();
      await ref.read(peopleProvider.notifier).loadFromDb();
      rethrow;
    }
  }

  Future<void> deleteEntry(String id) async {
    final entry = state.where((e) => e.id == id).firstOrNull;
    if (entry == null) return;
    final undoDelta = entry.type == EntryType.gave ? -entry.amountPaise : entry.amountPaise;
    ref.read(peopleProvider.notifier).adjustBalance(entry.personId, undoDelta);

    state = state.where((e) => e.id != id).toList();

    try {
      await _db.entriesDao.softDeleteEntry(id, deletedAt: DateTime.now());
      await ref.read(peopleProvider.notifier).loadFromDb();
      await ref.read(trashProvider.notifier).loadFromDb();
    } catch (e) {
      debugPrint('deleteEntry DB error: $e');
      await loadFromDb();
      await ref.read(peopleProvider.notifier).loadFromDb();
      await ref.read(trashProvider.notifier).loadFromDb();
      rethrow;
    }
  }
}

final entriesProvider = StateNotifierProvider<EntriesNotifier, List<EntryItem>>((ref) {
  return EntriesNotifier(ref);
});

// --- Trash Provider ---
class TrashNotifier extends StateNotifier<List<TrashItemData>> {
  final Ref ref;

  TrashNotifier(this.ref) : super([]) {
    loadFromDb();
  }

  AppDatabase get _db => ref.read(databaseProvider);

  Future<void> loadFromDb() async {
    try {
      final activeBookId = ref.read(profileProvider).activeBookId;
      final allPeople = await _db.peopleDao.getAllPeople();
      final bookPersonIds = {
        for (final p in allPeople)
          if (p.bookId == activeBookId) p.id,
      };
      final deletedPeople = (await _db.peopleDao.getDeletedPeople())
          .where((p) => p.bookId == activeBookId);
      final deletedEntries = (await _db.entriesDao.getDeletedEntries())
          .where((e) => bookPersonIds.contains(e.personId));

      final items = <TrashItemData>[];

      final now = DateTime.now();
      for (final p in deletedPeople) {
        if (p.deletedAt == null) continue;
        final elapsed = now.difference(p.deletedAt!).inDays;
        final daysRemaining = (30 - elapsed).clamp(0, 30);
        items.add(TrashItemData(
          id: p.id,
          kind: TrashKind.person,
          title: p.name,
          subtitle: p.phone != null ? PhoneUtils.formatIndianPhone(p.phone!) : null,
          deletedAt: Dates.formatDate(p.deletedAt!),
          daysRemaining: daysRemaining,
        ));
      }

      for (final e in deletedEntries) {
        if (e.deletedAt == null) continue;
        final elapsed = now.difference(e.deletedAt!).inDays;
        final daysRemaining = (30 - elapsed).clamp(0, 30);
        items.add(TrashItemData(
          id: e.id,
          kind: TrashKind.entry,
          title: '${e.type == 'GAVE' ? 'Udhar' : 'Payment'} - ${Money.formatInr(e.amountPaise)}',
          subtitle: e.note,
          amountPaise: e.amountPaise,
          deletedAt: Dates.formatDate(e.deletedAt!),
          daysRemaining: daysRemaining,
          personId: e.personId,
        ));
      }

      state = items;
    } catch (e) {
      debugPrint('TrashNotifier load error: $e');
    }
  }

  void addItem(TrashItemData item) {
    state = [item, ...state];
  }

  Future<void> restoreItem(String id) async {
    final item = state.where((i) => i.id == id).firstOrNull;
    if (item == null) return;
    state = state.where((i) => i.id != id).toList();

    try {
      await ref.read(trashServiceProvider).restoreItem(
        type: item.kind == TrashKind.person
            ? domain_enums.TrashItemType.person
            : domain_enums.TrashItemType.entry,
        id: id,
      );
      await loadFromDb();
      await ref.read(entriesProvider.notifier).loadFromDb();
      await ref.read(peopleProvider.notifier).loadFromDb();
    } catch (e) {
      debugPrint('restoreItem DB error: $e');
    }
  }

  Future<void> purgeItem(String id) async {
    final item = state.where((i) => i.id == id).firstOrNull;
    state = state.where((i) => i.id != id).toList();

    try {
      if (item?.kind == TrashKind.person) {
        // Issue 6: purge person entries too
        await _db.entriesDao.hardDeleteEntriesForPerson(id);
        await _db.peopleDao.hardDeletePerson(id);
      } else {
        await _db.entriesDao.hardDeleteEntry(id);
      }
    } catch (e) {
      debugPrint('purgeItem DB error: $e');
    }
  }

  Future<void> emptyTrash() async {
    state = [];
    try {
      final nowPlusOne = DateTime.now().add(const Duration(days: 1));
      await _db.entriesDao.purgeExpired(nowPlusOne);
      await _db.peopleDao.purgeExpired(nowPlusOne);
    } catch (e) {
      debugPrint('emptyTrash DB error: $e');
    }
  }
}

final trashProvider = StateNotifierProvider<TrashNotifier, List<TrashItemData>>((ref) {
  return TrashNotifier(ref);
});

// --- Derived Providers ---

final filteredPeopleProvider = Provider<List<PersonItem>>((ref) {
  final people = ref.watch(peopleProvider);
  final query = ref.watch(searchQueryProvider).trim().toLowerCase();
  final filter = ref.watch(homeFilterProvider);

  return people.where((p) {
    if (query.isNotEmpty) {
      final nameMatches = p.name.toLowerCase().contains(query);
      final phoneMatches = p.phone?.contains(query) ?? false;
      if (!nameMatches && !phoneMatches) return false;
    }

    switch (filter) {
      case 'DEBTORS':
        return p.balancePaise > 0;
      case 'CREDITORS':
        return p.balancePaise < 0;
      case 'SETTLED':
        return p.balancePaise == 0;
      case 'OVERDUE':
        return p.isOverdue;
      case 'ALL':
      default:
        return true;
    }
  }).toList();
});

final homeSummaryProvider = Provider<HomeSummaryData>((ref) {
  final people = ref.watch(peopleProvider);
  final recentEntries = ref.watch(entriesProvider);

  int youllGet = 0;
  int youllGive = 0;
  int debtors = 0;
  int creditors = 0;
  int settled = 0;
  int overdue = 0;

  final followUps = <FollowUpQueueItem>[];

  for (final p in people) {
    if (p.balancePaise > 0) {
      youllGet = (youllGet + p.balancePaise).toInt();
      debtors++;
      if (p.isOverdue) overdue++;
    } else if (p.balancePaise < 0) {
      youllGive = (youllGive + p.balancePaise.abs()).toInt();
      creditors++;
    } else {
      settled++;
    }

    if (p.balancePaise > 0 && (p.isOverdue || p.promiseDate != null)) {
      final isBroken = p.promiseDate != null && Dates.isOverdue(p.promiseDate);
      followUps.add(
        FollowUpQueueItem(
          personId: p.id,
          name: p.name,
          phone: p.phone,
          balancePaise: p.balancePaise,
          urgency: isBroken ? FollowUpUrgency.brokenPromise : FollowUpUrgency.overdue,
          urgencyLabel: isBroken ? 'Broken Promise' : 'Overdue',
          urgencyDays: p.promiseDate != null ? Dates.daysDiffFromToday(p.promiseDate!).abs() : 0,
          promiseDate: p.promiseDate,
          promiseNote: p.promiseNote,
          lastRemindedAt: p.lastRemindedAt,
          reliability: p.reliability,
          waHref: p.phone != null ? 'https://wa.me/91${PhoneUtils.normalizeIndianPhone(p.phone)}' : null,
        ),
      );
    }
  }

  return HomeSummaryData(
    youllGetPaise: youllGet,
    youllGivePaise: youllGive,
    netBalancePaise: youllGet - youllGive,
    debtorsCount: debtors,
    creditorsCount: creditors,
    settledCount: settled,
    overdueCount: overdue,
    rows: people,
    recentEntries: recentEntries.take(10).toList(),
    followUps: followUps,
  );
});
