import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gxk_contracts/gxk_contracts.dart';
import 'package:gxk_module_game/src/presentation/state/game_providers.dart';

class _FakeGameRepository implements GameRepository {
  _FakeGameRepository({this.result = const GameListResult()});

  GameListResult result;
  GameListQuery? lastQuery;

  @override
  Future<GameListResult> fetchGames(GameListQuery query) async {
    lastQuery = query;
    return result;
  }

  @override
  Future<GameDetail> fetchGameDetail(String articleId) async => throw UnimplementedError();

  @override
  Future<GameStats> fetchStats() async => throw UnimplementedError();

  @override
  Future<List<GameNote>> fetchNotes({int page = 1, int pageSize = 20, int? type}) async =>
      throw UnimplementedError();

  @override
  Future<int> fetchTodayCount() async => throw UnimplementedError();

  @override
  Future<List<GameSummary>> fetchRecentlyCached({int limit = 10}) async => const <GameSummary>[];

  @override
  Future<void> clearCache() async {}
}

class _FakeCatalogRepository implements CatalogRepository {
  _FakeCatalogRepository({this.categories = const <GameCategory>[]});

  List<GameCategory> categories;
  Object? error;

  @override
  Future<List<GameCategory>> fetchCategories() async {
    if (error != null) throw error!;
    return categories;
  }

  @override
  Future<GameListResult> fetchRecommend(
    RecommendQuery query, {
    int page = 1,
    int pageSize = 20,
  }) async => const GameListResult();

  @override
  Future<List<GameSummary>> fetchTopicArticles(
    String topicKey, {
    int page = 1,
    int pageSize = 20,
  }) async => const <GameSummary>[];
}

void main() {
  test('gameSearchProvider skips empty keyword and forwards normalized query', () async {
    final _FakeGameRepository games = _FakeGameRepository(
      result: GameListResult(
        items: <GameSummary>[const GameSummary(articleId: '9', title: '黑神话：悟空')],
        page: 1,
        pageSize: 20,
        totalCount: 1,
        totalPages: 1,
      ),
    );
    final ProviderContainer container = ProviderContainer(
      overrides: [gameRepositoryProvider.overrideWithValue(games)],
    );
    addTearDown(container.dispose);

    final GameListResult empty = await container.read(
      gameSearchProvider(const GameListQuery(keyword: '  ')).future,
    );
    expect(empty.items, isEmpty);
    expect(games.lastQuery, isNull);

    final GameListResult found = await container.read(
      gameSearchProvider(const GameListQuery(keyword: '  黑神话 ', pageSize: 50)).future,
    );
    expect(found.items.single.title, '黑神话：悟空');
    expect(games.lastQuery?.keyword, '黑神话');
    expect(games.lastQuery?.pageSize, GameListQuery.maxPageSize);
  });

  test('gameCategoriesProvider returns categories and degrades on error', () async {
    final _FakeCatalogRepository catalog = _FakeCatalogRepository(
      categories: const <GameCategory>[GameCategory(categoryId: '2', name: '动作冒险', count: 42)],
    );
    final ProviderContainer container = ProviderContainer(
      overrides: [catalogRepositoryProvider.overrideWithValue(catalog)],
    );
    addTearDown(container.dispose);

    expect(await container.read(gameCategoriesProvider.future), hasLength(1));
    catalog.error = StateError('catalog offline');
    container.invalidate(gameCategoriesProvider);
    expect(await container.read(gameCategoriesProvider.future), isEmpty);
  });
}
