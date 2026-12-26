import 'package:gxk_contracts/gxk_contracts.dart';
import 'package:gxk_core/gxk_core.dart';
import 'package:gxk_database/gxk_database.dart';
import 'package:gxk_network/gxk_network.dart';

String? _clean(String? value) {
  final String? trimmed = value?.trim();
  return (trimmed == null || trimmed.isEmpty) ? null : trimmed;
}

extension GameSummaryDtoMapper on GameSummaryDto {
  GameSummary toDomain() => GameSummary(
        articleId: articleId,
        title: title,
        categoryName: categoryName ?? '',
        imageUrl: _clean(imglink),
        publishDate: parseGxkDate(publishDate),
        code: _clean(code),
        downLink: _clean(downLink),
        downLinkKQ: _clean(downLinkKQ),
        isAdult: isAdult,
        isTop: isTop,
        articleType: articleType,
      );

  GameCacheRecord toCacheRecord(DateTime now) => GameCacheRecord(
        articleId: articleId,
        title: title,
        categoryName: _clean(categoryName),
        imglink: _clean(imglink),
        publishAt: parseGxkDate(publishDate),
        code: _clean(code),
        downLink: _clean(downLink),
        downLinkKQ: _clean(downLinkKQ),
        isAdult: isAdult,
        articleType: articleType,
        cachedAt: now,
      );
}

extension GameDetailDtoMapper on GameDetailDto {
  GameDetail toDomain() => GameDetail(
        articleId: articleId,
        title: title,
        categoryName: categoryName ?? '',
        imageUrl: _clean(imglink),
        author: _clean(author),
        publishDate: parseGxkDate(publishDate),
        code: _clean(code),
        realCode: _clean(realCode),
        downLink: _clean(downLink),
        downLinkKQ: _clean(downLinkKQ),
        downLinkXL: _clean(downLinkXL),
        contentsHtml: contents ?? content ?? '',
        thumbnail: thumbnail ?? '',
        isAdult: isAdult,
        isFav: isFav,
        ispan: _clean(ispan)?.toLowerCase() == 'true',
        readTimes: readTimes,
      );

  GameCacheRecord toCacheRecord(DateTime now) => GameCacheRecord(
        articleId: articleId,
        title: title,
        categoryName: _clean(categoryName),
        imglink: _clean(imglink),
        publishAt: parseGxkDate(publishDate),
        code: _clean(code),
        realCode: _clean(realCode),
        downLink: _clean(downLink),
        downLinkKQ: _clean(downLinkKQ),
        downLinkXL: _clean(downLinkXL),
        author: _clean(author),
        thumbnail: _clean(thumbnail),
        contentsHtml: contents ?? content,
        isAdult: isAdult,
        ispan: _clean(ispan)?.toLowerCase() == 'true',
        readTimes: readTimes,
        cachedAt: now,
        detailCachedAt: now,
      );
}

extension HotGameDtoMapper on HotGameDto {
  HotGame toDomain() => HotGame(
        articleId: articleId,
        title: title,
        downloadCount: int.tryParse(downloadCount ?? '') ?? 0,
      );
}

extension GameStatsDtoMapper on GameStatsDto {
  GameStats toDomain() => GameStats(
        today: today.map((HotGameDto e) => e.toDomain()).toList(growable: false),
        yesterday: yesterday.map((HotGameDto e) => e.toDomain()).toList(growable: false),
        lastMonth: lastMonth.map((HotGameDto e) => e.toDomain()).toList(growable: false),
      );
}

extension GameNoteDtoMapper on GameNoteDto {
  GameNote toDomain() => GameNote(
        noteId: noteId ?? '',
        content: content ?? '',
        isTop: (isTop ?? '').toLowerCase() == 'true',
        createTime: parseGxkDate(createTime),
        userId: _clean(userId),
        isMember: isMember ?? false,
        isPermanent: isPermanent ?? false,
        type: type ?? 1,
      );
}

extension GameCacheRecordMapper on GameCacheRecord {
  GameSummary toSummary() => GameSummary(
        articleId: articleId,
        title: title,
        categoryName: categoryName ?? '',
        imageUrl: imglink,
        publishDate: publishAt,
        code: code,
        downLink: downLink,
        downLinkKQ: downLinkKQ,
        isAdult: isAdult,
        articleType: articleType,
      );

  GameDetail toDetail({bool fromCache = true}) => GameDetail(
        articleId: articleId,
        title: title,
        categoryName: categoryName ?? '',
        imageUrl: imglink,
        author: author,
        publishDate: publishAt,
        code: code,
        realCode: realCode,
        downLink: downLink,
        downLinkKQ: downLinkKQ,
        downLinkXL: downLinkXL,
        contentsHtml: contentsHtml ?? '',
        thumbnail: thumbnail ?? '',
        isAdult: isAdult,
        ispan: ispan,
        readTimes: readTimes,
        fromCache: fromCache,
      );
}
