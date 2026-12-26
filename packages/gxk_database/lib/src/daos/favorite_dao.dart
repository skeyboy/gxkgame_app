import 'package:drift/drift.dart';
import 'package:gxk_database/src/gxk_database.dart';
import 'package:gxk_database/src/models/offline_records.dart';
import 'package:gxk_database/src/tables/favorites.dart';

part 'favorite_dao.g.dart';

/// Data access for the offline favorites table.
@DriftAccessor(tables: [Favorites])
class FavoriteDao extends DatabaseAccessor<GxkDatabase>
    with _$FavoriteDaoMixin {
  FavoriteDao(super.attachedDatabase);

  Future<void> upsert(FavoriteCacheRecord record) =>
      into(favorites).insertOnConflictUpdate(record.toCompanion());

  Future<void> upsertAll(List<FavoriteCacheRecord> records) async {
    if (records.isEmpty) return;
    await batch(
      (Batch batch) => batch.insertAllOnConflictUpdate(
        favorites,
        records
            .map((FavoriteCacheRecord r) => r.toCompanion())
            .toList(growable: false),
      ),
    );
  }

  Future<FavoriteCacheRecord?> find(String articleId) async {
    final row = await (select(
      favorites,
    )..where((Favorites t) => t.articleId.equals(articleId))).getSingleOrNull();
    if (row == null) return null;
    return FavoriteCacheRecord(
      articleId: row.articleId,
      title: row.title,
      categoryName: row.categoryName,
      addedAt: row.addedAt,
    );
  }

  Future<List<FavoriteCacheRecord>> fetchAll({
    int limit = 20,
    int offset = 0,
  }) async {
    final rows =
        await (select(favorites)
              ..orderBy(<OrderClauseGenerator<Favorites>>[
                (Favorites t) => OrderingTerm.desc(t.addedAt),
              ])
              ..limit(limit, offset: offset))
            .get();
    return rows
        .map(
          (r) => FavoriteCacheRecord(
            articleId: r.articleId,
            title: r.title,
            categoryName: r.categoryName,
            addedAt: r.addedAt,
          ),
        )
        .toList(growable: false);
  }

  Future<int> count() => favorites.select().count();

  Future<int> remove(String articleId) => (delete(
    favorites,
  )..where((Favorites t) => t.articleId.equals(articleId))).go();

  Future<int> clear() => delete(favorites).go();
}
