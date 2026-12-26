import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:get_it/get_it.dart';
import 'package:gxk_contracts/gxk_contracts.dart';
import 'package:gxk_core/gxk_core.dart';

/// Resolves a cross-module contract from GetIt, degrading to `null` when the
/// owning module has not been registered yet.
T? resolveContract<T extends Object>() => GetIt.I.isRegistered<T>() ? GetIt.I<T>() : null;

// Contract -> DI lookups. Home never imports other feature modules; it only
// knows the interfaces declared in gxk_contracts.
final Provider<GameRepository?> gameRepositoryProvider = Provider<GameRepository?>(
  (Ref ref) => resolveContract<GameRepository>(),
);

final Provider<AuthRepository?> authRepositoryProvider = Provider<AuthRepository?>(
  (Ref ref) => resolveContract<AuthRepository>(),
);

final Provider<GameNavigator?> gameNavigatorProvider = Provider<GameNavigator?>(
  (Ref ref) => resolveContract<GameNavigator>(),
);

final Provider<AuthNavigator?> authNavigatorProvider = Provider<AuthNavigator?>(
  (Ref ref) => resolveContract<AuthNavigator>(),
);

final Provider<HomeNavigator?> homeNavigatorProvider = Provider<HomeNavigator?>(
  (Ref ref) => resolveContract<HomeNavigator>(),
);

final Provider<DiscoveryNavigator?> discoveryNavigatorProvider = Provider<DiscoveryNavigator?>(
  (Ref ref) => resolveContract<DiscoveryNavigator>(),
);

final Provider<CommunityNavigator?> communityNavigatorProvider = Provider<CommunityNavigator?>(
  (Ref ref) => resolveContract<CommunityNavigator>(),
);

final Provider<DiscoveryRepository?> discoveryRepositoryProvider = Provider<DiscoveryRepository?>(
  (Ref ref) => resolveContract<DiscoveryRepository>(),
);

final Provider<FeedbackRepository?> feedbackRepositoryProvider = Provider<FeedbackRepository?>(
  (Ref ref) => resolveContract<FeedbackRepository>(),
);

/// Today's whole-site update counter (`GET /game/todayCount`).
final FutureProvider<int> homeTodayCountProvider = FutureProvider.autoDispose<int>((Ref ref) async {
  final GameRepository? repository = ref.watch(gameRepositoryProvider);
  if (repository == null) return 0;
  try {
    return await repository.fetchTodayCount();
  } catch (_) {
    return 0;
  }
});

/// Today / yesterday / last-month hot ranks (`GET /game/sta`).
final FutureProvider<GameStats> homeStatsProvider = FutureProvider.autoDispose<GameStats>((
  Ref ref,
) async {
  final GameRepository? repository = ref.watch(gameRepositoryProvider);
  if (repository == null) return const GameStats();
  try {
    return await repository.fetchStats();
  } catch (_) {
    return const GameStats();
  }
});

/// Latest game stream (`GET /game/list`, page 1).
final FutureProvider<List<GameSummary>> homeFeedProvider =
    FutureProvider.autoDispose<List<GameSummary>>((Ref ref) async {
      final GameRepository? repository = ref.watch(gameRepositoryProvider);
      if (repository == null) return const <GameSummary>[];
      try {
        final GameListResult result = await repository.fetchGames(
          const GameListQuery(page: 1, pageSize: 20),
        );
        return result.items;
      } catch (_) {
        return const <GameSummary>[];
      }
    });

/// Locally cached games, used as the offline-friendly recent list.
final FutureProvider<List<GameSummary>> homeRecentProvider =
    FutureProvider.autoDispose<List<GameSummary>>((Ref ref) async {
      final GameRepository? repository = ref.watch(gameRepositoryProvider);
      if (repository == null) return const <GameSummary>[];
      try {
        return await repository.fetchRecentlyCached(limit: 6);
      } catch (_) {
        return const <GameSummary>[];
      }
    });

/// Static fallback banners when `DiscoveryRepository` is not registered yet.
final List<BannerItem> defaultHomeBanners = <BannerItem>[
  const BannerItem(title: '', imageUrl: ''),
  const BannerItem(title: '', imageUrl: ''),
  const BannerItem(title: '', imageUrl: ''),
];

/// Home / discovery carousel banners.
final FutureProvider<List<BannerItem>> homeBannersProvider =
    FutureProvider.autoDispose<List<BannerItem>>((Ref ref) async {
      final DiscoveryRepository? repository = ref.watch(discoveryRepositoryProvider);
      if (repository == null) return defaultHomeBanners;
      try {
        final List<BannerItem> banners = await repository.fetchBanners();
        return banners.isEmpty ? defaultHomeBanners : banners;
      } catch (_) {
        return defaultHomeBanners;
      }
    });

/// User feedback / suggestion barrage entries.
final FutureProvider<List<FeedbackItem>> homeFeedbacksProvider =
    FutureProvider.autoDispose<List<FeedbackItem>>((Ref ref) async {
      final FeedbackRepository? repository = ref.watch(feedbackRepositoryProvider);
      if (repository == null) return const <FeedbackItem>[];
      try {
        return await repository.fetchFeedbacks();
      } catch (_) {
        return const <FeedbackItem>[];
      }
    });

/// UI state of the feedback submission form.
class HomeFeedbackState {
  const HomeFeedbackState({this.submitting = false, this.errorMessage});

  final bool submitting;
  final String? errorMessage;

  HomeFeedbackState copyWith({bool? submitting, String? errorMessage}) =>
      HomeFeedbackState(submitting: submitting ?? this.submitting, errorMessage: errorMessage);
}

/// Submits user feedback through `FeedbackRepository`, degrading to a no-op
/// when the contract is absent or the content is empty.
class HomeFeedbackController extends Notifier<HomeFeedbackState> {
  @override
  HomeFeedbackState build() => const HomeFeedbackState();

  Future<bool> submit(String rawContent) async {
    final String content = rawContent.trim();
    final FeedbackRepository? repository = ref.read(feedbackRepositoryProvider);
    if (content.isEmpty || repository == null) return false;

    state = const HomeFeedbackState(submitting: true);
    try {
      await repository.submitFeedback(content);
      state = const HomeFeedbackState();
      ref.invalidate(homeFeedbacksProvider);
      return true;
    } catch (error) {
      state = HomeFeedbackState(
        errorMessage: error is AppFailure ? error.message : error.toString(),
      );
      return false;
    }
  }
}

final NotifierProvider<HomeFeedbackController, HomeFeedbackState> homeFeedbackControllerProvider =
    NotifierProvider<HomeFeedbackController, HomeFeedbackState>(HomeFeedbackController.new);

/// Quick entries displayed on the home page.
enum HomeQuickEntry { todayUpdates, mobileGames, softwareGames, topics, faq, gameBox, support }

/// Dispatches home navigation through the injected navigator contracts.
///
/// Every call is a safe no-op when the owning module's contract is not
/// registered in GetIt.
class HomeNavigationActions {
  HomeNavigationActions({
    required this.home,
    required this.game,
    required this.discovery,
    required this.community,
  });

  final HomeNavigator? home;
  final GameNavigator? game;
  final DiscoveryNavigator? discovery;
  final CommunityNavigator? community;

  Future<void> openQuickEntry(HomeQuickEntry entry) async {
    switch (entry) {
      case HomeQuickEntry.todayUpdates:
        await (game?.openGameList() ?? home?.toSearch());
      case HomeQuickEntry.mobileGames:
        await _openSearchOrList('手机游戏');
      case HomeQuickEntry.softwareGames:
        await _openSearchOrList('软件');
      case HomeQuickEntry.topics:
        await discovery?.openTopics();
      case HomeQuickEntry.faq:
        await community?.openFaq();
      case HomeQuickEntry.gameBox:
        await home?.toGameBox();
      case HomeQuickEntry.support:
        await home?.toSupport();
    }
  }

  Future<void> openGameDetail(String articleId) async {
    await (home?.toDetail(articleId) ?? game?.openGameDetail(articleId));
  }

  Future<void> openSearch({String? keyword}) async {
    await (home?.toSearch(keyword: keyword) ?? game?.openSearch(keyword: keyword));
  }

  Future<void> _openSearchOrList(String keyword) async {
    await (home?.toSearch(keyword: keyword) ?? game?.openGameList(keyword: keyword));
  }
}

final Provider<HomeNavigationActions> homeNavigationActionsProvider =
    Provider<HomeNavigationActions>(
      (Ref ref) => HomeNavigationActions(
        home: ref.watch(homeNavigatorProvider),
        game: ref.watch(gameNavigatorProvider),
        discovery: ref.watch(discoveryNavigatorProvider),
        community: ref.watch(communityNavigatorProvider),
      ),
    );

/// Current auth session (emits immediately, then on login/logout).
final homeSessionProvider = StreamProvider.autoDispose<AuthSession?>(
  (Ref ref) =>
      ref.watch(authRepositoryProvider)?.watchSession() ?? Stream<AuthSession?>.value(null),
);
