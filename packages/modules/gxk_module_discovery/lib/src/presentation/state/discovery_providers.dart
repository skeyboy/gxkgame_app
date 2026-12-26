import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:get_it/get_it.dart';
import 'package:gxk_contracts/gxk_contracts.dart';

/// Resolves a cross-module contract from GetIt, degrading to `null` when the
/// owning module has not been registered yet.
T? resolveContract<T extends Object>() => GetIt.I.isRegistered<T>() ? GetIt.I<T>() : null;

// Contract -> DI lookups. Discovery only depends on contracts, never on other
// feature modules.
final Provider<DiscoveryRepository?> discoveryRepositoryProvider = Provider<DiscoveryRepository?>(
  (Ref ref) => resolveContract<DiscoveryRepository>(),
);

final Provider<GameRepository?> discoveryGameRepositoryProvider = Provider<GameRepository?>(
  (Ref ref) => resolveContract<GameRepository>(),
);

final Provider<GameNavigator?> discoveryGameNavigatorProvider = Provider<GameNavigator?>(
  (Ref ref) => resolveContract<GameNavigator>(),
);

final Provider<DiscoveryNavigator?> discoveryNavigatorProvider = Provider<DiscoveryNavigator?>(
  (Ref ref) => resolveContract<DiscoveryNavigator>(),
);

/// Today / yesterday / last-month download ranks (`GET /game/sta`).
final FutureProvider<GameStats> discoveryStatsProvider = FutureProvider.autoDispose<GameStats>((
  Ref ref,
) async {
  final GameRepository? repository = ref.watch(discoveryGameRepositoryProvider);
  if (repository == null) return const GameStats();
  try {
    return await repository.fetchStats();
  } catch (_) {
    return const GameStats();
  }
});

/// Curated topics (`GET /Game/topicList`).
final FutureProvider<List<GameTopic>> discoveryTopicsProvider =
    FutureProvider.autoDispose<List<GameTopic>>((Ref ref) async {
      final DiscoveryRepository? repository = ref.watch(discoveryRepositoryProvider);
      if (repository == null) return const <GameTopic>[];
      try {
        return await repository.fetchTopics();
      } catch (_) {
        return const <GameTopic>[];
      }
    });

/// Paginated articles of a single topic (`GET /Game/topicArticleList`).
final discoveryTopicArticlesProvider = FutureProvider.autoDispose
    .family<List<GameSummary>, ({String topicKey, int page})>((
      Ref ref,
      ({String topicKey, int page}) key,
    ) async {
      if (key.topicKey.trim().isEmpty) return const <GameSummary>[];
      final DiscoveryRepository? repository = ref.watch(discoveryRepositoryProvider);
      if (repository == null) return const <GameSummary>[];
      try {
        return await repository.fetchTopicArticles(
          key.topicKey.trim(),
          page: key.page < 1 ? 1 : key.page,
          pageSize: 20,
        );
      } catch (_) {
        return const <GameSummary>[];
      }
    });

/// One batch of `GET /Game/recommend` results.
final discoveryRecommendProvider = FutureProvider.autoDispose
    .family<GameListResult, ({RecommendQuery query, int page})>((
      Ref ref,
      ({RecommendQuery query, int page}) key,
    ) async {
      final DiscoveryRepository? repository = ref.watch(discoveryRepositoryProvider);
      final int safePage = key.page < 1 ? 1 : key.page;
      if (repository == null) return GameListResult(page: safePage, pageSize: 20);
      try {
        return await repository.fetchRecommend(key.query, page: safePage, pageSize: 20);
      } catch (_) {
        return GameListResult(page: safePage, pageSize: 20);
      }
    });

/// Static music navigation sites.
final FutureProvider<List<MusicSite>> discoveryMusicSitesProvider =
    FutureProvider.autoDispose<List<MusicSite>>((Ref ref) async {
      final DiscoveryRepository? repository = ref.watch(discoveryRepositoryProvider);
      if (repository == null) return const <MusicSite>[];
      try {
        return await repository.fetchMusicSites();
      } catch (_) {
        return const <MusicSite>[];
      }
    });

/// Static FAQ entries (exposed for discovery / cross-module reuse).
final FutureProvider<List<FaqItem>> discoveryFaqsProvider =
    FutureProvider.autoDispose<List<FaqItem>>((Ref ref) async {
      final DiscoveryRepository? repository = ref.watch(discoveryRepositoryProvider);
      if (repository == null) return const <FaqItem>[];
      try {
        return await repository.fetchFaqs();
      } catch (_) {
        return const <FaqItem>[];
      }
    });

/// Static banners (also consumed by the home module).
final FutureProvider<List<BannerItem>> discoveryBannersProvider =
    FutureProvider.autoDispose<List<BannerItem>>((Ref ref) async {
      final DiscoveryRepository? repository = ref.watch(discoveryRepositoryProvider);
      if (repository == null) return const <BannerItem>[];
      try {
        return await repository.fetchBanners();
      } catch (_) {
        return const <BannerItem>[];
      }
    });

/// UI state of the recommendation filter panel.
class RecommendFilterState {
  const RecommendFilterState({
    this.types = const <String>[],
    this.mood,
    this.batch = 0,
    this.generated = false,
  });

  final List<String> types;
  final String? mood;
  final int batch;
  final bool generated;

  /// `null` until the user explicitly generates a recommendation batch.
  RecommendQuery? get query =>
      generated ? RecommendQuery(types: List<String>.unmodifiable(types), mood: mood) : null;

  /// Rotates through the first 4 pages so "换一批" can vary the result set
  /// without relying on server-side randomness.
  int get page => batch < 1 ? 1 : ((batch - 1) % 4) + 1;

  RecommendFilterState copyWith({
    List<String>? types,
    String? mood,
    bool clearMood = false,
    int? batch,
    bool? generated,
  }) => RecommendFilterState(
    types: types ?? this.types,
    mood: clearMood ? null : (mood ?? this.mood),
    batch: batch ?? this.batch,
    generated: generated ?? this.generated,
  );
}

/// Manages multi-select genres and single-choice mood for recommendations.
class RecommendFilterController extends Notifier<RecommendFilterState> {
  @override
  RecommendFilterState build() => const RecommendFilterState();

  void toggleType(String type) {
    final List<String> next = List<String>.from(state.types);
    if (next.contains(type)) {
      next.remove(type);
    } else {
      next.add(type);
    }
    state = state.copyWith(types: next);
  }

  void selectMood(String mood) {
    state = state.mood == mood ? state.copyWith(clearMood: true) : state.copyWith(mood: mood);
  }

  void generate() => state = state.copyWith(batch: 1, generated: true);

  void nextBatch() => state = state.copyWith(batch: state.batch + 1, generated: true);

  void reset() => state = const RecommendFilterState();
}

final NotifierProvider<RecommendFilterController, RecommendFilterState> recommendFilterProvider =
    NotifierProvider<RecommendFilterController, RecommendFilterState>(
      RecommendFilterController.new,
    );

/// Selected section of the `/discover` shell.
class DiscoverShellTabController extends Notifier<int> {
  @override
  int build() => 0;

  void select(int index) => state = index < 0 || index > 3 ? 0 : index;
}

final NotifierProvider<DiscoverShellTabController, int> discoverShellTabProvider =
    NotifierProvider<DiscoverShellTabController, int>(DiscoverShellTabController.new);

/// Dispatches discovery navigation through injected contracts only; every
/// call is a safe no-op when the owning contract is not registered in GetIt.
class DiscoveryNavigationActions {
  DiscoveryNavigationActions({required this.discovery, required this.game});

  final DiscoveryNavigator? discovery;
  final GameNavigator? game;

  Future<void> openRank() => discovery?.openRank() ?? Future<void>.value();

  Future<void> openRecommend() => discovery?.openRecommend() ?? Future<void>.value();

  Future<void> openTopics() => discovery?.openTopics() ?? Future<void>.value();

  Future<void> openTopic(String topicKey) => discovery?.openTopic(topicKey) ?? Future<void>.value();

  Future<void> openMusic() => discovery?.openMusic() ?? Future<void>.value();

  Future<void> openGame(String articleId) =>
      discovery?.openGame(articleId) ?? game?.openGameDetail(articleId) ?? Future<void>.value();
}

final Provider<DiscoveryNavigationActions> discoveryNavigationActionsProvider =
    Provider<DiscoveryNavigationActions>(
      (Ref ref) => DiscoveryNavigationActions(
        discovery: ref.watch(discoveryNavigatorProvider),
        game: ref.watch(discoveryGameNavigatorProvider),
      ),
    );
