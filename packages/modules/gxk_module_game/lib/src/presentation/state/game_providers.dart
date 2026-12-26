import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:get_it/get_it.dart';
import 'package:gxk_contracts/gxk_contracts.dart';

/// Resolves the contract implementation registered by this module (or a test
/// override) from the shared GetIt container.
final Provider<GameRepository> gameRepositoryProvider = Provider<GameRepository>(
  (Ref ref) => GetIt.I<GameRepository>(),
);

/// Games list for a given [GameListQuery]; auto-disposed when the page leaves.
final gameListProvider = FutureProvider.autoDispose.family<GameListResult, GameListQuery>(
  (Ref ref, GameListQuery query) => ref.watch(gameRepositoryProvider).fetchGames(query),
);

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
