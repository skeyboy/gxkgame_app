import 'package:gxk_contracts/gxk_contracts.dart';
import 'package:gxk_core/gxk_core.dart';
import 'package:gxk_network/gxk_network.dart';

/// Maximum `pageSize` accepted by the catalog endpoints.
const int discoveryMaxPageSize = 20;

String? _clean(String? value) {
  final String? trimmed = value?.trim();
  return (trimmed == null || trimmed.isEmpty) ? null : trimmed;
}

/// Maps a topic DTO to the domain model, dropping entries without usable
/// key/name so the topic grid never shows blank cards.
GameTopic? mapGameTopic(GameTopicDto dto) {
  final String key = dto.topicKey.trim();
  final String name = dto.topicName.trim();
  if (key.isEmpty || name.isEmpty) return null;
  return GameTopic(topicKey: key, topicName: name, sort: dto.sort, articleCount: dto.articleCount);
}

/// Maps a catalogue summary DTO to [GameSummary] without importing any other
/// feature module.
GameSummary mapDiscoverySummary(GameSummaryDto dto) => GameSummary(
  articleId: dto.articleId,
  title: dto.title,
  categoryName: dto.categoryName ?? '',
  imageUrl: _clean(dto.imglink),
  publishDate: parseGxkDate(dto.publishDate),
  code: _clean(dto.code),
  downLink: _clean(dto.downLink),
  downLinkKQ: _clean(dto.downLinkKQ),
  isAdult: dto.isAdult,
  isTop: dto.isTop,
  articleType: dto.articleType,
);

/// Maps a `GET /Game/recommend` envelope into [GameListResult], deriving
/// `totalPages` when the server omits it.
GameListResult mapDiscoveryRecommendList(
  CatalogListEnvelopeDto dto, {
  required int page,
  required int pageSize,
}) {
  if (dto.code != 0) return GameListResult(page: page, pageSize: pageSize);
  final List<GameSummary> items = dto.data.map(mapDiscoverySummary).toList(growable: false);
  final int safeSize = clampDiscoveryPageSize(dto.pageSize > 0 ? dto.pageSize : pageSize);
  final int inferredPages = items.length >= safeSize ? page + 1 : (items.isEmpty ? 0 : page);
  final int totalPages = dto.totalPages > 0
      ? dto.totalPages
      : (dto.totalCount > 0 ? (dto.totalCount + safeSize - 1) ~/ safeSize : inferredPages);
  return GameListResult(
    items: items,
    page: page,
    pageSize: safeSize,
    totalCount: dto.totalCount,
    totalPages: totalPages,
  );
}

int clampDiscoveryPageSize(int size) {
  if (size < 1) return 1;
  return size > discoveryMaxPageSize ? discoveryMaxPageSize : size;
}

String? cleanDiscoveryText(String? value) => _clean(value);
