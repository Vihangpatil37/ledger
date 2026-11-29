import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'app.dart';
import 'data/app_database.dart';
import 'domain/repositories/in_memory_repositories.dart';
import 'domain/services/person_service.dart';
import 'domain/services/trash_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Startup purgeExpired for records past 30-day retention
  try {
    final personRepo = InMemoryPersonRepository();
    final entryRepo = InMemoryEntryRepository();
    final promiseRepo = InMemoryPromiseRepository();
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
  } catch (e) {
    debugPrint('Startup purge note: $e');
  }

  // Initialize SQLite Drift Database and ensure default profile
  try {
    final db = AppDatabase();
    await db.profileDao.getOrCreateDefault();
  } catch (e) {
    debugPrint('Database init note: $e');
  }

  runApp(
    const ProviderScope(
      child: ChaiLedgerApp(),
    ),
  );
}
