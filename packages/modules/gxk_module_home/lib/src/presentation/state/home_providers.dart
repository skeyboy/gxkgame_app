import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:get_it/get_it.dart';
import 'package:gxk_contracts/gxk_contracts.dart';

// Contract -> DI lookups. Home never imports the game/auth modules; it only
// knows the interfaces declared in gxk_contracts.
final Provider<GameRepository> gameRepositoryProvider = Provider<GameRepository>(
  (Ref ref) => GetIt.I<GameRepository>(),
);

final Provider<AuthRepository> authRepositoryProvider = Provider<AuthRepository>(
  (Ref ref) => GetIt.I<AuthRepository>(),
);

final Provider<GameNavigator> gameNavigatorProvider = Provider<GameNavigator>(
  (Ref ref) => GetIt.I<GameNavigator>(),
);

final Provider<AuthNavigator> authNavigatorProvider = Provider<AuthNavigator>(
  (Ref ref) => GetIt.I<AuthNavigator>(),
);

final homeStatsProvider = FutureProvider.autoDispose<GameStats>(
  (Ref ref) => ref.watch(gameRepositoryProvider).fetchStats(),
);

final homeRecentProvider = FutureProvider.autoDispose<List<GameSummary>>(
  (Ref ref) => ref.watch(gameRepositoryProvider).fetchRecentlyCached(limit: 6),
);

/// Current auth session (emits immediately, then on login/logout).
final homeSessionProvider = StreamProvider.autoDispose<AuthSession?>(
  (Ref ref) => ref.watch(authRepositoryProvider).watchSession(),
);
