import '../navigation/app_navigators.dart';
import '../repositories/auth_repository.dart';
import 'route_auth_guard.dart';
import 'route_url_spec.dart';

/// Default [RouteAuthGuard] reading the signed-in session from
/// [AuthRepository] and redirecting through [AuthNavigator].
///
/// Both services are resolved lazily on every access so the guard stays safe
/// even before every DI micro-package has registered its objects.
class SessionRouteAuthGuard implements RouteAuthGuard {
  SessionRouteAuthGuard(this._locator);

  final RouteServiceLocator _locator;

  AuthRepository? get _auth =>
      _locator.isRegistered<AuthRepository>() ? _locator.get<AuthRepository>() : null;

  @override
  bool get isLoggedIn => _auth?.currentSession != null;

  @override
  bool get isAdmin => _auth?.currentSession?.user.isAdmin ?? false;

  @override
  Future<void> redirectToLogin({String? returnTo}) async {
    if (!_locator.isRegistered<AuthNavigator>()) return;
    await _locator.get<AuthNavigator>().openLogin();
  }
}
