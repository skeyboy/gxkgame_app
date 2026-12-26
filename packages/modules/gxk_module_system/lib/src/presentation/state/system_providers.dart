import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:get_it/get_it.dart';
import 'package:gxk_contracts/gxk_contracts.dart';

/// Resolves a cross-module contract from GetIt, degrading to `null` when the
/// owning module has not been registered yet.
T? resolveContract<T extends Object>() => GetIt.I.isRegistered<T>() ? GetIt.I<T>() : null;

// Contract -> DI lookups. System depends only on contracts, never on other
// feature modules.
final Provider<SystemRepository?> systemRepositoryProvider = Provider<SystemRepository?>(
  (Ref ref) => resolveContract<SystemRepository>(),
);

final Provider<SystemNavigator?> systemNavigatorProvider = Provider<SystemNavigator?>(
  (Ref ref) => resolveContract<SystemNavigator>(),
);

final Provider<GameRepository?> systemGameRepositoryProvider = Provider<GameRepository?>(
  (Ref ref) => resolveContract<GameRepository>(),
);

final Provider<MembershipNavigator?> systemMembershipNavigatorProvider =
    Provider<MembershipNavigator?>((Ref ref) => resolveContract<MembershipNavigator>());

/// Windows game-box download links (`GET /Game/box-download-links`).
final FutureProvider<List<String>> systemBoxDownloadLinksProvider =
    FutureProvider.autoDispose<List<String>>((Ref ref) async {
      final SystemRepository? repository = ref.watch(systemRepositoryProvider);
      if (repository == null) return const <String>[];
      try {
        return await repository.fetchBoxDownloadLinks();
      } catch (_) {
        return const <String>[];
      }
    });

/// Theme preference kept locally until the app shell persists it.
class SystemThemeController extends Notifier<ThemeMode> {
  @override
  ThemeMode build() => ThemeMode.system;

  void select(ThemeMode mode) => state = mode;
}

final NotifierProvider<SystemThemeController, ThemeMode> systemThemeModeProvider =
    NotifierProvider<SystemThemeController, ThemeMode>(SystemThemeController.new);

/// Language preference shown in settings (`zh-CN` / `en`).
class SystemLanguageController extends Notifier<String> {
  @override
  String build() => 'zh-CN';

  void select(String locale) => state = locale == 'en' ? 'en' : 'zh-CN';
}

final NotifierProvider<SystemLanguageController, String> systemLanguageProvider =
    NotifierProvider<SystemLanguageController, String>(SystemLanguageController.new);

/// Result of a cache-clear request.
enum SystemCacheClearStatus { cleared, unavailable, failed }

class SystemCacheClearState {
  const SystemCacheClearState({this.busy = false, this.status});

  final bool busy;
  final SystemCacheClearStatus? status;

  bool get succeeded => status == SystemCacheClearStatus.cleared;
}

/// Clears local cache via [SystemRepository], degrading gracefully when the
/// repository or the owning `GameRepository` contract is missing.
class SystemCacheClearController extends Notifier<SystemCacheClearState> {
  @override
  SystemCacheClearState build() => const SystemCacheClearState();

  Future<bool> clear() async {
    final SystemRepository? repository = ref.read(systemRepositoryProvider);
    if (repository == null) {
      state = const SystemCacheClearState(status: SystemCacheClearStatus.unavailable);
      return false;
    }
    state = const SystemCacheClearState(busy: true);
    try {
      await repository.clearCache();
      state = const SystemCacheClearState(status: SystemCacheClearStatus.cleared);
      return true;
    } catch (_) {
      state = const SystemCacheClearState(status: SystemCacheClearStatus.failed);
      return false;
    }
  }
}

final NotifierProvider<SystemCacheClearController, SystemCacheClearState>
systemCacheClearControllerProvider =
    NotifierProvider<SystemCacheClearController, SystemCacheClearState>(
      SystemCacheClearController.new,
    );

/// Dispatches system navigation through injected contracts only; every call is
/// a safe no-op when the owning contract is not registered in GetIt.
class SystemNavigationActions {
  SystemNavigationActions({required this.system, required this.membership});

  final SystemNavigator? system;
  final MembershipNavigator? membership;

  Future<void> openGameBox() => system?.openGameBox() ?? Future<void>.value();

  Future<void> openAbout() => system?.openAbout() ?? Future<void>.value();

  Future<void> openSupport() async {
    if (membership != null) {
      await membership!.openSupport();
      return;
    }
    await system?.openSupport();
  }

  Future<void> openSettings() => system?.openSettings() ?? Future<void>.value();
}

final Provider<SystemNavigationActions> systemNavigationActionsProvider =
    Provider<SystemNavigationActions>(
      (Ref ref) => SystemNavigationActions(
        system: ref.watch(systemNavigatorProvider),
        membership: ref.watch(systemMembershipNavigatorProvider),
      ),
    );
