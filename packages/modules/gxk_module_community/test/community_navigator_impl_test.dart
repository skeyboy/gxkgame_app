import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gxk_contracts/gxk_contracts.dart';
import 'package:gxk_module_community/src/navigation/community_navigator_impl.dart';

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
  test('opens canonical community paths through the root router', () async {
    final _RecordingRouter router = _RecordingRouter(<String>[
      AppRoutePaths.communityNotes,
      AppRoutePaths.communityFaq,
      AppRoutePaths.communityAbout,
    ]);
    final CommunityNavigatorImpl navigator = CommunityNavigatorImpl(router);

    await navigator.openNotes();
    await navigator.openFaq();
    await navigator.openAbout();

    expect(router.pushed, <String>[
      'Route_${AppRoutePaths.communityNotes}',
      'Route_${AppRoutePaths.communityFaq}',
      'Route_${AppRoutePaths.communityAbout}',
    ]);
  });

  test('degrades safely when a target path is not registered', () async {
    final _RecordingRouter router = _RecordingRouter(<String>[AppRoutePaths.communityNotes]);
    final CommunityNavigatorImpl navigator = CommunityNavigatorImpl(router);

    await navigator.openFaq();
    await navigator.openNotes();

    expect(router.pushed, <String>['Route_${AppRoutePaths.communityNotes}']);
  });
}
