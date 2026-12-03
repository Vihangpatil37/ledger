import 'package:drift/drift.dart';
import '../app_database.dart';

part 'books_dao.g.dart';

@DriftAccessor(tables: [BooksTable])
class BooksDao extends DatabaseAccessor<AppDatabase> with _$BooksDaoMixin {
  BooksDao(super.db);

  static const String defaultBookId = 'default';
  static const String defaultBookName = 'Personal';

  Future<List<Book>> getAllBooks() {
    return (select(booksTable)
          ..orderBy([(tbl) => OrderingTerm.asc(tbl.createdAt)]))
        .get();
  }

  Stream<List<Book>> watchAllBooks() {
    return (select(booksTable)
          ..orderBy([(tbl) => OrderingTerm.asc(tbl.createdAt)]))
        .watch();
  }

  Future<Book?> getBookById(String id) {
    return (select(booksTable)..where((tbl) => tbl.id.equals(id)))
        .getSingleOrNull();
  }

  Future<void> ensureDefaultBook() async {
    final existing = await getBookById(defaultBookId);
    if (existing != null) return;
    await into(booksTable).insert(
      const BooksTableCompanion(
        id: Value(defaultBookId),
        name: Value(defaultBookName),
      ),
      mode: InsertMode.insertOrIgnore,
    );
  }

  Future<void> insertBook(BooksTableCompanion companion) {
    return into(booksTable).insert(companion);
  }

  Future<void> renameBook(String id, String name) {
    return (update(booksTable)..where((tbl) => tbl.id.equals(id))).write(
      BooksTableCompanion(
        name: Value(name),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<int> deleteBook(String id) {
    return (delete(booksTable)..where((tbl) => tbl.id.equals(id))).go();
  }
}
