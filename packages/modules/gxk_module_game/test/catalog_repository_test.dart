import 'package:flutter_test/flutter_test.dart';
import 'package:gxk_contracts/gxk_contracts.dart';
import 'package:gxk_core/gxk_core.dart';
import 'package:gxk_module_game/src/data/catalog_repository_impl.dart';
import 'package:gxk_network/gxk_network.dart';

class _FakeCatalogApi implements CatalogApi {
  _FakeCatalogApi({
    this.categories = const CategoryListEnvelopeDto(),
    this.recommend = const CatalogListEnvelopeDto(),
    this.topicArticles = const CatalogListEnvelopeDto(),
    this.error,
  });

  CategoryListEnvelopeDto categories;
  CatalogListEnvelopeDto recommend;
  CatalogListEnvelopeDto topicArticles;
  Object? error;

  String? types;
  String? mood;
  int? page;
  int? pageSize;
  String? topicKey;

  @override
  Future<CategoryListEnvelopeDto> fetchGameTypes() async {
    if (error != null) throw error!;
    return categories;
  }

  @override
  Future<CatalogListEnvelopeDto> fetchRecommend({
    String? types,
    String? mood,
    int? page,
    int? pageSize,
  }) async {
    this.types = types;
    this.mood = mood;
    this.page = page;
    this.pageSize = pageSize;
    if (error != null) throw error!;
    return recommend;
  }

  @override
  Future<CatalogListEnvelopeDto> fetchTopicArticles({
    required String topicKey,
    int? page,
    int? pageSize,
  }) async {
    this.topicKey = topicKey;
    this.page = page;
    this.pageSize = pageSize;
    if (error != null) throw error!;
    return topicArticles;
  }

  @override
  Future<GameTopicListEnvelopeDto> fetchArticleTopics({required String articleId}) async =>
      const GameTopicListEnvelopeDto();
}

void main() {
  test('fetchCategories maps aliases and skips blank entries', () async {
    final _FakeCatalogApi api = _FakeCatalogApi(
      categories: CategoryListEnvelopeDto(
        code: 0,
        data: <GameCategoryDto>[
          const GameCategoryDto(categoryId: '2', name: '动作冒险', count: 42),
          const GameCategoryDto(cateId: '7', cateName: ' 角色扮演 ', count: 18),
          const GameCategoryDto(categoryId: '', name: '无名'),
          const GameCategoryDto(name: '无 ID'),
        ],
      ),
    );
    final CatalogRepositoryImpl repository = CatalogRepositoryImpl(api);

    final List<GameCategory> result = await repository.fetchCategories();

    expect(result, hasLength(2));
    expect(result.first.categoryId, '2');
    expect(result.first.name, '动作冒险');
    expect(result.first.count, 42);
    expect(result.last.categoryId, '7');
    expect(result.last.name, '角色扮演');
  });

  test('fetchCategories returns empty list on business or network failure', () async {
    final _FakeCatalogApi api = _FakeCatalogApi(error: const AppFailure.network());
    final CatalogRepositoryImpl repository = CatalogRepositoryImpl(api);
    expect(await repository.fetchCategories(), isEmpty);
  });

  test('fetchRecommend forwards filters and maps paged envelope', () async {
    final _FakeCatalogApi api = _FakeCatalogApi(
      recommend: CatalogListEnvelopeDto(
        code: 0,
        currentPage: 2,
        pageSize: 10,
        totalCount: 25,
        totalPages: 3,
        data: <GameSummaryDto>[
          const GameSummaryDto(
            articleId: 'a1',
            title: '测试游戏',
            categoryName: '动作冒险',
            imglink: 'https://example.com/a.jpg',
            downLink: 'https://pan.baidu.com/1',
          ),
        ],
      ),
    );
    final CatalogRepositoryImpl repository = CatalogRepositoryImpl(api);

    final GameListResult result = await repository.fetchRecommend(
      const RecommendQuery(types: <String>['动作', '角色扮演', ' '], mood: ' 热血刺激 '),
      page: 2,
      pageSize: 50,
    );

    expect(api.types, '动作,角色扮演');
    expect(api.mood, '热血刺激');
    expect(api.page, 2);
    expect(api.pageSize, 20);
    expect(result.page, 2);
    expect(result.pageSize, 10);
    expect(result.totalCount, 25);
    expect(result.totalPages, 3);
    expect(result.items, hasLength(1));
    expect(result.items.first.articleId, 'a1');
    expect(result.items.first.title, '测试游戏');
    expect(result.items.first.imageUrl, 'https://example.com/a.jpg');
  });

  test('fetchRecommend degrades to empty result on failure', () async {
    final _FakeCatalogApi api = _FakeCatalogApi(recommend: const CatalogListEnvelopeDto(code: 500));
    final CatalogRepositoryImpl repository = CatalogRepositoryImpl(api);

    final GameListResult business = await repository.fetchRecommend(
      const RecommendQuery(),
      page: 3,
      pageSize: 12,
    );
    expect(business.items, isEmpty);
    expect(business.page, 3);
    expect(business.pageSize, 12);

    api.error = const AppFailure.network();
    final GameListResult network = await repository.fetchRecommend(const RecommendQuery());
    expect(network.items, isEmpty);
    expect(network.page, 1);
    expect(network.pageSize, 20);
  });

  test('fetchTopicArticles maps summaries and safely handles failures', () async {
    final _FakeCatalogApi api = _FakeCatalogApi(
      topicArticles: CatalogListEnvelopeDto(
        code: 0,
        data: <GameSummaryDto>[const GameSummaryDto(articleId: 't1', title: '专题文章')],
      ),
    );
    final CatalogRepositoryImpl repository = CatalogRepositoryImpl(api);

    final List<GameSummary> articles = await repository.fetchTopicArticles('  d加密  ', pageSize: 99);
    expect(api.topicKey, 'd加密');
    expect(api.pageSize, 20);
    expect(articles.single.title, '专题文章');

    expect(await repository.fetchTopicArticles('   '), isEmpty);
    api.error = const AppFailure.network();
    expect(await repository.fetchTopicArticles('d加密'), isEmpty);
  });
}
