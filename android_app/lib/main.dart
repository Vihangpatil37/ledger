import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'app.dart';
import 'data/app_database.dart';
import 'data/repositories/drift_repositories.dart';
import 'domain/services/person_service.dart';
import 'domain/services/trash_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Startup purgeExpired for records past 30-day retention on real SQLite
  try {
    final db = AppDatabase();
    await db.profileDao.getOrCreateDefault();
    final personRepo = DriftPersonRepository(db.peopleDao);
    final entryRepo = DriftEntryRepository(db.entriesDao);
    final promiseRepo = DriftPromiseRepository(db.promisesDao);
    final personService = PersonService(
      personRepository: personRepo,
      entryRepository: entryRepo,
    );
    final trashService = TrashService(
      personRepository: personRepo,
      entryRepository: entryRepo,
      promiseRepository: promiseRepo,
      personService: personService,
    );
    await trashService.purgeExpired();
    await db.close();
  } catch (e) {
    debugPrint('Startup purge note: $e');
  }

  runApp(
    const ProviderScope(
      child: ChaiLedgerApp(),
    ),
  );
}
