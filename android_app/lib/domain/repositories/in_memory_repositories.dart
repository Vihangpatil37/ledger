import '../models/models.dart';
import 'entry_repository.dart';
import 'person_repository.dart';
import 'profile_repository.dart';
import 'promise_repository.dart';

class InMemoryPersonRepository implements PersonRepository {
  final Map<String, PersonModel> _storage = {};

  @override
  Future<PersonModel?> getPersonById(String id) async => _storage[id];

  @override
  Future<PersonModel?> getPersonByPhone(String phone) async {
    for (final p in _storage.values) {
      if (p.phone == phone && !p.isDeleted) return p;
    }
    return null;
  }

  @override
  Future<List<PersonModel>> getAllActivePeople() async {
    return _storage.values.where((p) => !p.isDeleted).toList();
  }

  @override
  Future<List<PersonModel>> getAllDeletedPeople() async {
    return _storage.values.where((p) => p.isDeleted).toList();
  }

  @override
  Future<void> insertPerson(PersonModel person) async {
    _storage[person.id] = person;
  }

  @override
  Future<void> updatePerson(PersonModel person) async {
    _storage[person.id] = person;
  }

  @override
  Future<void> deletePersonPermanently(String id) async {
    _storage.remove(id);
  }

  void clear() => _storage.clear();
}

class InMemoryEntryRepository implements EntryRepository {
  final Map<String, EntryModel> _storage = {};

  @override
  Future<EntryModel?> getEntryById(String id) async => _storage[id];

  @override
  Future<List<EntryModel>> getActiveEntriesForPerson(String personId) async {
    return _storage.values
        .where((e) => e.personId == personId && !e.isDeleted)
        .toList()
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
  }

  @override
  Future<List<EntryModel>> getAllActiveEntries() async {
    return _storage.values.where((e) => !e.isDeleted).toList()
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
  }

  @override
  Future<List<EntryModel>> getAllDeletedEntries() async {
    return _storage.values.where((e) => e.isDeleted).toList();
  }

  @override
  Future<void> insertEntry(EntryModel entry) async {
    _storage[entry.id] = entry;
  }

  @override
  Future<void> insertEntries(List<EntryModel> entries) async {
    for (final e in entries) {
      _storage[e.id] = e;
    }
  }

  @override
  Future<void> updateEntry(EntryModel entry) async {
    _storage[entry.id] = entry;
  }

  @override
  Future<void> deleteEntryPermanently(String id) async {
    _storage.remove(id);
  }

  @override
  Future<void> deleteEntriesPermanentlyForPerson(String personId) async {
    _storage.removeWhere((_, e) => e.personId == personId);
  }

  void clear() => _storage.clear();
}

class InMemoryPromiseRepository implements PromiseRepository {
  final Map<String, PromiseModel> _storage = {};

  @override
  Future<PromiseModel?> getPromiseById(String id) async => _storage[id];

  @override
  Future<List<PromiseModel>> getPromisesForPerson(String personId) async {
    return _storage.values.where((p) => p.personId == personId).toList();
  }

  @override
  Future<List<PromiseModel>> getPendingPromisesForPerson(String personId) async {
    return _storage.values
        .where((p) => p.personId == personId && p.isPending)
        .toList();
  }

  @override
  Future<List<PromiseModel>> getAllPromises() async {
    return _storage.values.toList();
  }

  @override
  Future<void> insertPromise(PromiseModel promise) async {
    _storage[promise.id] = promise;
  }

  @override
  Future<void> insertPromises(List<PromiseModel> promises) async {
    for (final p in promises) {
      _storage[p.id] = p;
    }
  }

  @override
  Future<void> updatePromise(PromiseModel promise) async {
    _storage[promise.id] = promise;
  }

  @override
  Future<void> deletePromisesPermanentlyForPerson(String personId) async {
    _storage.removeWhere((_, p) => p.personId == personId);
  }

  void clear() => _storage.clear();
}

class InMemoryProfileRepository implements ProfileRepository {
  ProfileModel? _profile;

  @override
  Future<ProfileModel?> getProfile() async => _profile;

  @override
  Future<void> saveProfile(ProfileModel profile) async {
    _profile = profile;
  }

  void clear() => _profile = null;
}
