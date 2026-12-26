import 'package:drift/drift.dart';
import 'package:gxk_database/src/gxk_database.dart';
import 'package:gxk_database/src/models/offline_records.dart';
import 'package:gxk_database/src/tables/topics_cache.dart';

part 'topics_cache_dao.g.dart';

/// Data access for the offline topics list.
@DriftAccessor(tables: [TopicsCache])
class TopicsCacheDao extends DatabaseAccessor<GxkDatabase>
    with _$TopicsCacheDaoMixin {
  TopicsCacheDao(super.attachedDatabase);

  Future<void> upsert(TopicCacheRecord record) =>
      into(topicsCache).insertOnConflictUpdate(record.toCompanion());

  Future<void> upsertAll(List<TopicCacheRecord> records) async {
    if (records.isEmpty) return;
    await batch(
      (Batch batch) => batch.insertAllOnConflictUpdate(
        topicsCache,
        records
            .map((TopicCacheRecord r) => r.toCompanion())
            .toList(growable: false),
      ),
    );
  }

  Future<TopicCacheRecord?> find(String topicKey) async {
    final row = await (select(
      topicsCache,
    )..where((TopicsCache t) => t.topicKey.equals(topicKey))).getSingleOrNull();
    if (row == null) return null;
    return TopicCacheRecord(
      topicKey: row.topicKey,
      name: row.name,
      count: row.count,
      updatedAt: row.updatedAt,
    );
  }

  Future<List<TopicCacheRecord>> fetchAll({int limit = 50}) async {
    final rows =
        await (select(topicsCache)
              ..orderBy(<OrderClauseGenerator<TopicsCache>>[
                (TopicsCache t) => OrderingTerm.desc(t.updatedAt),
              ])
              ..limit(limit))
            .get();
    return rows
        .map(
          (r) => TopicCacheRecord(
            topicKey: r.topicKey,
            name: r.name,
            count: r.count,
            updatedAt: r.updatedAt,
          ),
        )
        .toList(growable: false);
  }

  Future<int> clear() => delete(topicsCache).go();
}
