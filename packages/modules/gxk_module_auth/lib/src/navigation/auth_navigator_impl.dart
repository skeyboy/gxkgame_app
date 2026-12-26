import 'package:auto_route/auto_route.dart';
import 'package:gxk_contracts/gxk_contracts.dart';
import 'package:gxk_module_auth/src/router/auth_module_router.dart';
import 'package:injectable/injectable.dart';

/// [AuthNavigator] implementation backed by the app-wide [RootStackRouter].
@Singleton(as: AuthNavigator)
class AuthNavigatorImpl implements AuthNavigator {
  AuthNavigatorImpl(this._router);

  final RootStackRouter _router;

  @override
  Future<void> openLogin() async {
    await _router.push<void>(LoginRoute());
  }
}
