import 'package:auto_route/auto_route.dart';
import 'package:gxk_contracts/gxk_contracts.dart';
import 'package:gxk_module_membership/src/router/membership_route_paths.dart';
import 'package:injectable/injectable.dart';

/// [MembershipNavigator] implementation backed by the app-wide [RootStackRouter].
///
/// Navigates by canonical paths through [RootStackRouter.buildPageRoute] so an
/// unregistered route degrades to a no-op instead of throwing.
@Singleton(as: MembershipNavigator)
class MembershipNavigatorImpl implements MembershipNavigator {
  MembershipNavigatorImpl(this._router);

  final RootStackRouter _router;

  @override
  Future<void> openMe() => _pushPath(AppRoutePaths.me);

  @override
  Future<void> openCheckin() => _pushPath(AppRoutePaths.membershipCheckin);

  @override
  Future<void> openLottery() => _pushPath(AppRoutePaths.membershipLottery);

  @override
  Future<void> openLimitedLottery() => _pushPath(AppRoutePaths.membershipLimitedLottery);

  @override
  Future<void> openActivate() => _pushPath(AppRoutePaths.membershipActivate);

  @override
  Future<void> openSupport() => _pushPath(AppRoutePaths.membershipSupport);

  @override
  Future<void> openFavorites() => _pushPath(AppRoutePaths.meFavorites);

  @override
  Future<void> openDownloads() => _pushPath(AppRoutePaths.meDownloads);

  @override
  Future<void> openOrders() => _pushPath(MembershipRoutePaths.meOrders);

  Future<void> _pushPath(String path) async {
    final PageRouteInfo? route = _router.buildPageRoute(path);
    if (route == null) return;
    await _router.push<void>(route);
  }
}
