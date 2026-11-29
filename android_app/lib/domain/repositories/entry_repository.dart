import '../models/entry_model.dart';

abstract class EntryRepository {
  Future<EntryModel?> getEntryById(String id);
  Future<List<EntryModel>> getActiveEntriesForPerson(String personId);
  Future<List<EntryModel>> getAllActiveEntries();
  Future<List<EntryModel>> getAllDeletedEntries();
  Future<void> insertEntry(EntryModel entry);
  Future<void> insertEntries(List<EntryModel> entries);
  Future<void> updateEntry(EntryModel entry);
  Future<void> deleteEntryPermanently(String id);
  Future<void> deleteEntriesPermanentlyForPerson(String personId);
}
