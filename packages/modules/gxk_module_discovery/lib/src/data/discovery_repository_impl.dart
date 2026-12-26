import 'package:gxk_contracts/gxk_contracts.dart';
import 'package:gxk_module_discovery/src/data/discovery_mapper.dart';
import 'package:gxk_module_discovery/src/data/discovery_static_data.dart';
import 'package:gxk_network/gxk_network.dart';
import 'package:injectable/injectable.dart';

/// [DiscoveryRepository] backed by `GameApi`, `CatalogApi` and static assets.
///
/// Every remote call is guarded; transport, decoding or business failures
/// degrade to empty results so discovery pages stay usable offline.
@Singleton(as: DiscoveryRepository)
class DiscoveryRepositoryImpl implements DiscoveryRepository {
  DiscoveryRepositoryImpl(this._gameApi, this._catalogApi);

  final GameApi _gameApi;
  final CatalogApi _catalogApi;

  static const int maxPageSize = discoveryMaxPageSize;

  @override
  Future<List<GameTopic>> fetchTopics() async {
    try {
      final GameTopicListEnvelopeDto dto = await guardGxkApi(_gameApi.fetchTopics);
      if (dto.code != 0) return const <GameTopic>[];
      return dto.data.map(mapGameTopic).whereType<GameTopic>().toList(growable: false);
    } catch (_) {
      return const <GameTopic>[];
    }
  }

  @override
  Future<List<GameSummary>> fetchTopicArticles(
    String topicKey, {
    int page = 1,
    int pageSize = 20,
  }) async {
    final String? key = cleanDiscoveryText(topicKey);
    if (key == null) return const <GameSummary>[];
    final int safePage = page < 1 ? 1 : page;
    final int safeSize = clampDiscoveryPageSize(pageSize);
    try {
      final CatalogListEnvelopeDto dto = await guardGxkApi(
        () => _catalogApi.fetchTopicArticles(topicKey: key, page: safePage, pageSize: safeSize),
      );
      if (dto.code != 0) return const <GameSummary>[];
      return dto.data.map(mapDiscoverySummary).toList(growable: false);
    } catch (_) {
      return const <GameSummary>[];
    }
  }

  @override
  Future<GameListResult> fetchRecommend(
    RecommendQuery query, {
    int page = 1,
    int pageSize = 20,
  }) async {
    final int safePage = page < 1 ? 1 : page;
    final int safeSize = clampDiscoveryPageSize(pageSize);
    try {
      final String? types = cleanDiscoveryText(
        query.types.map((String e) => e.trim()).where((String e) => e.isNotEmpty).join(','),
      );
      final CatalogListEnvelopeDto dto = await guardGxkApi(
        () => _catalogApi.fetchRecommend(
          types: types,
          mood: cleanDiscoveryText(query.mood),
          page: safePage,
          pageSize: safeSize,
        ),
      );
      return mapDiscoveryRecommendList(dto, page: safePage, pageSize: safeSize);
    } catch (_) {
      return GameListResult(page: safePage, pageSize: safeSize);
    }
  }

  @override
  Future<List<MusicSite>> fetchMusicSites() async => DiscoveryStaticData.musicSites;

  @override
  Future<List<FaqItem>> fetchFaqs() async => DiscoveryStaticData.faqs;

  @override
  Future<List<BannerItem>> fetchBanners() async => DiscoveryStaticData.banners;
}
