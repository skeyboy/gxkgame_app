import 'package:auto_route/auto_route.dart';

import '../routing/route_url_spec.dart';

/// Descriptor every feature module implements and registers in DI.
///
/// The app layer collects all [AppModule]s into one list and uses it to:
/// 1. merge their [routes] into the app-wide root router, and
/// 2. aggregate their [routeContributor] URL specs into the URL registry
///    used by external deep links and global link launches.
abstract interface class AppModule {
  /// Stable unique id, e.g. `game`, `auth`, `home`.
  String get moduleId;

  /// Routes owned by the module (auto_route pages generated inside the module).
  List<AutoRoute> get routes;

  /// URL contracts the module exposes for deep links / global navigation.
  RouteContributor get routeContributor;
}
