import 'package:drift/drift.dart';
import 'package:gxk_database/src/daos/checkin_dao.dart';
import 'package:gxk_database/src/daos/favorite_dao.dart';
import 'package:gxk_database/src/daos/game_cache_dao.dart';
import 'package:gxk_database/src/daos/orders_cache_dao.dart';
import 'package:gxk_database/src/daos/topics_cache_dao.dart';
import 'package:gxk_database/src/tables/cached_games.dart';
import 'package:gxk_database/src/tables/checkin_records.dart';
import 'package:gxk_database/src/tables/download_logs.dart';
import 'package:gxk_database/src/tables/favorites.dart';
import 'package:gxk_database/src/tables/orders_cache.dart';
import 'package:gxk_database/src/tables/search_histories.dart';
import 'package:gxk_database/src/tables/topics_cache.dart';

part 'gxk_database.g.dart';

/// Drift database for the gxkgame client.
///
/// Opened with `driftDatabase(name: 'gxk_game')` in production (see
/// `database_module.dart`); tests construct it with `NativeDatabase.memory()`.
@DriftDatabase(
  tables: [
    CachedGames,
    DownloadLogs,
    SearchHistories,
    Favorites,
    CheckinRecords,
    OrdersCache,
    TopicsCache,
  ],
  daos: [GameCacheDao, FavoriteDao, CheckinDao, OrdersCacheDao, TopicsCacheDao],
)
class GxkDatabase extends _$GxkDatabase {
  GxkDatabase(super.executor);

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (Migrator m) async => m.createAll(),
    onUpgrade: (Migrator m, int from, int to) async {
      if (from < 2) {
        await m.createTable(favorites);
        await m.createTable(checkinRecords);
        await m.createTable(ordersCache);
        await m.createTable(topicsCache);
      }
    },
  );
}
