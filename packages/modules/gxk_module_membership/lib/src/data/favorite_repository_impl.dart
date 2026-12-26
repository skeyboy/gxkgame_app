import 'package:gxk_contracts/gxk_contracts.dart';
import 'package:gxk_core/gxk_core.dart';
import 'package:gxk_database/gxk_database.dart';
import 'package:gxk_module_membership/src/data/membership_mapper.dart';
import 'package:gxk_network/gxk_network.dart';
import 'package:injectable/injectable.dart';

/// Default [FavoriteRepository] backed by `InteractionApi` with drift offline
/// cache fallback.
///
/// * `favList` / `userfav` use `InteractionApi` and mirror writes to
///   [FavoriteDao], so a failed remote read falls back to the local table;
/// * `saveDownloadLog` writes to `InteractionApi` and mirrors to the local
///   `download_logs` table via [GameCacheDao]. `downList` is not exposed by
///   `InteractionApi` yet, so `fetchDownloadLogs` reads the local log table.
@Singleton(as: FavoriteRepository)
class FavoriteRepositoryImpl implements FavoriteRepository {
  FavoriteRepositoryImpl(this._interactionApi, this._favoriteDao, this._gameCacheDao);

  final InteractionApi _interactionApi;
  final FavoriteDao _favoriteDao;
  final GameCacheDao _gameCacheDao;

  @override
  Future<List<FavoriteItem>> fetchFavorites({int page = 1, int pageSize = 20}) async {
    final int safePage = page < 1 ? 1 : page;
    final int safeSize = _clampPageSize(pageSize);
    try {
      final FavoriteListEnvelopeDto dto = await guardGxkApi(
        () => _interactionApi.fetchFavList(page: safePage, pageSize: safeSize),
      );
      if (dto.code != 0) {
        throw mapApiFailure(dto.code, dto.message, '获取收藏失败');
      }
      final List<FavoriteItem> items = dto.data
          .map(mapFavoriteItem)
          .where((FavoriteItem e) => e.articleId.isNotEmpty)
          .toList(growable: false);
      for (final FavoriteItem item in items) {
        _lastKnownTitles[item.articleId] = item.title;
      }
      await _cacheFavorites(items);
      return items;
    } on AppFailure catch (error) {
      if (error.isUnauthorized || error.kind == FailureKind.business) rethrow;
      return _cachedFavorites(safePage, safeSize);
    }
  }

  @override
  Future<void> toggleFavorite(String articleId, bool favorite) async {
    final String id = articleId.trim();
    if (id.isEmpty) {
      throw const AppFailure.business(-1, '缺少游戏文章 ID');
    }
    // Keep local cache in sync before the remote call so offline toggles stick.
    if (favorite) {
      final FavoriteCacheRecord? existing = await _favoriteDao.find(id);
      final String title = existing?.title ?? await _resolveTitle(id) ?? id;
      final String? category = existing?.categoryName ?? await _resolveCategory(id);
      await _favoriteDao.upsert(
        FavoriteCacheRecord(
          articleId: id,
          title: title,
          categoryName: category,
          addedAt: existing?.addedAt ?? DateTime.now(),
        ),
      );
    } else {
      await _favoriteDao.remove(id);
    }

    try {
      final ApiAckDto ack = await guardGxkApi(
        () => _interactionApi.userFav(
          UserFavRequestDto(articleId: id, isFav: favorite, favorite: favorite),
        ),
      );
      if (ack.code != 0) {
        throw mapApiFailure(ack.code, ack.message, favorite ? '收藏失败' : '取消收藏失败');
      }
    } on AppFailure catch (error) {
      if (error.isUnauthorized || error.kind == FailureKind.business) rethrow;
      // Offline: the local mirror already reflects the requested change.
    }
  }

  @override
  Future<List<DownloadRecord>> fetchDownloadLogs({int page = 1, int pageSize = 20}) async {
    final int safePage = page < 1 ? 1 : page;
    final int safeSize = _clampPageSize(pageSize);
    final int offset = (safePage - 1) * safeSize;
    final List<DownloadLog> rows = await _gameCacheDao.recentLogs(limit: offset + safeSize);
    if (offset >= rows.length) return const <DownloadRecord>[];
    return rows.skip(offset).take(safeSize).map(mapDownloadLog).toList(growable: false);
  }

  @override
  Future<void> saveDownloadLog({
    required String articleId,
    required String action,
    String? downloadType,
  }) async {
    final String id = articleId.trim();
    if (id.isEmpty) return;
    final String safeAction = action.trim().isEmpty ? 'view' : action.trim();
    final String title = _cachedTitleOf(id) ?? await _resolveTitle(id) ?? id;

    try {
      await _gameCacheDao.logEvent(articleId: id, title: title, action: safeAction);
    } catch (_) {
      // Local logging is best-effort.
    }

    try {
      final ApiAckDto ack = await guardGxkApi(
        () => _interactionApi.saveDownloadLog(
          SaveDownloadLogRequestDto(
            articleId: id,
            title: title,
            action: safeAction,
            downloadType: downloadType,
          ),
        ),
      );
      if (ack.code != 0) {
        throw mapApiFailure(ack.code, ack.message, '保存下载记录失败');
      }
    } on AppFailure catch (error) {
      if (error.isUnauthorized || error.kind == FailureKind.business) rethrow;
      // Offline: the local log table already contains the event.
    }
  }

  Future<List<FavoriteItem>> _cachedFavorites(int page, int pageSize) async {
    final int offset = (page - 1) * pageSize;
    final List<FavoriteCacheRecord> cached = await _favoriteDao.fetchAll(
      limit: pageSize,
      offset: offset,
    );
    return cached.map(mapCachedFavorite).toList(growable: false);
  }

  Future<void> _cacheFavorites(List<FavoriteItem> items) async {
    if (items.isEmpty) return;
    try {
      await _favoriteDao.upsertAll(items.map(toFavoriteCache).toList(growable: false));
    } catch (_) {
      // Cache writes are best-effort.
    }
  }

  String? _cachedTitleOf(String articleId) => _lastKnownTitles[articleId];

  final Map<String, String> _lastKnownTitles = <String, String>{};

  Future<String?> _resolveTitle(String articleId) async {
    try {
      final GameCacheRecord? cached = await _gameCacheDao.findGame(articleId);
      if (cached != null && cached.title.isNotEmpty) return cached.title;
    } catch (_) {
      // Ignore cache lookup failures.
    }
    final FavoriteCacheRecord? favorite = await _favoriteDao.find(articleId);
    return favorite?.title;
  }

  Future<String?> _resolveCategory(String articleId) async {
    try {
      final GameCacheRecord? cached = await _gameCacheDao.findGame(articleId);
      if (cached != null && (cached.categoryName?.isNotEmpty ?? false)) {
        return cached.categoryName;
      }
    } catch (_) {
      // Ignore cache lookup failures.
    }
    return null;
  }

  int _clampPageSize(int pageSize) => pageSize < 1
      ? 1
      : (pageSize > MembershipPlans.maxPageSize ? MembershipPlans.maxPageSize : pageSize);
}
