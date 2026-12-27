import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:gxk_contracts/gxk_contracts.dart';
import 'package:gxk_module_home/src/presentation/state/home_providers.dart';

class _FakeGameRepository implements GameRepository {
  _FakeGameRepository({this.todayCount = 7, this.items = const <GameSummary>[]});

  int todayCount;
  List<GameSummary> items;
  GameListQuery? lastQuery;
  bool fail = false;

  @override
  Future<GameListResult> fetchGames(GameListQuery query) async {
    lastQuery = query;
    return GameListResult(items: items, page: query.page, pageSize: query.pageSize);
  }

  @override
  Future<GameDetail> fetchGameDetail(String articleId) async => throw UnimplementedError();

  @override
  Future<GameStats> fetchStats() async => GameStats(
    today: <HotGame>[HotGame(articleId: '1', title: '热门游戏', downloadCount: 12)],
  );

  @override
  Future<List<GameNote>> fetchNotes({int page = 1, int pageSize = 20, int? type}) async =>
      const <GameNote>[];

  @override
  Future<int> fetchTodayCount() async => fail ? throw StateError('offline') : todayCount;

  @override
  Future<List<GameSummary>> fetchRecentlyCached({int limit = 10}) async =>
      items.take(limit).toList();

  @override
  Future<void> clearCache() async {}
}

class _FakeDiscoveryRepository implements DiscoveryRepository {
  @override
  Future<List<BannerItem>> fetchBanners() async => const <BannerItem>[
    BannerItem(title: 'Banner A', imageUrl: '', articleId: '42'),
  ];

  @override
  Future<List<GameTopic>> fetchTopics() async => const <GameTopic>[];

  @override
  Future<List<GameSummary>> fetchTopicArticles(
    String topicKey, {
    int page = 1,
    int pageSize = 20,
  }) async => const <GameSummary>[];

  @override
  Future<GameListResult> fetchRecommend(
    RecommendQuery query, {
    int page = 1,
    int pageSize = 20,
  }) async => const GameListResult();

  @override
  Future<List<MusicSite>> fetchMusicSites() async => const <MusicSite>[];

  @override
  Future<List<FaqItem>> fetchFaqs() async => const <FaqItem>[];
}

class _FakeFeedbackRepository implements FeedbackRepository {
  final List<String> submitted = <String>[];
  bool fail = false;

  @override
  Future<void> submitFeedback(String content) async {
    if (fail) throw StateError('submit failed');
    submitted.add(content);
  }

  @override
  Future<List<FeedbackItem>> fetchFeedbacks() async => const <FeedbackItem>[
    FeedbackItem(id: '1', content: '求资源'),
  ];
}

class _FakeHomeNavigator implements HomeNavigator {
  final List<String> calls = <String>[];

  @override
  Future<void> toHome() async => calls.add('home');

  @override
  Future<void> toSearch({String? keyword}) async => calls.add('search:$keyword');

  @override
  Future<void> toDetail(String articleId) async => calls.add('detail:$articleId');

  @override
  Future<void> toGameBox() async => calls.add('gameBox');

  @override
  Future<void> toSupport() async => calls.add('support');
}

class _FakeGameNavigator implements GameNavigator {
  final List<String> calls = <String>[];

  @override
  Future<void> openGameList({String? keyword, String? categoryId}) async =>
      calls.add('list:$keyword');

  @override
  Future<void> openGameDetail(String articleId) async => calls.add('detail:$articleId');

  @override
  Future<void> openHotRank() async => calls.add('hot');

  @override
  Future<void> openSearch({String? keyword}) async => calls.add('search:$keyword');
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

class _FakeCommunityNavigator implements CommunityNavigator {
  final List<String> calls = <String>[];

  @override
  Future<void> openCommunity() async => calls.add('community');

  @override
  Future<void> openNotes() async => calls.add('notes');

  @override
  Future<void> openFaq() async => calls.add('faq');

  @override
  Future<void> openAbout() async => calls.add('about');
}

void main() {
  setUp(() async {
    await GetIt.I.reset();
  });

  tearDown(() async {
    await GetIt.I.reset();
  });

  test('missing contracts degrade to empty data and no-op navigation', () async {
    final ProviderContainer container = ProviderContainer();
    addTearDown(container.dispose);

    expect(resolveContract<GameRepository>(), isNull);
    expect(container.read(gameRepositoryProvider), isNull);
    expect(container.read(authRepositoryProvider), isNull);
    expect(container.read(homeNavigatorProvider), isNull);
    expect(container.read(discoveryRepositoryProvider), isNull);
    expect(container.read(feedbackRepositoryProvider), isNull);
    expect(await container.read(homeTodayCountProvider.future), 0);
    expect(await container.read(homeStatsProvider.future), const GameStats());
    expect(await container.read(homeFeedProvider.future), isEmpty);
    expect(await container.read(homeRecentProvider.future), isEmpty);
    expect(await container.read(homeBannersProvider.future), defaultHomeBanners);
    expect(await container.read(homeFeedbacksProvider.future), isEmpty);
    final ProviderSubscription<AsyncValue<AuthSession?>> sessionSub = container.listen(
      homeSessionProvider,
      (_, __) {},
    );
    addTearDown(sessionSub.close);
    expect(await container.read(homeSessionProvider.future), isNull);

    final HomeNavigationActions actions = container.read(homeNavigationActionsProvider);
    for (final HomeQuickEntry entry in HomeQuickEntry.values) {
      await actions.openQuickEntry(entry);
    }
    await actions.openGameDetail('1');
    await actions.openSearch(keyword: 'test');
    expect(await container.read(homeFeedbackControllerProvider.notifier).submit('建议'), isFalse);
  });

  test('registered contracts supply today count, feed, banners and feedbacks', () async {
    final _FakeGameRepository games = _FakeGameRepository(
      todayCount: 42,
      items: <GameSummary>[const GameSummary(articleId: '8', title: '新游')],
    );
    final _FakeFeedbackRepository feedbacks = _FakeFeedbackRepository();
    final ProviderContainer container = ProviderContainer(
      overrides: [
        gameRepositoryProvider.overrideWithValue(games),
        discoveryRepositoryProvider.overrideWithValue(_FakeDiscoveryRepository()),
        feedbackRepositoryProvider.overrideWithValue(feedbacks),
      ],
    );
    addTearDown(container.dispose);

    expect(await container.read(homeTodayCountProvider.future), 42);
    expect(await container.read(homeFeedProvider.future), hasLength(1));
    expect(games.lastQuery?.page, 1);
    expect(games.lastQuery?.pageSize, 20);
    expect(await container.read(homeRecentProvider.future), hasLength(1));
    expect(
      await container.read(homeStatsProvider.future).then((GameStats s) => s.today),
      hasLength(1),
    );
    expect((await container.read(homeBannersProvider.future)).single.articleId, '42');
    expect((await container.read(homeFeedbacksProvider.future)).single.content, '求资源');

    expect(
      await container.read(homeFeedbackControllerProvider.notifier).submit('  add a game  '),
      isTrue,
    );
    expect(feedbacks.submitted, <String>['add a game']);
    expect(container.read(homeFeedbackControllerProvider).submitting, isFalse);

    games.fail = true;
    container.invalidate(homeTodayCountProvider);
    expect(await container.read(homeTodayCountProvider.future), 0);

    feedbacks.fail = true;
    expect(await container.read(homeFeedbackControllerProvider.notifier).submit('oops'), isFalse);
    expect(container.read(homeFeedbackControllerProvider).errorMessage, isNotNull);
  });

  test('quick entries and detail dispatch through the proper navigator contracts', () async {
    final _FakeHomeNavigator home = _FakeHomeNavigator();
    final _FakeGameNavigator game = _FakeGameNavigator();
    final _FakeDiscoveryNavigator discovery = _FakeDiscoveryNavigator();
    final _FakeCommunityNavigator community = _FakeCommunityNavigator();
    final ProviderContainer container = ProviderContainer(
      overrides: [
        homeNavigatorProvider.overrideWithValue(home),
        gameNavigatorProvider.overrideWithValue(game),
        discoveryNavigatorProvider.overrideWithValue(discovery),
        communityNavigatorProvider.overrideWithValue(community),
      ],
    );
    addTearDown(container.dispose);

    final HomeNavigationActions actions = container.read(homeNavigationActionsProvider);
    await actions.openQuickEntry(HomeQuickEntry.todayUpdates);
    await actions.openQuickEntry(HomeQuickEntry.mobileGames);
    await actions.openQuickEntry(HomeQuickEntry.softwareGames);
    await actions.openQuickEntry(HomeQuickEntry.topics);
    await actions.openQuickEntry(HomeQuickEntry.faq);
    await actions.openQuickEntry(HomeQuickEntry.gameBox);
    await actions.openQuickEntry(HomeQuickEntry.support);
    await actions.openGameDetail('99');
    await actions.openSearch(keyword: '悟空');

    expect(game.calls, contains('list:null'));
    expect(
      home.calls,
      containsAll(<String>[
        'search:手机游戏',
        'search:软件',
        'gameBox',
        'support',
        'detail:99',
        'search:悟空',
      ]),
    );
    expect(discovery.calls, <String>['topics']);
    expect(community.calls, <String>['faq']);
  });

  test('resolveContract reads registered GetIt instances', () async {
    final _FakeFeedbackRepository feedbacks = _FakeFeedbackRepository();
    GetIt.I.registerSingleton<FeedbackRepository>(feedbacks);
    final ProviderContainer container = ProviderContainer();
    addTearDown(container.dispose);

    expect(resolveContract<FeedbackRepository>(), same(feedbacks));
    expect(container.read(feedbackRepositoryProvider), same(feedbacks));
    expect(await container.read(homeFeedbacksProvider.future), hasLength(1));
  });
}
