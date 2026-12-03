import 'package:drift/drift.dart';
import '../../core/dates.dart';
import '../../domain/models/models.dart';
import '../../domain/repositories/entry_repository.dart';
import '../../domain/repositories/person_repository.dart';
import '../../domain/repositories/profile_repository.dart';
import '../../domain/repositories/promise_repository.dart';
import '../app_database.dart';

class DriftPersonRepository implements PersonRepository {
  final PeopleDao _dao;

  DriftPersonRepository(this._dao);

  @override
  Future<PersonModel?> getPersonById(String id) async {
    final p = await _dao.getPersonById(id);
    return p != null ? _toModel(p) : null;
  }

  @override
  Future<PersonModel?> getPersonByPhone(String phone) async {
    final p = await _dao.findActiveByPhone(phone);
    return p != null ? _toModel(p) : null;
  }

  @override
  Future<List<PersonModel>> getAllActivePeople() async {
    final list = await _dao.getActivePeople();
    return list.map(_toModel).toList();
  }

  @override
  Future<List<PersonModel>> getAllDeletedPeople() async {
    final list = await _dao.getDeletedPeople();
    return list.map(_toModel).toList();
  }

  @override
  Future<void> insertPerson(PersonModel person) async {
    await _dao.insertPerson(_toCompanion(person));
  }

  @override
  Future<void> updatePerson(PersonModel person) async {
    await _dao.updatePerson(_toCompanion(person));
  }

  @override
  Future<void> deletePersonPermanently(String id) async {
    await _dao.hardDeletePerson(id);
  }

  static PersonModel _toModel(Person p) {
    return PersonModel(
      id: p.id,
      bookId: p.bookId,
      name: p.name,
      phone: p.phone,
      promiseDate: p.promiseDate != null ? Dates.formatDate(p.promiseDate!) : null,
      promiseNote: p.promiseNote,
      lastRemindedAt: p.lastRemindedAt,
      deletedAt: p.deletedAt,
      deletedBatch: p.deletedBatch,
      createdAt: p.createdAt,
      updatedAt: p.updatedAt,
    );
  }

  static PeopleTableCompanion _toCompanion(PersonModel p) {
    return PeopleTableCompanion(
      id: Value(p.id),
      bookId: Value(p.bookId),
      name: Value(p.name),
      phone: Value(p.phone),
      promiseDate: Value(p.promiseDate != null ? Dates.tryParseDate(p.promiseDate!) : null),
      promiseNote: Value(p.promiseNote),
      lastRemindedAt: Value(p.lastRemindedAt),
      deletedAt: Value(p.deletedAt),
      deletedBatch: Value(p.deletedBatch),
      createdAt: Value(p.createdAt),
      updatedAt: Value(p.updatedAt),
    );
  }
}

class DriftEntryRepository implements EntryRepository {
  final EntriesDao _dao;

  DriftEntryRepository(this._dao);

  @override
  Future<EntryModel?> getEntryById(String id) async {
    final e = await _dao.getEntryById(id);
    return e != null ? _toModel(e) : null;
  }

  @override
  Future<List<EntryModel>> getActiveEntriesForPerson(String personId) async {
    final list = await _dao.getActiveEntriesForPerson(personId, chronological: true);
    return list.map(_toModel).toList();
  }

  @override
  Future<List<EntryModel>> getAllActiveEntries() async {
    final list = await _dao.getAllActiveEntries();
    return list.map(_toModel).toList();
  }

  @override
  Future<List<EntryModel>> getAllDeletedEntries() async {
    final list = await _dao.getDeletedEntries();
    return list.map(_toModel).toList();
  }

  @override
  Future<void> insertEntry(EntryModel entry) async {
    await _dao.insertEntry(_toCompanion(entry));
  }

  @override
  Future<void> insertEntries(List<EntryModel> entries) async {
    for (final e in entries) {
      await _dao.insertEntry(_toCompanion(e));
    }
  }

  @override
  Future<void> updateEntry(EntryModel entry) async {
    await _dao.updateEntry(_toCompanion(entry));
  }

  @override
  Future<void> deleteEntryPermanently(String id) async {
    await _dao.hardDeleteEntry(id);
  }

  @override
  Future<void> deleteEntriesPermanentlyForPerson(String personId) async {
    await _dao.hardDeleteEntriesForPerson(personId);
  }

  static EntryModel _toModel(Entry e) {
    return EntryModel(
      id: e.id,
      personId: e.personId,
      type: e.type == 'GAVE' ? EntryType.gave : EntryType.received,
      amountPaise: e.amountPaise,
      paymentMode: PaymentMode.tryFromString(e.paymentMode),
      note: e.note,
      dueDate: e.dueDate != null ? Dates.formatDate(e.dueDate!) : null,
      editedAt: e.editedAt,
      deletedAt: e.deletedAt,
      deletedBatch: e.deletedBatch,
      createdAt: e.createdAt,
    );
  }

  static EntriesTableCompanion _toCompanion(EntryModel e) {
    return EntriesTableCompanion(
      id: Value(e.id),
      personId: Value(e.personId),
      type: Value(e.type == EntryType.gave ? 'GAVE' : 'RECEIVED'),
      amountPaise: Value(e.amountPaise),
      paymentMode: Value(e.paymentMode?.value),
      note: Value(e.note),
      dueDate: Value(e.dueDate != null ? Dates.tryParseDate(e.dueDate!) : null),
      editedAt: Value(e.editedAt),
      deletedAt: Value(e.deletedAt),
      deletedBatch: Value(e.deletedBatch),
      createdAt: Value(e.createdAt),
    );
  }
}

class DriftProfileRepository implements ProfileRepository {
  final ProfileDao _dao;

  DriftProfileRepository(this._dao);

  @override
  Future<ProfileModel?> getProfile() async {
    final p = await _dao.getProfile();
    return p != null ? _toModel(p) : null;
  }

  @override
  Future<void> saveProfile(ProfileModel profile) async {
    await _dao.upsertProfile(_toCompanion(profile));
  }

  static ProfileModel _toModel(Profile p) {
    return ProfileModel(
      id: p.id,
      shopName: p.shopName,
      upiId: p.upiId,
      upiName: p.upiName,
      groqApiKey: p.byoGroqKey,
      createdAt: p.createdAt,
      updatedAt: p.updatedAt,
    );
  }

  static ProfileTableCompanion _toCompanion(ProfileModel p) {
    return ProfileTableCompanion(
      id: Value(p.id),
      shopName: Value(p.shopName),
      upiId: Value(p.upiId),
      upiName: Value(p.upiName),
      byoGroqKey: Value(p.groqApiKey),
      createdAt: Value(p.createdAt),
      updatedAt: Value(p.updatedAt),
    );
  }
}

class DriftPromiseRepository implements PromiseRepository {
  final PromisesDao _dao;

  DriftPromiseRepository(this._dao);

  @override
  Future<PromiseModel?> getPromiseById(String id) async {
    final all = await _dao.getAllPromises();
    final p = all.where((item) => item.id == id).firstOrNull;
    return p != null ? _toModel(p) : null;
  }

  @override
  Future<List<PromiseModel>> getPromisesForPerson(String personId) async {
    final list = await _dao.getPromisesForPerson(personId);
    return list.map(_toModel).toList();
  }

  @override
  Future<List<PromiseModel>> getPendingPromisesForPerson(String personId) async {
    final p = await _dao.getPendingPromiseForPerson(personId);
    return p != null ? [_toModel(p)] : [];
  }

  @override
  Future<List<PromiseModel>> getAllPromises() async {
    final list = await _dao.getAllPromises();
    return list.map(_toModel).toList();
  }

  @override
  Future<void> insertPromise(PromiseModel promise) async {
    await _dao.insertPromise(_toCompanion(promise));
  }

  @override
  Future<void> insertPromises(List<PromiseModel> promises) async {
    for (final p in promises) {
      await _dao.insertPromise(_toCompanion(p));
    }
  }

  @override
  Future<void> updatePromise(PromiseModel promise) async {
    await _dao.updatePromiseStatus(
      promise.id,
      status: promise.status.value,
      resolvedAt: promise.resolvedAt,
    );
  }

  @override
  Future<void> deletePromisesPermanentlyForPerson(String personId) async {
    // Handled by cascade deletion on peopleTable
  }

  static PromiseModel _toModel(Promise pr) {
    PromiseStatus status = PromiseStatus.pending;
    switch (pr.status) {
      case 'KEPT':
        status = PromiseStatus.kept;
        break;
      case 'BROKEN':
        status = PromiseStatus.broken;
        break;
      case 'RESCHEDULED':
        status = PromiseStatus.rescheduled;
        break;
      case 'PENDING':
      default:
        status = PromiseStatus.pending;
        break;
    }

    return PromiseModel(
      id: pr.id,
      personId: pr.personId,
      promiseDate: Dates.formatDate(pr.promiseDate),
      note: pr.note,
      status: status,
      createdAt: pr.createdAt,
      resolvedAt: pr.resolvedAt,
    );
  }

  static PromisesTableCompanion _toCompanion(PromiseModel pr) {
    String statusStr = 'PENDING';
    switch (pr.status) {
      case PromiseStatus.kept:
        statusStr = 'KEPT';
        break;
      case PromiseStatus.broken:
        statusStr = 'BROKEN';
        break;
      case PromiseStatus.rescheduled:
        statusStr = 'RESCHEDULED';
        break;
      case PromiseStatus.pending:
        statusStr = 'PENDING';
        break;
    }

    return PromisesTableCompanion(
      id: Value(pr.id),
      personId: Value(pr.personId),
      promiseDate: Value(Dates.tryParseDate(pr.promiseDate) ?? DateTime.now()),
      note: Value(pr.note),
      status: Value(statusStr),
      createdAt: Value(pr.createdAt),
      resolvedAt: Value(pr.resolvedAt),
    );
  }
}
