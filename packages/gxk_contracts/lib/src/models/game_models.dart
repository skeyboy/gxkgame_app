import 'package:freezed_annotation/freezed_annotation.dart';

part 'game_models.freezed.dart';

/// Lightweight game entry shown in lists, hot ranks and cache fallbacks.
@freezed
abstract class GameSummary with _$GameSummary {
  const factory GameSummary({
    required String articleId,
    required String title,
    @Default('') String categoryName,
    String? imageUrl,
    DateTime? publishDate,
    String? code,
    String? downLink,
    String? downLinkKQ,
    @Default(false) bool isAdult,
    @Default(false) bool isTop,
    int? articleType,
  }) = _GameSummary;
}

/// Full game detail as shown on the detail page.
@freezed
abstract class GameDetail with _$GameDetail {
  const factory GameDetail({
    required String articleId,
    required String title,
    @Default('') String categoryName,
    String? imageUrl,
    String? author,
    DateTime? publishDate,
    String? code,
    String? realCode,
    String? downLink,
    String? downLinkKQ,
    String? downLinkXL,
    @Default('') String contentsHtml,
    @Default('') String thumbnail,
    @Default(false) bool isAdult,
    @Default(false) bool isFav,
    @Default(false) bool ispan,
    int? readTimes,
    @Default(false) bool fromCache,
  }) = _GameDetail;
}

/// Download-rank entry (`/game/sta`).
@freezed
abstract class HotGame with _$HotGame {
  const factory HotGame({
    required String articleId,
    required String title,
    @Default(0) int downloadCount,
  }) = _HotGame;
}

/// Today / yesterday / last-month download ranks.
@freezed
abstract class GameStats with _$GameStats {
  const factory GameStats({
    @Default(<HotGame>[]) List<HotGame> today,
    @Default(<HotGame>[]) List<HotGame> yesterday,
    @Default(<HotGame>[]) List<HotGame> lastMonth,
  }) = _GameStats;

  const GameStats._();

  bool get isEmpty => today.isEmpty && yesterday.isEmpty && lastMonth.isEmpty;
}

/// Guest note attached to a game (`/game/noteList`).
@freezed
abstract class GameNote with _$GameNote {
  const factory GameNote({
    required String noteId,
    required String content,
    @Default(false) bool isTop,
    DateTime? createTime,
    String? userId,
    @Default(false) bool isMember,
    @Default(false) bool isPermanent,
    @Default(1) int type,
  }) = _GameNote;
}

/// Query object for `/game/list`.
///
/// The server clamps `pageSize` to [maxPageSize]; [normalized] does it up-front
/// so the echoed pagination metadata matches what was requested.
@freezed
abstract class GameListQuery with _$GameListQuery {
  const factory GameListQuery({
    @Default(1) int page,
    @Default(10) int pageSize,
    String? keyword,
    String? categoryId,
    int? type,
  }) = _GameListQuery;

  const GameListQuery._();

  static const int maxPageSize = 20;

  GameListQuery normalized() {
    final int safePage = page < 1 ? 1 : page;
    final int safeSize = pageSize < 1
        ? 1
        : (pageSize > maxPageSize ? maxPageSize : pageSize);
    if (safePage == page && safeSize == pageSize) return this;
    return copyWith(page: safePage, pageSize: safeSize);
  }
}

/// One page of games plus server pagination metadata.
@freezed
abstract class GameListResult with _$GameListResult {
  const factory GameListResult({
    @Default(<GameSummary>[]) List<GameSummary> items,
    @Default(1) int page,
    @Default(10) int pageSize,
    @Default(0) int totalCount,
    @Default(0) int totalPages,
    @Default(false) bool fromCache,
  }) = _GameListResult;

  const GameListResult._();

  bool get hasMore => page < totalPages;
}
