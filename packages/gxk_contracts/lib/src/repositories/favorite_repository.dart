import '../models/membership_models.dart';

/// Favorites and download logs contract.
abstract interface class FavoriteRepository {
  /// `GET /game/favList`.
  Future<List<FavoriteItem>> fetchFavorites({int page = 1, int pageSize = 20});

  /// `POST /game/userfav` — [favorite] true adds, false removes.
  Future<void> toggleFavorite(String articleId, bool favorite);

  /// `GET /game/downList` with offline drift fallback.
  Future<List<DownloadRecord>> fetchDownloadLogs({
    int page = 1,
    int pageSize = 20,
  });

  /// `POST /game/saveDownloadLog` plus local log insertion.
  Future<void> saveDownloadLog({
    required String articleId,
    required String action,
    String? downloadType,
  });
}
