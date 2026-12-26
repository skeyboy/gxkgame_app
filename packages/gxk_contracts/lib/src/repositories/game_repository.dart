import '../models/game_models.dart';

/// Game domain contract — implemented by `gxk_module_game`, resolved via DI.
///
/// Every implementation is expected to be remote-first with a drift cache
/// fallback; results served from cache carry `fromCache == true`.
abstract interface class GameRepository {
  /// `GET /game/list` — [query] is normalised (pageSize clamped to 20).
  Future<GameListResult> fetchGames(GameListQuery query);

  /// `GET /game/{articleId}?userId=&type=` — field-encrypted route.
  Future<GameDetail> fetchGameDetail(String articleId);

  /// `GET /game/sta` — today / yesterday / last-month download ranks.
  Future<GameStats> fetchStats();

  /// `GET /game/noteList` — guest notes for a game.
  Future<List<GameNote>> fetchNotes({
    int page = 1,
    int pageSize = 20,
    int? type,
  });

  /// `GET /game/todayCount` — today's counters.
  Future<int> fetchTodayCount();

  /// Locally cached games ordered by most recently cached first.
  Future<List<GameSummary>> fetchRecentlyCached({int limit = 10});

  /// Empties the local game cache.
  Future<void> clearCache();
}
