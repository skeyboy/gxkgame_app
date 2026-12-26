import 'package:gxk_contracts/gxk_contracts.dart';
import 'package:gxk_core/gxk_core.dart';
import 'package:gxk_database/gxk_database.dart';
import 'package:gxk_module_game/src/data/game_mapper.dart';
import 'package:gxk_network/gxk_network.dart';
import 'package:injectable/injectable.dart';

/// Default [GameRepository]: remote-first with a drift cache fallback.
///
/// * list / detail are decrypted by `FieldDecryptInterceptor`, mapped to domain
///   models and written back to the local cache;
/// * when the network fails (or the article is already cached), the cached copy
///   is returned with `fromCache == true`.
@Singleton(as: GameRepository)
class GameRepositoryImpl implements GameRepository {
  GameRepositoryImpl(this._api, this._dao);

  final GameApi _api;
  final GameCacheDao _dao;

  @override
  Future<GameListResult> fetchGames(GameListQuery query) async {
    final GameListQuery q = query.normalized();
    try {
      final GameListEnvelopeDto dto = await guardGxkApi(
        () => _api.fetchGameList(
          page: q.page,
          pageSize: q.pageSize,
          keyword: _blankToNull(q.keyword),
          cateId: _blankToNull(q.categoryId),
          type: q.type,
        ),
      );
      final GameListPageDto? page = dto.data;
      if (dto.code != 0 || page == null) {
        throw AppFailure.business(dto.code, dto.message.isEmpty ? '获取游戏列表失败' : dto.message);
      }
      final DateTime now = DateTime.now();
      final List<GameSummary> items =
          page.list.map((GameSummaryDto e) => e.toDomain()).toList(growable: false);
      await _dao.upsertSummaries(
        page.list.map((GameSummaryDto e) => e.toCacheRecord(now)).toList(growable: false),
      );
      return GameListResult(
        items: items,
        page: page.currentPage,
        pageSize: page.pageSize,
        totalCount: page.totalCount,
        totalPages: page.totalPages,
      );
    } on AppFailure {
      // Keyword search cannot be answered from the local cache.
      if (_blankToNull(q.keyword) != null || q.page > 1) rethrow;
      final List<GameCacheRecord> cached = await _dao.recentGames(limit: q.pageSize);
      if (cached.isEmpty) rethrow;
      return GameListResult(
        items: cached.map((GameCacheRecord e) => e.toSummary()).toList(growable: false),
        page: 1,
        pageSize: q.pageSize,
        totalCount: cached.length,
        totalPages: 1,
        fromCache: true,
      );
    }
  }

  @override
  Future<GameDetail> fetchGameDetail(String articleId) async {
    try {
      final GameDetailEnvelopeDto dto = await guardGxkApi(
        () => _api.fetchGameDetail(articleId, userId: '0', type: 1),
      );
      final GameDetailDto? data = dto.data;
      if (dto.code != 0 || data == null) {
        throw AppFailure.business(dto.code, dto.message.isEmpty ? '获取游戏详情失败' : dto.message);
      }
      final DateTime now = DateTime.now();
      final GameDetail detail = data.toDomain();
      await _dao.upsertDetail(data.toCacheRecord(now));
      await _dao.logEvent(articleId: articleId, title: detail.title, action: 'detail');
      return detail;
    } on AppFailure {
      final GameCacheRecord? cached = await _dao.findGame(articleId);
      if (cached == null || !cached.hasDetail) rethrow;
      return cached.toDetail();
    }
  }

  @override
  Future<GameStats> fetchStats() async {
    final GameStatsEnvelopeDto dto = await guardGxkApi(_api.fetchStats);
    final GameStatsDto? data = dto.data;
    if (dto.code != 0 || data == null) {
      throw AppFailure.business(dto.code, dto.message.isEmpty ? '获取榜单失败' : dto.message);
    }
    return data.toDomain();
  }

  @override
  Future<List<GameNote>> fetchNotes({int page = 1, int pageSize = 20, int? type}) async {
    final GameNoteEnvelopeDto dto = await guardGxkApi(
      () => _api.fetchNotes(page: page, pageSize: pageSize, type: type),
    );
    final GameNotePageDto? data = dto.data;
    if (dto.code != 0 || data == null) {
      throw AppFailure.business(dto.code, dto.message.isEmpty ? '获取留言失败' : dto.message);
    }
    return data.list.map((GameNoteDto e) => e.toDomain()).toList(growable: false);
  }

  @override
  Future<int> fetchTodayCount() async {
    final TodayCountEnvelopeDto dto = await guardGxkApi(_api.fetchTodayCount);
    return dto.data?.totalCount ?? 0;
  }

  @override
  Future<List<GameSummary>> fetchRecentlyCached({int limit = 10}) async {
    final List<GameCacheRecord> rows = await _dao.recentGames(limit: limit);
    return rows.map((GameCacheRecord e) => e.toSummary()).toList(growable: false);
  }

  @override
  Future<void> clearCache() => _dao.clearGames();

  static String? _blankToNull(String? value) {
    final String? trimmed = value?.trim();
    return (trimmed == null || trimmed.isEmpty) ? null : trimmed;
  }
}
