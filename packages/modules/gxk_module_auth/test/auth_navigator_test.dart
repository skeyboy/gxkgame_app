import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gxk_contracts/gxk_contracts.dart';
import 'package:gxk_module_auth/src/navigation/auth_navigator_impl.dart';

class _RecordingRouter extends RootStackRouter {
  _RecordingRouter(this.availablePaths);

  final List<String> availablePaths;
  final List<String> pushed = <String>[];

  @override
  List<AutoRoute> get routes => <AutoRoute>[
    for (final String path in availablePaths)
      AutoRoute(
        page: PageInfo('Route_$path', builder: (_) => const SizedBox.shrink()),
        path: path,
      ),
  ];

  @override
  Future<T?> push<T extends Object?>(PageRouteInfo route, {OnNavigationFailure? onFailure}) async {
    pushed.add(route.routeName);
    return null;
  }
}

void main() {
  test('opens canonical auth paths through the root router', () async {
    final _RecordingRouter router = _RecordingRouter(<String>[
      AppRoutePaths.login,
      AppRoutePaths.register,
      AppRoutePaths.forgotPassword,
      AppRoutePaths.meProfile,
    ]);
    final AuthNavigatorImpl navigator = AuthNavigatorImpl(router);

    await navigator.openLogin();
    await navigator.openRegister();
    await navigator.openForgotPassword();
    await navigator.openProfile();

    expect(router.pushed, <String>[
      'Route_${AppRoutePaths.login}',
      'Route_${AppRoutePaths.register}',
      'Route_${AppRoutePaths.forgotPassword}',
      'Route_${AppRoutePaths.meProfile}',
    ]);
  });

  test('degrades safely when a target path is not registered', () async {
    final _RecordingRouter router = _RecordingRouter(<String>[AppRoutePaths.login]);
    final AuthNavigatorImpl navigator = AuthNavigatorImpl(router);

    await navigator.openRegister();
    await navigator.openForgotPassword();
    await navigator.openProfile();
    await navigator.openLogin();

    expect(router.pushed, <String>['Route_${AppRoutePaths.login}']);
  });
}
