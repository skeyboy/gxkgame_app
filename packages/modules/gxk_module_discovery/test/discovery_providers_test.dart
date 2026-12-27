import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:gxk_contracts/gxk_contracts.dart';
import 'package:gxk_module_discovery/src/data/discovery_static_data.dart';
import 'package:gxk_module_discovery/src/presentation/state/discovery_providers.dart';

class _FakeDiscoveryRepository implements DiscoveryRepository {
  _FakeDiscoveryRepository({this.fail = false});

  final bool fail;
  RecommendQuery? lastQuery;
  int? lastPage;
  String? lastTopicKey;

  @override
  Future<List<GameTopic>> fetchTopics() async => fail
      ? throw StateError('offline')
      : const <GameTopic>[GameTopic(topicKey: 'd加密', topicName: 'D加密-虚拟机', articleCount: 151)];

  @override
  Future<List<GameSummary>> fetchTopicArticles(
    String topicKey, {
    int page = 1,
    int pageSize = 20,
  }) async {
    lastTopicKey = topicKey;
    if (fail) throw StateError('offline');
    return <GameSummary>[GameSummary(articleId: 'topic-$topicKey-$page', title: '文章 $page')];
  }

  @override
  Future<GameListResult> fetchRecommend(
    RecommendQuery query, {
    int page = 1,
    int pageSize = 20,
  }) async {
    lastQuery = query;
    lastPage = page;
    if (fail) throw StateError('offline');
    return GameListResult(
      items: <GameSummary>[GameSummary(articleId: 'rec-$page', title: '推荐')],
      page: page,
      pageSize: pageSize,
    );
  }

  @override
  Future<List<MusicSite>> fetchMusicSites() async => DiscoveryStaticData.musicSites;

  @override
  Future<List<FaqItem>> fetchFaqs() async => DiscoveryStaticData.faqs;

  @override
  Future<List<BannerItem>> fetchBanners() async => DiscoveryStaticData.banners;
}

class _FakeGameRepository implements GameRepository {
  @override
  Future<GameStats> fetchStats() async => const GameStats(
    today: <HotGame>[HotGame(articleId: '99', title: '今日第一', downloadCount: 10)],
  );

  @override
  Future<GameListResult> fetchGames(GameListQuery query) => throw UnimplementedError();

  @override
  Future<GameDetail> fetchGameDetail(String articleId) => throw UnimplementedError();

  @override
  Future<List<GameNote>> fetchNotes({int page = 1, int pageSize = 20, int? type}) =>
      throw UnimplementedError();

  @override
  Future<int> fetchTodayCount() => throw UnimplementedError();

  @override
  Future<List<GameSummary>> fetchRecentlyCached({int limit = 10}) => throw UnimplementedError();

  @override
  Future<void> clearCache() => throw UnimplementedError();
}

class _FakeDiscoveryNavigator implements DiscoveryNavigator {
  final List<String> calls = <String>[];

  @override
  Future<void> openDiscover() async => calls.add('discover');

  @override
  Future<void> openRank() async => calls.add('rank');

  @override
  Future<void> openRecommend() async => calls.add('recommend');

  @override
  Future<void> openTopics() async => calls.add('topics');

  @override
  Future<void> openTopic(String topicKey) async => calls.add('topic:$topicKey');

  @override
  Future<void> openMusic() async => calls.add('music');

  @override
  Future<void> openGame(String articleId) async => calls.add('game:$articleId');
}

class _FakeGameNavigator implements GameNavigator {
  final List<String> calls = <String>[];

  @override
  Future<void> openGameList({String? keyword, String? categoryId}) => throw UnimplementedError();

  @override
  Future<void> openGameDetail(String articleId) async => calls.add('detail:$articleId');

  @override
  Future<void> openHotRank() => throw UnimplementedError();

  @override
  Future<void> openSearch({String? keyword}) => throw UnimplementedError();
}

void main() {
  setUp(() async => GetIt.I.reset());
  tearDown(() async => GetIt.I.reset());

  test('missing contracts degrade safely to empty data and no-op navigation', () async {
    final ProviderContainer container = ProviderContainer();
    addTearDown(container.dispose);

    expect(container.read(discoveryRepositoryProvider), isNull);
    expect(container.read(discoveryGameRepositoryProvider), isNull);
    expect(container.read(discoveryNavigatorProvider), isNull);
    expect(await container.read(discoveryStatsProvider.future), const GameStats());
    expect(await container.read(discoveryTopicsProvider.future), isEmpty);
    expect(
      await container.read(discoveryTopicArticlesProvider((topicKey: 'd加密', page: 1)).future),
      isEmpty,
    );
    expect(
      await container.read(
        discoveryRecommendProvider((query: const RecommendQuery(), page: 1)).future,
      ),
      const GameListResult(page: 1, pageSize: 20),
    );
    expect(await container.read(discoveryMusicSitesProvider.future), isEmpty);
    expect(await container.read(discoveryFaqsProvider.future), isEmpty);
    expect(await container.read(discoveryBannersProvider.future), isEmpty);

    final DiscoveryNavigationActions actions = container.read(discoveryNavigationActionsProvider);
    await actions.openRank();
    await actions.openRecommend();
    await actions.openTopics();
    await actions.openTopic('key');
    await actions.openMusic();
    await actions.openGame('1');
  });

  test(
    'registered contracts supply ranked data, topics, recommendations and static assets',
    () async {
      final _FakeDiscoveryRepository repo = _FakeDiscoveryRepository();
      final ProviderContainer container = ProviderContainer(
        overrides: [
          discoveryRepositoryProvider.overrideWithValue(repo),
          discoveryGameRepositoryProvider.overrideWithValue(_FakeGameRepository()),
        ],
      );
      addTearDown(container.dispose);

      expect((await container.read(discoveryStatsProvider.future)).today, hasLength(1));
      expect((await container.read(discoveryTopicsProvider.future)).single.topicKey, 'd加密');
      expect(
        (await container.read(
          discoveryTopicArticlesProvider((topicKey: 'd加密', page: 2)).future,
        )).single.articleId,
        'topic-d加密-2',
      );
      expect(repo.lastTopicKey, 'd加密');
      expect(
        await container.read(discoveryMusicSitesProvider.future),
        DiscoveryStaticData.musicSites,
      );
      expect(await container.read(discoveryFaqsProvider.future), DiscoveryStaticData.faqs);
      expect(await container.read(discoveryBannersProvider.future), DiscoveryStaticData.banners);
    },
  );

  test('recommend filter builds query from multi-select genres and single-choice mood', () async {
    final _FakeDiscoveryRepository repo = _FakeDiscoveryRepository();
    final ProviderContainer container = ProviderContainer(
      overrides: [discoveryRepositoryProvider.overrideWithValue(repo)],
    );
    addTearDown(container.dispose);

    final RecommendFilterController controller = container.read(recommendFilterProvider.notifier);
    expect(container.read(recommendFilterProvider).query, isNull);

    controller.toggleType('动作冒险');
    controller.toggleType('策略游戏');
    controller.toggleType('动作冒险');
    controller.selectMood('烧脑策略');
    expect(container.read(recommendFilterProvider).types, <String>['策略游戏']);
    expect(controller.state.query, isNull);

    controller.generate();
    final RecommendFilterState first = container.read(recommendFilterProvider);
    expect(first.query, const RecommendQuery(types: <String>['策略游戏'], mood: '烧脑策略'));
    expect(first.page, 1);
    expect(
      (await container.read(
        discoveryRecommendProvider((query: first.query!, page: first.page)).future,
      )).items.single.articleId,
      'rec-1',
    );

    controller.nextBatch();
    final RecommendFilterState second = container.read(recommendFilterProvider);
    expect(second.page, 2);
    expect(second.query, first.query);
    expect(
      (await container.read(
        discoveryRecommendProvider((query: second.query!, page: second.page)).future,
      )).items.single.articleId,
      'rec-2',
    );

    controller.selectMood('烧脑策略');
    expect(container.read(recommendFilterProvider).mood, isNull);
    controller.reset();
    expect(container.read(recommendFilterProvider).generated, isFalse);
  });

  test('navigation actions dispatch via discovery and game contracts', () async {
    final _FakeDiscoveryNavigator discovery = _FakeDiscoveryNavigator();
    final _FakeGameNavigator game = _FakeGameNavigator();
    final ProviderContainer container = ProviderContainer(
      overrides: [
        discoveryNavigatorProvider.overrideWithValue(discovery),
        discoveryGameNavigatorProvider.overrideWithValue(game),
      ],
    );
    addTearDown(container.dispose);

    final DiscoveryNavigationActions actions = container.read(discoveryNavigationActionsProvider);
    await actions.openRank();
    await actions.openRecommend();
    await actions.openTopics();
    await actions.openTopic('生化系列');
    await actions.openMusic();
    await actions.openGame('42');

    expect(discovery.calls, <String>[
      'rank',
      'recommend',
      'topics',
      'topic:生化系列',
      'music',
      'game:42',
    ]);
    expect(game.calls, isEmpty);
  });

  test('resolveContract reads registered GetIt instances', () async {
    final _FakeDiscoveryRepository repo = _FakeDiscoveryRepository(fail: true);
    GetIt.I.registerSingleton<DiscoveryRepository>(repo);
    final ProviderContainer container = ProviderContainer();
    addTearDown(container.dispose);

    expect(container.read(discoveryRepositoryProvider), same(repo));
    expect(await container.read(discoveryTopicsProvider.future), isEmpty);
    expect(await container.read(discoveryFaqsProvider.future), DiscoveryStaticData.faqs);
  });
}
