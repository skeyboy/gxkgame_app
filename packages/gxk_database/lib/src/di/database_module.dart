import 'package:drift_flutter/drift_flutter.dart';
import 'package:gxk_database/src/daos/checkin_dao.dart';
import 'package:gxk_database/src/daos/favorite_dao.dart';
import 'package:gxk_database/src/daos/game_cache_dao.dart';
import 'package:gxk_database/src/daos/orders_cache_dao.dart';
import 'package:gxk_database/src/daos/topics_cache_dao.dart';
import 'package:gxk_database/src/gxk_database.dart';
import 'package:injectable/injectable.dart';

/// Micro-package entry point -> `GxkDatabasePackageModule`.
@InjectableInit.microPackage()
void initDatabasePackage() {}

@module
abstract class GxkDatabaseModule {
  @lazySingleton
  GxkDatabase get gxkDatabase => GxkDatabase(driftDatabase(name: 'gxk_game'));

  @lazySingleton
  GameCacheDao get gameCacheDao => gxkDatabase.gameCacheDao;

  @lazySingleton
  FavoriteDao get favoriteDao => gxkDatabase.favoriteDao;

  @lazySingleton
  CheckinDao get checkinDao => gxkDatabase.checkinDao;

  @lazySingleton
  OrdersCacheDao get ordersCacheDao => gxkDatabase.ordersCacheDao;

  @lazySingleton
  TopicsCacheDao get topicsCacheDao => gxkDatabase.topicsCacheDao;
}
