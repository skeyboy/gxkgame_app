import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gxk_contracts/gxk_contracts.dart';
import 'package:gxk_module_system/src/navigation/system_navigator_impl.dart';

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
  test('opens canonical system paths through the root router', () async {
    final _RecordingRouter router = _RecordingRouter(<String>[
      AppRoutePaths.systemAbout,
      AppRoutePaths.systemSupport,
      AppRoutePaths.systemGameBox,
      AppRoutePaths.settings,
    ]);
    final SystemNavigatorImpl navigator = SystemNavigatorImpl(router);

    await navigator.openGameBox();
    await navigator.openAbout();
    await navigator.openSupport();
    await navigator.openSettings();

    expect(router.pushed, <String>[
      'Route_${AppRoutePaths.systemGameBox}',
      'Route_${AppRoutePaths.systemAbout}',
      'Route_${AppRoutePaths.systemSupport}',
      'Route_${AppRoutePaths.settings}',
    ]);
  });

  test('degrades safely when a target path is not registered', () async {
    final _RecordingRouter router = _RecordingRouter(<String>[AppRoutePaths.settings]);
    final SystemNavigatorImpl navigator = SystemNavigatorImpl(router);

    await navigator.openGameBox();
    await navigator.openSettings();

    expect(router.pushed, <String>['Route_${AppRoutePaths.settings}']);
  });
}
