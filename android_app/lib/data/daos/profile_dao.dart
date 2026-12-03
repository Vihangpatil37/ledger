import 'package:drift/drift.dart';
import '../app_database.dart';

part 'profile_dao.g.dart';

@DriftAccessor(tables: [ProfileTable])
class ProfileDao extends DatabaseAccessor<AppDatabase> with _$ProfileDaoMixin {
  ProfileDao(super.db);

  static const String defaultProfileId = 'owner';

  Future<Profile?> getProfile([String id = defaultProfileId]) {
    return (select(profileTable)..where((tbl) => tbl.id.equals(id)))
        .getSingleOrNull();
  }

  Stream<Profile?> watchProfile([String id = defaultProfileId]) {
    return (select(profileTable)..where((tbl) => tbl.id.equals(id)))
        .watchSingleOrNull();
  }

  Future<Profile> getOrCreateDefault() async {
    final existing = await getProfile();
    if (existing != null) return existing;

    const defaultProfile = ProfileTableCompanion(
      id: Value(defaultProfileId),
      language: Value('en'),
      themeMode: Value('system'),
    );
    await into(profileTable).insert(
      defaultProfile,
      mode: InsertMode.insertOrReplace,
    );
    return (await getProfile())!;
  }

  Future<void> upsertProfile(ProfileTableCompanion companion) async {
    await into(profileTable).insertOnConflictUpdate(companion);
  }

  Future<void> updateUpi({
    required String? upiId,
    required String? upiName,
    String id = defaultProfileId,
  }) async {
    await (update(profileTable)..where((tbl) => tbl.id.equals(id))).write(
      ProfileTableCompanion(
        upiId: Value(upiId),
        upiName: Value(upiName),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<void> updatePreferences({
    String? language,
    String? themeMode,
    String? shopName,
    String? ownerName,
    String? phone,
    String? byoGroqKey,
    String? activeBookId,
    bool? blockScreenshots,
    String id = defaultProfileId,
  }) async {
    await (update(profileTable)..where((tbl) => tbl.id.equals(id))).write(
      ProfileTableCompanion(
        language: language != null ? Value(language) : const Value.absent(),
        themeMode: themeMode != null ? Value(themeMode) : const Value.absent(),
        shopName: shopName != null ? Value(shopName) : const Value.absent(),
        ownerName: ownerName != null ? Value(ownerName) : const Value.absent(),
        phone: phone != null ? Value(phone) : const Value.absent(),
        byoGroqKey:
            byoGroqKey != null ? Value(byoGroqKey) : const Value.absent(),
        activeBookId:
            activeBookId != null ? Value(activeBookId) : const Value.absent(),
        blockScreenshots: blockScreenshots != null
            ? Value(blockScreenshots)
            : const Value.absent(),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }
}
