import 'package:gxk_contracts/gxk_contracts.dart';
import 'package:gxk_module_game/src/data/game_mapper.dart';
import 'package:gxk_network/gxk_network.dart';
import 'package:injectable/injectable.dart';

/// [CatalogRepository] backed by [CatalogApi].
///
/// Catalog endpoints are supplementary to the core game library: any transport
/// or business failure degrades to an empty result instead of breaking pages.
@Singleton(as: CatalogRepository)
class CatalogRepositoryImpl implements CatalogRepository {
  CatalogRepositoryImpl(this._api);

  final CatalogApi _api;

  static const int maxPageSize = 20;

  @override
  Future<List<GameCategory>> fetchCategories() async {
    try {
      final CategoryListEnvelopeDto dto = await guardGxkApi(_api.fetchGameTypes);
      if (dto.code != 0) return const <GameCategory>[];
      return dto.data.map(mapGameCategory).whereType<GameCategory>().toList(growable: false);
    } catch (_) {
      return const <GameCategory>[];
    }
  }

  @override
  Future<GameListResult> fetchRecommend(
    RecommendQuery query, {
    int page = 1,
    int pageSize = 20,
  }) async {
    final int safePage = page < 1 ? 1 : page;
    final int safeSize = clampCatalogPageSize(pageSize);
    try {
      final String? types = blankToNull(
        query.types.map((String e) => e.trim()).where((String e) => e.isNotEmpty).join(','),
      );
      final CatalogListEnvelopeDto dto = await guardGxkApi(
        () => _api.fetchRecommend(
          types: types,
          mood: blankToNull(query.mood),
          page: safePage,
          pageSize: safeSize,
        ),
      );
      return mapCatalogList(dto, page: safePage, pageSize: safeSize);
    } catch (_) {
      return GameListResult(page: safePage, pageSize: safeSize);
    }
  }

  @override
  Future<List<GameSummary>> fetchTopicArticles(
    String topicKey, {
    int page = 1,
    int pageSize = 20,
  }) async {
    final String? key = blankToNull(topicKey);
    if (key == null) return const <GameSummary>[];
    try {
      final CatalogListEnvelopeDto dto = await guardGxkApi(
        () => _api.fetchTopicArticles(
          topicKey: key,
          page: page < 1 ? 1 : page,
          pageSize: clampCatalogPageSize(pageSize),
        ),
      );
      if (dto.code != 0) return const <GameSummary>[];
      return mapCatalogSummaries(dto.data);
    } catch (_) {
      return const <GameSummary>[];
    }
  }
}

/// Maps a category DTO, tolerating the `cateId`/`cateName` aliases. Returns
/// `null` for entries without a usable id and name.
GameCategory? mapGameCategory(GameCategoryDto dto) {
  final String id = dto.resolvedId.trim();
  final String name = dto.resolvedName.trim();
  if (id.isEmpty || name.isEmpty) return null;
  return GameCategory(categoryId: id, name: name, count: dto.count);
}

/// Maps catalogue summaries to domain models.
List<GameSummary> mapCatalogSummaries(List<GameSummaryDto> dtos) =>
    dtos.map((GameSummaryDto e) => e.toDomain()).toList(growable: false);

/// Maps a catalogue list envelope (bare list or paged object) to a domain
/// [GameListResult], deriving `totalPages` when the server omits it.
GameListResult mapCatalogList(
  CatalogListEnvelopeDto dto, {
  required int page,
  required int pageSize,
}) {
  if (dto.code != 0) return GameListResult(page: page, pageSize: pageSize);
  final List<GameSummary> items = mapCatalogSummaries(dto.data);
  final int safeSize = clampCatalogPageSize(dto.pageSize > 0 ? dto.pageSize : pageSize);
  final int inferredPages = items.length >= safeSize ? page + 1 : (items.isEmpty ? 0 : page);
  final int totalPages = dto.totalPages > 0
      ? dto.totalPages
      : (dto.totalCount > 0 ? (dto.totalCount + safeSize - 1) ~/ safeSize : inferredPages);
  return GameListResult(
    items: items,
    page: dto.currentPage > 0 ? dto.currentPage : page,
    pageSize: safeSize,
    totalCount: dto.totalCount,
    totalPages: totalPages,
  );
}

int clampCatalogPageSize(int size) {
  if (size < 1) return 1;
  return size > CatalogRepositoryImpl.maxPageSize ? CatalogRepositoryImpl.maxPageSize : size;
}

String? blankToNull(String? value) {
  final String? trimmed = value?.trim();
  return (trimmed == null || trimmed.isEmpty) ? null : trimmed;
}
