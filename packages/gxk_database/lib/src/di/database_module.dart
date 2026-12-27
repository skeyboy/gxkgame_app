import 'package:drift_flutter/drift_flutter.dart';
import 'package:gxk_database/src/daos/checkin_dao.dart';
import 'package:gxk_database/src/daos/favorite_dao.dart';
import 'package:gxk_database/src/daos/game_cache_dao.dart';
import 'package:gxk_database/src/daos/orders_cache_dao.dart';
import 'package:gxk_database/src/daos/topics_cache_dao.dart';
import 'package:gxk_database/src/gxk_database.dart';
import 'package:injectable/injectable.dart';
import 'package:path_provider/path_provider.dart';

/// Micro-package entry point -> `GxkDatabasePackageModule`.
@InjectableInit.microPackage()
void initDatabasePackage() {}

@module
abstract class GxkDatabaseModule {
  /// Platform-correct storage: `Application Support` on desktop / app-private
  /// data on mobile. The drift default (Documents) would prompt for macOS
  /// Documents-folder access and expose the cache to the user.
  @lazySingleton
  GxkDatabase get gxkDatabase => GxkDatabase(
        driftDatabase(
          name: 'gxk_game',
          native: DriftNativeOptions(databaseDirectory: getApplicationSupportDirectory),
        ),
      );

  // Resolving DAOs through the injected [GxkDatabase] singleton guarantees a
  // single drift executor across all tables (avoids multiple-database warnings).
  @lazySingleton
  GameCacheDao gameCacheDao(GxkDatabase db) => db.gameCacheDao;

  @lazySingleton
  FavoriteDao favoriteDao(GxkDatabase db) => db.favoriteDao;

  @lazySingleton
  CheckinDao checkinDao(GxkDatabase db) => db.checkinDao;

  @lazySingleton
  OrdersCacheDao ordersCacheDao(GxkDatabase db) => db.ordersCacheDao;

  @lazySingleton
  TopicsCacheDao topicsCacheDao(GxkDatabase db) => db.topicsCacheDao;
}
