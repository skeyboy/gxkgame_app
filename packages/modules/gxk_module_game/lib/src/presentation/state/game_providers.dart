import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:get_it/get_it.dart';
import 'package:gxk_contracts/gxk_contracts.dart';
import 'package:gxk_module_game/src/data/catalog_repository_impl.dart';
import 'package:gxk_network/gxk_network.dart';

/// Resolves the contract implementation registered by this module (or a test
/// override) from the shared GetIt container.
final Provider<GameRepository> gameRepositoryProvider = Provider<GameRepository>(
  (Ref ref) => GetIt.I<GameRepository>(),
);

/// Catalog contract for categories / recommendations / topic articles.
///
/// Falls back to constructing the module-local implementation when DI has not
/// registered the contract yet (e.g. partial integration).
final Provider<CatalogRepository> catalogRepositoryProvider = Provider<CatalogRepository>(
  (Ref ref) => GetIt.I.isRegistered<CatalogRepository>()
      ? GetIt.I<CatalogRepository>()
      : CatalogRepositoryImpl(GetIt.I<CatalogApi>()),
);

/// Games list for a given [GameListQuery]; auto-disposed when the page leaves.
final gameListProvider = FutureProvider.autoDispose.family<GameListResult, GameListQuery>(
  (Ref ref, GameListQuery query) => ref.watch(gameRepositoryProvider).fetchGames(query),
);

/// Keyword search results. An empty keyword never hits the network.
final gameSearchProvider = FutureProvider.autoDispose.family<GameListResult, GameListQuery>((
  Ref ref,
  GameListQuery query,
) async {
  final String? keyword = blankToNull(query.keyword);
  if (keyword == null) return const GameListResult();
  return ref
      .watch(gameRepositoryProvider)
      .fetchGames(query.normalized().copyWith(keyword: keyword));
});

/// Game categories for the library filter bar; empty on any failure.
final gameCategoriesProvider = FutureProvider.autoDispose<List<GameCategory>>((Ref ref) async {
  try {
    return await ref.watch(catalogRepositoryProvider).fetchCategories();
  } catch (_) {
    return const <GameCategory>[];
  }
});

/// Game detail for an article id.
final gameDetailProvider = FutureProvider.autoDispose.family<GameDetail, String>(
  (Ref ref, String articleId) => ref.watch(gameRepositoryProvider).fetchGameDetail(articleId),
);

/// Today / yesterday / last-month download ranks.
final gameStatsProvider = FutureProvider.autoDispose<GameStats>(
  (Ref ref) => ref.watch(gameRepositoryProvider).fetchStats(),
);

/// Locally cached games, most recently touched first.
final recentlyCachedProvider = FutureProvider.autoDispose<List<GameSummary>>(
  (Ref ref) => ref.watch(gameRepositoryProvider).fetchRecentlyCached(limit: 8),
);

/// Cross-module contracts resolved lazily; `null` when not registered yet.
FavoriteRepository? get optionalFavoriteRepository =>
    GetIt.I.isRegistered<FavoriteRepository>() ? GetIt.I<FavoriteRepository>() : null;

PaymentRepository? get optionalPaymentRepository =>
    GetIt.I.isRegistered<PaymentRepository>() ? GetIt.I<PaymentRepository>() : null;
