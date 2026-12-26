import 'package:flutter_test/flutter_test.dart';
import 'package:gxk_contracts/gxk_contracts.dart';
import 'package:gxk_module_discovery/src/data/discovery_mapper.dart';
import 'package:gxk_module_discovery/src/data/discovery_repository_impl.dart';
import 'package:gxk_module_discovery/src/data/discovery_static_data.dart';
import 'package:gxk_network/gxk_network.dart';

class _FakeGameApi implements GameApi {
  _FakeGameApi({required this.topics});

  final GameTopicListEnvelopeDto topics;
  int topicCalls = 0;

  @override
  Future<GameTopicListEnvelopeDto> fetchTopics() async {
    topicCalls++;
    return topics;
  }

  @override
  Future<GameListEnvelopeDto> fetchGameList({
    required int page,
    required int pageSize,
    String? keyword,
    String? cateId,
    int? type,
  }) => throw UnimplementedError();

  @override
  Future<GameDetailEnvelopeDto> fetchGameDetail(
    String articleId, {
    required String userId,
    required int type,
  }) => throw UnimplementedError();

  @override
  Future<GameDetailEnvelopeDto> fetchGameDetailPlain({required String id}) =>
      throw UnimplementedError();

  @override
  Future<GameStatsEnvelopeDto> fetchStats() => throw UnimplementedError();

  @override
  Future<TodayCountEnvelopeDto> fetchTodayCount() => throw UnimplementedError();

  @override
  Future<GameNoteEnvelopeDto> fetchNotes({
    required int page,
    required int pageSize,
    int? type,
    String? visible,
  }) => throw UnimplementedError();
}

class _FakeCatalogApi implements CatalogApi {
  _FakeCatalogApi({this.recommend, this.articles, this.fail = false});

  final CatalogListEnvelopeDto? recommend;
  final CatalogListEnvelopeDto? articles;
  final bool fail;

  String? lastTypes;
  String? lastMood;
  int? lastPage;
  int? lastPageSize;
  String? lastTopicKey;
  int recommendCalls = 0;
  int articleCalls = 0;

  @override
  Future<CatalogListEnvelopeDto> fetchRecommend({
    String? types,
    String? mood,
    int? page,
    int? pageSize,
  }) async {
    recommendCalls++;
    lastTypes = types;
    lastMood = mood;
    lastPage = page;
    lastPageSize = pageSize;
    if (fail) throw StateError('offline');
    return recommend ?? const CatalogListEnvelopeDto();
  }

  @override
  Future<CatalogListEnvelopeDto> fetchTopicArticles({
    required String topicKey,
    int? page,
    int? pageSize,
  }) async {
    articleCalls++;
    lastTopicKey = topicKey;
    lastPage = page;
    lastPageSize = pageSize;
    if (fail) throw StateError('offline');
    return articles ?? const CatalogListEnvelopeDto();
  }

  @override
  Future<CategoryListEnvelopeDto> fetchGameTypes() => throw UnimplementedError();

  @override
  Future<GameTopicListEnvelopeDto> fetchArticleTopics({required String articleId}) =>
      throw UnimplementedError();
}

void main() {
  test('fetchTopics maps valid topics and drops blank/business-error entries', () async {
    final _FakeGameApi api = _FakeGameApi(
      topics: GameTopicListEnvelopeDto(
        data: <GameTopicDto>[
          const GameTopicDto(topicKey: ' d加密 ', topicName: ' D加密-虚拟机 ', sort: 1, articleCount: 151),
          const GameTopicDto(topicKey: '', topicName: '空 Key'),
          const GameTopicDto(topicKey: 'no-name', topicName: '  '),
        ],
      ),
    );
    final DiscoveryRepositoryImpl repo = DiscoveryRepositoryImpl(api, _FakeCatalogApi());
    final List<GameTopic> topics = await repo.fetchTopics();

    expect(topics, hasLength(1));
    expect(topics.single.topicKey, 'd加密');
    expect(topics.single.topicName, 'D加密-虚拟机');
    expect(topics.single.articleCount, 151);

    final DiscoveryRepositoryImpl failing = DiscoveryRepositoryImpl(
      _FakeGameApi(topics: const GameTopicListEnvelopeDto(code: 500)),
      _FakeCatalogApi(),
    );
    expect(await failing.fetchTopics(), isEmpty);
  });

  test('fetchRecommend normalises query and maps catalogue envelope', () async {
    final _FakeCatalogApi api = _FakeCatalogApi(
      recommend: CatalogListEnvelopeDto(
        code: 0,
        currentPage: 2,
        pageSize: 3,
        totalCount: 9,
        data: <GameSummaryDto>[
          const GameSummaryDto(articleId: '10', title: '动作新游', categoryName: '动作冒险'),
          const GameSummaryDto(articleId: '11', title: '策略大作', categoryName: '策略游戏'),
          const GameSummaryDto(articleId: '12', title: '解谜小品', categoryName: '冒险解谜'),
        ],
      ),
    );
    final DiscoveryRepositoryImpl repo = DiscoveryRepositoryImpl(
      _FakeGameApi(topics: const GameTopicListEnvelopeDto()),
      api,
    );
    final GameListResult result = await repo.fetchRecommend(
      const RecommendQuery(types: <String>['动作冒险', ' ', '策略游戏'], mood: ' 烧脑策略 '),
      page: 0,
      pageSize: 99,
    );

    expect(api.recommendCalls, 1);
    expect(api.lastTypes, '动作冒险,策略游戏');
    expect(api.lastMood, '烧脑策略');
    expect(api.lastPage, 1);
    expect(api.lastPageSize, DiscoveryRepositoryImpl.maxPageSize);
    expect(result.items.map((GameSummary e) => e.articleId), <String>['10', '11', '12']);
    expect(result.items.first.categoryName, '动作冒险');
    expect(result.totalCount, 9);
    expect(result.totalPages, 3);
  });

  test('fetchTopicArticles validates topic key and clamps page size', () async {
    final _FakeCatalogApi api = _FakeCatalogApi(
      articles: CatalogListEnvelopeDto(
        data: <GameSummaryDto>[const GameSummaryDto(articleId: '7', title: '专题文章')],
      ),
    );
    final DiscoveryRepositoryImpl repo = DiscoveryRepositoryImpl(
      _FakeGameApi(topics: const GameTopicListEnvelopeDto()),
      api,
    );

    expect(await repo.fetchTopicArticles('   '), isEmpty);
    expect(api.articleCalls, 0);

    final List<GameSummary> articles = await repo.fetchTopicArticles(
      ' 生化系列 ',
      page: 0,
      pageSize: 0,
    );
    expect(api.lastTopicKey, '生化系列');
    expect(api.lastPage, 1);
    expect(api.lastPageSize, 1);
    expect(articles.single.articleId, '7');
  });

  test('all remote failures degrade to empty results; static assets stay available', () async {
    final _FakeCatalogApi api = _FakeCatalogApi(fail: true);
    final DiscoveryRepositoryImpl repo = DiscoveryRepositoryImpl(
      _FakeGameApi(topics: const GameTopicListEnvelopeDto(code: 42)),
      api,
    );

    expect(await repo.fetchTopics(), isEmpty);
    expect(await repo.fetchTopicArticles('key'), isEmpty);
    expect(
      await repo.fetchRecommend(const RecommendQuery()),
      const GameListResult(page: 1, pageSize: 20),
    );
    expect(await repo.fetchMusicSites(), DiscoveryStaticData.musicSites);
    expect(await repo.fetchFaqs(), DiscoveryStaticData.faqs);
    expect(await repo.fetchBanners(), DiscoveryStaticData.banners);
  });

  test('mappers tolerate omitted pagination metadata', () {
    const CatalogListEnvelopeDto fullPage = CatalogListEnvelopeDto(
      data: <GameSummaryDto>[
        GameSummaryDto(articleId: '1', title: 'A'),
        GameSummaryDto(articleId: '2', title: 'B'),
      ],
      pageSize: 2,
    );
    final GameListResult result = mapDiscoveryRecommendList(fullPage, page: 3, pageSize: 2);
    expect(result.page, 3);
    expect(result.totalPages, 4);
    expect(clampDiscoveryPageSize(-5), 1);
    expect(clampDiscoveryPageSize(999), 20);
  });
}
