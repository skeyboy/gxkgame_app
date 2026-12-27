import 'package:flutter/foundation.dart';
import 'package:get_it/get_it.dart';
import 'package:gxk_contracts/gxk_contracts.dart';

import 'deep_link_service.dart';
import 'external_router.dart';
import 'get_it_route_service_locator.dart';
import 'route_auth_guard.dart';

/// Installs the routing runtime into an app's GetIt container.
///
/// One call wires:
/// - [RouteUrlRegistry] aggregated from every [AppModule.routeContributor]
/// - [ExternalRouter] with the shared session auth guard
/// - [DeepLinkLauncher] for proactive in-app launches
/// - [DeepLinkService] (registered but not started — apps start it after the
///   first frame so the navigator is mounted)
abstract final class GxkRouting {
  static RouteUrlRegistry install({
    required GetIt getIt,
    required Iterable<AppModule> modules,
  }) {
    final RouteUrlRegistry registry = RouteUrlRegistry(<RouteUrlSpec>[
      for (final AppModule module in modules) ...module.routeContributor.routeSpecs,
    ]);
    final RouteServiceLocator locator = GetItRouteServiceLocator(getIt);
    final ExternalRouter externalRouter = ExternalRouter(
      registry: registry,
      locator: locator,
      authGuard: SessionRouteAuthGuard(locator),
      onFailure: (RouteOpenFailed failure) {
        debugPrint(
          '[gxk_routing] ${failure.reason.name}: ${failure.url}'
          '${failure.detail == null ? '' : ' (${failure.detail})'}',
        );
      },
    );
    final ExternalDeepLinkLauncher launcher = ExternalDeepLinkLauncher(externalRouter);

    getIt.registerSingleton<RouteUrlRegistry>(registry);
    getIt.registerSingleton<ExternalRouter>(externalRouter);
    getIt.registerSingleton<DeepLinkLauncher>(launcher);
    getIt.registerSingleton<DeepLinkService>(
      DeepLinkService(source: AppLinksSource(), launcher: launcher),
    );
    return registry;
  }
}
