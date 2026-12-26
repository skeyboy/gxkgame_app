import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gxk_contracts/gxk_contracts.dart';
import 'package:gxk_module_membership/src/navigation/membership_navigator_impl.dart';
import 'package:gxk_module_membership/src/router/membership_route_paths.dart';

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
  test('opens all canonical membership paths through the root router', () async {
    final List<String> paths = <String>[
      AppRoutePaths.membershipCheckin,
      AppRoutePaths.membershipLottery,
      AppRoutePaths.membershipLimitedLottery,
      AppRoutePaths.membershipActivate,
      AppRoutePaths.membershipSupport,
      AppRoutePaths.meFavorites,
      AppRoutePaths.meDownloads,
      MembershipRoutePaths.meOrders,
    ];
    final _RecordingRouter router = _RecordingRouter(paths);
    final MembershipNavigatorImpl navigator = MembershipNavigatorImpl(router);

    await navigator.openCheckin();
    await navigator.openLottery();
    await navigator.openLimitedLottery();
    await navigator.openActivate();
    await navigator.openSupport();
    await navigator.openFavorites();
    await navigator.openDownloads();
    await navigator.openOrders();

    expect(router.pushed, <String>[for (final String path in paths) 'Route_$path']);
  });

  test('degrades safely when a target path is not registered', () async {
    final _RecordingRouter router = _RecordingRouter(<String>[AppRoutePaths.membershipCheckin]);
    final MembershipNavigatorImpl navigator = MembershipNavigatorImpl(router);

    await navigator.openSupport();
    await navigator.openCheckin();

    expect(router.pushed, <String>['Route_${AppRoutePaths.membershipCheckin}']);
  });
}
