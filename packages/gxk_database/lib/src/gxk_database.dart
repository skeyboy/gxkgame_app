import 'package:drift/drift.dart';
import 'package:gxk_database/src/daos/game_cache_dao.dart';
import 'package:gxk_database/src/tables/cached_games.dart';
import 'package:gxk_database/src/tables/download_logs.dart';
import 'package:gxk_database/src/tables/search_histories.dart';

part 'gxk_database.g.dart';

/// Drift database for the gxkgame client.
///
/// Opened with `driftDatabase(name: 'gxk_game')` in production (see
/// `database_module.dart`); tests construct it with `NativeDatabase.memory()`.
@DriftDatabase(
  tables: [CachedGames, DownloadLogs, SearchHistories],
  daos: [GameCacheDao],
)
class GxkDatabase extends _$GxkDatabase {
  GxkDatabase(super.executor);

  @override
  int get schemaVersion => 1;
}
