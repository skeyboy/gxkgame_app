import 'package:auto_route/auto_route.dart';
import 'package:get_it/get_it.dart';
import 'package:gxk_contracts/gxk_contracts.dart';
import 'package:injectable/injectable.dart';

/// [HomeNavigator] implementation that navigates via string paths, so the home
/// module never imports generated route classes owned by other modules.
///
/// The root router is registered by the app bootstrap before DI initialization;
/// resolution is lazy to avoid a construction cycle with the router itself.
@Singleton(as: HomeNavigator)
class HomeNavigatorImpl implements HomeNavigator {
  HomeNavigatorImpl(this._router);

  final RootStackRouter _router;

  @override
  Future<void> toHome() => _pushByPath(AppRoutePaths.home);

  @override
  Future<void> toSearch({String? keyword}) async {
    if (GetIt.I.isRegistered<GameNavigator>()) {
      await GetIt.I<GameNavigator>().openSearch(keyword: keyword);
      return;
    }
    final String path = keyword == null || keyword.trim().isEmpty
        ? AppRoutePaths.search
        : AppRoutePaths.searchOf(keyword.trim());
    await _pushByPath(path);
  }

  @override
  Future<void> toDetail(String articleId) async {
    if (GetIt.I.isRegistered<GameNavigator>()) {
      await GetIt.I<GameNavigator>().openGameDetail(articleId);
      return;
    }
    await _pushByPath(AppRoutePaths.gameDetailOf(articleId));
  }

  @override
  Future<void> toGameBox() => _pushByPath(AppRoutePaths.systemGameBox);

  @override
  Future<void> toSupport() => _pushByPath(AppRoutePaths.systemSupport);

  /// Matches [path] against the merged root router (via `PageRouteInfo.fromMatch`)
  /// and pushes the resolved route; unregistered paths degrade to a no-op.
  Future<void> _pushByPath(String path) async {
    final PageRouteInfo? route = _router.buildPageRoute(path);
    if (route == null) return;
    await _router.push<void>(route);
  }
}
