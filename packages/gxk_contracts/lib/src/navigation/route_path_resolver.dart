import 'package:auto_route/auto_route.dart';

/// Exact-match helpers for navigating by canonical path strings.
///
/// Do **not** use `RoutingController.buildPageRoute(path)` for this: it
/// defaults to `includePrefixMatches: true` and returns the *first* match.
/// Because the home route owns `/`, it prefix-matches every path, so every
/// by-path push would land on the home page instead of the requested screen.
///
/// `RouteMatcher.match` defaults to exact matching: it returns only the most
/// specific complete match (e.g. `/games/hot` instead of `/games/:articleId`,
/// `/` only for `/`) or `null` when the path is not registered.
PageRouteInfo? resolveRouteByPath(RoutingController router, String path) {
  final List<RouteMatch>? matches = router.matcher.match(path);
  if (matches == null || matches.isEmpty) return null;
  return PageRouteInfo.fromMatch(matches.last);
}

/// Pushes (or replaces with) the screen registered for [path] on [router].
///
/// Unregistered paths degrade to a no-op so mobile builds that omit a
/// desktop-only page never throw.
Future<void> pushRoutePath(
  StackRouter router,
  String path, {
  bool replace = false,
}) async {
  final PageRouteInfo? route = resolveRouteByPath(router, path);
  if (route == null) return;
  if (replace) {
    await router.replace<void>(route);
  } else {
    await router.push<void>(route);
  }
}
