import 'package:drift/drift.dart';
import 'package:gxk_database/src/gxk_database.dart';
import 'package:gxk_database/src/models/game_cache_record.dart';
import 'package:gxk_database/src/tables/cached_games.dart';
import 'package:gxk_database/src/tables/download_logs.dart';
import 'package:gxk_database/src/tables/search_histories.dart';

part 'game_cache_dao.g.dart';

/// Data access for cached games, download logs and search history.
///
/// Game methods speak [GameCacheRecord] (plain records); log/search helpers
/// return generated drift rows.
@DriftAccessor(tables: [CachedGames, DownloadLogs, SearchHistories])
class GameCacheDao extends DatabaseAccessor<GxkDatabase>
    with _$GameCacheDaoMixin {
  GameCacheDao(super.attachedDatabase);

  /// Upserts list-level data without touching previously cached detail columns.
  Future<void> upsertSummary(GameCacheRecord record) =>
      into(cachedGames).insertOnConflictUpdate(record.toSummaryCompanion());

  Future<void> upsertSummaries(List<GameCacheRecord> records) async {
    if (records.isEmpty) return;
    await batch(
      (Batch batch) => batch.insertAllOnConflictUpdate(
        cachedGames,
        records
            .map((GameCacheRecord r) => r.toSummaryCompanion())
            .toList(growable: false),
      ),
    );
  }

  /// Upserts a full detail payload (summary + detail columns + `detailCachedAt`).
  Future<void> upsertDetail(GameCacheRecord record) =>
      into(cachedGames).insertOnConflictUpdate(record.toDetailCompanion());

  Future<GameCacheRecord?> findGame(String articleId) async {
    final CachedGame? row =
        await (select(cachedGames)
              ..where((CachedGames t) => t.articleId.equals(articleId)))
            .getSingleOrNull();
    return row == null ? null : GameCacheRecord.fromRow(row);
  }

  Future<List<GameCacheRecord>> recentGames({int limit = 20}) async {
    final List<CachedGame> rows =
        await (select(cachedGames)
              ..orderBy(<OrderClauseGenerator<CachedGames>>[
                (CachedGames t) => OrderingTerm.desc(t.cachedAt),
              ])
              ..limit(limit))
            .get();
    return rows.map(GameCacheRecord.fromRow).toList(growable: false);
  }

  Future<List<GameCacheRecord>> searchGames(
    String keyword, {
    int limit = 20,
  }) async {
    final List<CachedGame> rows =
        await (select(cachedGames)
              ..where((CachedGames t) => t.title.like('%$keyword%'))
              ..orderBy(<OrderClauseGenerator<CachedGames>>[
                (CachedGames t) => OrderingTerm.desc(t.cachedAt),
              ])
              ..limit(limit))
            .get();
    return rows.map(GameCacheRecord.fromRow).toList(growable: false);
  }

  Future<int> countGames() async => (await select(cachedGames).get()).length;

  Future<void> clearGames() => delete(cachedGames).go();

  Future<void> logEvent({
    required String articleId,
    required String title,
    required String action,
  }) => into(downloadLogs).insert(
    DownloadLogsCompanion.insert(
      articleId: articleId,
      title: title,
      action: action,
      createdAt: DateTime.now(),
    ),
  );

  Future<List<DownloadLog>> recentLogs({int limit = 20}) =>
      (select(downloadLogs)
            ..orderBy(<OrderClauseGenerator<DownloadLogs>>[
              (DownloadLogs t) => OrderingTerm.desc(t.createdAt),
            ])
            ..limit(limit))
          .get();

  Future<void> saveSearch(String keyword) {
    final DateTime now = DateTime.now();
    return into(searchHistories).insert(
      SearchHistoriesCompanion.insert(keyword: keyword, createdAt: now),
      onConflict: DoUpdate(
        (SearchHistories old) =>
            SearchHistoriesCompanion(createdAt: Value<DateTime>(now)),
      ),
    );
  }

  Future<List<SearchHistory>> recentSearches({int limit = 10}) =>
      (select(searchHistories)
            ..orderBy(<OrderClauseGenerator<SearchHistories>>[
              (SearchHistories t) => OrderingTerm.desc(t.createdAt),
            ])
            ..limit(limit))
          .get();
}
