import 'package:auto_route/auto_route.dart';
import 'package:gxk_contracts/gxk_contracts.dart';
import 'package:injectable/injectable.dart';

/// [AuthNavigator] implementation backed by the app-wide [RootStackRouter].
///
/// Navigates by canonical paths ([AppRoutePaths]) through [RootStackRouter.buildPageRoute]
/// so that opening an unregistered route degrades to a no-op instead of throwing.
@Singleton(as: AuthNavigator)
class AuthNavigatorImpl implements AuthNavigator {
  AuthNavigatorImpl(this._router);

  final RootStackRouter _router;

  @override
  Future<void> openLogin() => _pushPath(AppRoutePaths.login);

  @override
  Future<void> openRegister() => _pushPath(AppRoutePaths.register);

  @override
  Future<void> openForgotPassword() => _pushPath(AppRoutePaths.forgotPassword);

  @override
  Future<void> openProfile() => _pushPath(AppRoutePaths.meProfile);

  Future<void> _pushPath(String path) async {
    final PageRouteInfo? route = _router.buildPageRoute(path);
    if (route == null) return;
    await _router.push<void>(route);
  }
}
