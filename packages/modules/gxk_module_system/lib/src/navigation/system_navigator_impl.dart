import 'package:auto_route/auto_route.dart';
import 'package:gxk_contracts/gxk_contracts.dart';
import 'package:injectable/injectable.dart';

/// [SystemNavigator] implementation backed by the app-wide [RootStackRouter].
///
/// Navigates by canonical paths through [RootStackRouter.buildPageRoute] so an
/// unregistered route degrades to a no-op instead of throwing.
@Singleton(as: SystemNavigator)
class SystemNavigatorImpl implements SystemNavigator {
  SystemNavigatorImpl(this._router);

  final RootStackRouter _router;

  @override
  Future<void> openGameBox() => _pushPath(AppRoutePaths.systemGameBox);

  @override
  Future<void> openAbout() => _pushPath(AppRoutePaths.systemAbout);

  @override
  Future<void> openSupport() => _pushPath(AppRoutePaths.systemSupport);

  @override
  Future<void> openSettings() => _pushPath(AppRoutePaths.settings);

  Future<void> _pushPath(String path) async {
    final PageRouteInfo? route = _router.buildPageRoute(path);
    if (route == null) return;
    await _router.push<void>(route);
  }
}
