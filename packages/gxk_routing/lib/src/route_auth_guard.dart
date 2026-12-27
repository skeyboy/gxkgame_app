import 'package:gxk_contracts/gxk_contracts.dart';

/// Callback-backed [RouteAuthGuard] so the routing runtime carries no
/// application-specific repository or navigator types.
///
/// Composition roots wire these callbacks to their own session/auth objects.
class CallbackRouteAuthGuard implements RouteAuthGuard {
  const CallbackRouteAuthGuard({
    required bool Function() isLoggedIn,
    required bool Function() isAdmin,
    required Future<void> Function({String? returnTo}) redirectToLogin,
  })  : _isLoggedIn = isLoggedIn,
        _isAdmin = isAdmin,
        _redirectToLogin = redirectToLogin;

  final bool Function() _isLoggedIn;
  final bool Function() _isAdmin;
  final Future<void> Function({String? returnTo}) _redirectToLogin;

  @override
  bool get isLoggedIn => _isLoggedIn();

  @override
  bool get isAdmin => _isAdmin();

  @override
  Future<void> redirectToLogin({String? returnTo}) =>
      _redirectToLogin(returnTo: returnTo);
}
