import 'package:gxk_contracts/gxk_contracts.dart';

/// Read-only auth policy checked by [ExternalRouter] before invoking a route.
abstract interface class RouteAuthGuard {
  bool get isLoggedIn;

  bool get isAdmin;

  Future<void> redirectToLogin({String? returnTo});
}

/// Default guard reading the signed-in session from [AuthRepository] and
/// redirecting through [AuthNavigator] — both resolved lazily so the routing
/// layer stays decoupled from the auth module implementation.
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
