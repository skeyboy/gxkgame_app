import 'package:drift/drift.dart';
import 'package:gxk_database/src/gxk_database.dart';

/// Plain data-transfer record for a cached game.
///
/// Keeps drift's generated types and `Value<T>` wrappers inside the database
/// package so feature modules never import drift directly.
class GameCacheRecord {
  const GameCacheRecord({
    required this.articleId,
    required this.title,
    this.categoryName,
    this.imglink,
    this.publishAt,
    this.code,
    this.realCode,
    this.downLink,
    this.downLinkKQ,
    this.downLinkXL,
    this.author,
    this.thumbnail,
    this.contentsHtml,
    this.isAdult = false,
    this.ispan = false,
    this.readTimes,
    this.articleType,
    required this.cachedAt,
    this.detailCachedAt,
  });

  factory GameCacheRecord.fromRow(CachedGame row) => GameCacheRecord(
        articleId: row.articleId,
        title: row.title,
        categoryName: row.categoryName,
        imglink: row.imglink,
        publishAt: row.publishAt,
        code: row.code,
        realCode: row.realCode,
        downLink: row.downLink,
        downLinkKQ: row.downLinkKQ,
        downLinkXL: row.downLinkXL,
        author: row.author,
        thumbnail: row.thumbnail,
        contentsHtml: row.contentsHtml,
        isAdult: row.isAdult,
        ispan: row.ispan,
        readTimes: row.readTimes,
        articleType: row.articleType,
        cachedAt: row.cachedAt,
        detailCachedAt: row.detailCachedAt,
      );

  final String articleId;
  final String title;
  final String? categoryName;
  final String? imglink;
  final DateTime? publishAt;
  final String? code;
  final String? realCode;
  final String? downLink;
  final String? downLinkKQ;
  final String? downLinkXL;
  final String? author;
  final String? thumbnail;
  final String? contentsHtml;
  final bool isAdult;
  final bool ispan;
  final int? readTimes;
  final int? articleType;
  final DateTime cachedAt;
  final DateTime? detailCachedAt;

  bool get hasDetail => detailCachedAt != null;

  /// Companion for list-level data: detail columns are [Value.absent] so an
  /// upsert never wipes previously cached detail payloads.
  CachedGamesCompanion toSummaryCompanion() => CachedGamesCompanion.insert(
        articleId: articleId,
        title: title,
        categoryName: Value<String?>(categoryName),
        imglink: Value<String?>(imglink),
        publishAt: Value<DateTime?>(publishAt),
        code: Value<String?>(code),
        downLink: Value<String?>(downLink),
        downLinkKQ: Value<String?>(downLinkKQ),
        isAdult: Value<bool>(isAdult),
        articleType: Value<int?>(articleType),
        cachedAt: cachedAt,
      );

  /// Companion for detail payloads: writes summary + detail columns and stamps
  /// [detailCachedAt].
  CachedGamesCompanion toDetailCompanion() => CachedGamesCompanion.insert(
        articleId: articleId,
        title: title,
        categoryName: Value<String?>(categoryName),
        imglink: Value<String?>(imglink),
        publishAt: Value<DateTime?>(publishAt),
        code: Value<String?>(code),
        realCode: Value<String?>(realCode),
        downLink: Value<String?>(downLink),
        downLinkKQ: Value<String?>(downLinkKQ),
        downLinkXL: Value<String?>(downLinkXL),
        author: Value<String?>(author),
        thumbnail: Value<String?>(thumbnail),
        contentsHtml: Value<String?>(contentsHtml),
        isAdult: Value<bool>(isAdult),
        ispan: Value<bool>(ispan),
        readTimes: Value<int?>(readTimes),
        cachedAt: cachedAt,
        detailCachedAt: Value<DateTime?>(detailCachedAt),
      );
}
