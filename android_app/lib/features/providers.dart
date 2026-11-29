import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import '../core/dates.dart';
import '../core/ids.dart';
import '../core/phone.dart';
import 'models/ui_models.dart';

// --- Theme & Locale Providers ---
final themeModeProvider = StateProvider<ThemeMode>((ref) => ThemeMode.system);
final localeProvider = StateProvider<Locale>((ref) => const Locale('en'));

// --- Filter Providers ---
final searchQueryProvider = StateProvider<String>((ref) => '');
final homeFilterProvider = StateProvider<String>((ref) => 'ALL'); // ALL, DEBTORS, CREDITORS, SETTLED, OVERDUE
final personDateRangeProvider = StateProvider<String>((ref) => 'ALL'); // ALL, THIS_MONTH, LAST_30_DAYS

// --- Profile Provider ---
class ProfileNotifier extends StateNotifier<ProfileData> {
  ProfileNotifier() : super(const ProfileData());

  void update({
    String? shopName,
    String? upiId,
    String? upiName,
    String? byoGroqKey,
    String? language,
    String? themeMode,
  }) {
    state = state.copyWith(
      shopName: shopName,
      upiId: upiId,
      upiName: upiName,
      byoGroqKey: byoGroqKey,
      language: language,
      themeMode: themeMode,
    );
  }
}

final profileProvider = StateNotifierProvider<ProfileNotifier, ProfileData>((ref) {
  return ProfileNotifier();
});

// --- People & Entries Notifiers ---
class PeopleNotifier extends StateNotifier<List<PersonItem>> {
  final Ref ref;

  PeopleNotifier(this.ref) : super([
    PersonItem(
      id: 'p1',
      name: 'Ramesh Patel',
      phone: '9876543210',
      balancePaise: 150000, // ₹1,500.00 (Udhar)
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
      balancePaise: -50000, // -₹500.00 (Jama/Credit)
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
      balancePaise: 0, // Settled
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
  ]);

  void addPerson(String name, String? phone) {
    final cleanPhone = PhoneUtils.normalizeIndianPhone(phone);
    final newPerson = PersonItem(
      id: Ids.newId(),
      name: name.trim(),
      phone: cleanPhone,
      balancePaise: 0,
      reliability: ReliabilityScore.defaultNew,
    );
    state = [newPerson, ...state];
  }

  void updatePerson(String id, String name, String? phone) {
    final cleanPhone = PhoneUtils.normalizeIndianPhone(phone);
    state = [
      for (final p in state)
        if (p.id == id)
          p.copyWith(name: name.trim(), phone: cleanPhone)
        else
          p,
    ];
  }

  void deletePerson(String id) {
    final person = state.firstWhere((p) => p.id == id, orElse: () => state.first);
    state = state.where((p) => p.id != id).toList();

    // Add to trash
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
  }

  void restorePerson(TrashItemData item) {
    final restored = PersonItem(
      id: item.id,
      name: item.title,
      phone: item.subtitle,
      balancePaise: item.amountPaise ?? 0,
    );
    state = [restored, ...state];
  }

  void setPromise(String personId, String promiseDate, String? note) {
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
  }

  void clearPromise(String personId) {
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
  }

  void recordReminded(String personId) {
    state = [
      for (final p in state)
        if (p.id == personId)
          p.copyWith(lastRemindedAt: Dates.todayIst())
        else
          p,
    ];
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

  EntriesNotifier(this.ref) : super([
    EntryItem(
      id: 'e1',
      personId: 'p1',
      personName: 'Ramesh Patel',
      type: EntryType.gave,
      amountPaise: 150000,
      note: 'Grocery & snacks',
      dueDate: Dates.promisePlus2Days(),
      createdAt: Dates.todayIst(),
      runningBalancePaise: 150000,
    ),
    EntryItem(
      id: 'e2',
      personId: 'p2',
      personName: 'Suresh Sharma',
      type: EntryType.received,
      amountPaise: 50000,
      note: 'Advance for supplies',
      createdAt: Dates.todayIst(),
      runningBalancePaise: -50000,
    ),
  ]);

  void addEntry({
    required String personId,
    required String personName,
    required EntryType type,
    required int amountPaise,
    String? note,
    String? dueDate,
  }) {
    final delta = type == EntryType.gave ? amountPaise : -amountPaise;
    ref.read(peopleProvider.notifier).adjustBalance(personId, delta);

    final person = ref.read(peopleProvider).firstWhere((p) => p.id == personId, orElse: () => PersonItem(id: personId, name: personName, balancePaise: 0));
    final newEntry = EntryItem(
      id: Ids.newId(),
      personId: personId,
      personName: personName,
      type: type,
      amountPaise: amountPaise,
      note: note,
      dueDate: dueDate,
      createdAt: Dates.todayIst(),
      runningBalancePaise: person.balancePaise,
    );

    state = [newEntry, ...state];
  }

  void editEntry({
    required String id,
    required EntryType type,
    required int amountPaise,
    String? note,
    String? dueDate,
  }) {
    final old = state.firstWhere((e) => e.id == id);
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
            note: note,
            dueDate: dueDate,
            createdAt: e.createdAt,
            editedAt: Dates.todayIst(),
            runningBalancePaise: e.runningBalancePaise + balanceDiff,
          )
        else
          e,
    ];
  }

  void deleteEntry(String id) {
    final entry = state.firstWhere((e) => e.id == id);
    final undoDelta = entry.type == EntryType.gave ? -entry.amountPaise : entry.amountPaise;
    ref.read(peopleProvider.notifier).adjustBalance(entry.personId, undoDelta);

    state = state.where((e) => e.id != id).toList();

    ref.read(trashProvider.notifier).addItem(
      TrashItemData(
        id: entry.id,
        kind: TrashKind.entry,
        title: '${entry.type == EntryType.gave ? 'Udhar' : 'Payment'} - ${entry.personName}',
        subtitle: entry.note,
        amountPaise: entry.amountPaise,
        deletedAt: Dates.todayIst(),
        daysRemaining: 30,
        personId: entry.personId,
      ),
    );
  }
}

final entriesProvider = StateNotifierProvider<EntriesNotifier, List<EntryItem>>((ref) {
  return EntriesNotifier(ref);
});

// --- Trash Provider ---
class TrashNotifier extends StateNotifier<List<TrashItemData>> {
  final Ref ref;

  TrashNotifier(this.ref) : super([]);

  void addItem(TrashItemData item) {
    state = [item, ...state];
  }

  void restoreItem(String id) {
    final item = state.firstWhere((i) => i.id == id);
    state = state.where((i) => i.id != id).toList();

    if (item.kind == TrashKind.person) {
      ref.read(peopleProvider.notifier).restorePerson(item);
    }
  }

  void purgeItem(String id) {
    state = state.where((i) => i.id != id).toList();
  }

  void emptyTrash() {
    state = [];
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
