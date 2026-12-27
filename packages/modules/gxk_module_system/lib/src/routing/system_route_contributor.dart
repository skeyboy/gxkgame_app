import 'package:gxk_contracts/gxk_contracts.dart';

/// URL contracts contributed by the system module.
class SystemRouteContributor implements RouteContributor {
  const SystemRouteContributor();

  @override
  List<RouteUrlSpec> get routeSpecs => <RouteUrlSpec>[
        RouteUrlSpec(
          pattern: AppRoutePaths.systemAbout,
          buildInvoker: (RouteServiceLocator locator) {
            final SystemNavigator navigator = locator.get<SystemNavigator>();
            return (RouteArgs args) => navigator.openAbout();
          },
          metadata: const RouteMetadata(moduleId: 'system'),
        ),
        RouteUrlSpec(
          pattern: AppRoutePaths.systemSupport,
          buildInvoker: (RouteServiceLocator locator) {
            final SystemNavigator navigator = locator.get<SystemNavigator>();
            return (RouteArgs args) => navigator.openSupport();
          },
          metadata: const RouteMetadata(moduleId: 'system'),
        ),
        RouteUrlSpec(
          pattern: AppRoutePaths.systemGameBox,
          buildInvoker: (RouteServiceLocator locator) {
            final SystemNavigator navigator = locator.get<SystemNavigator>();
            return (RouteArgs args) => navigator.openGameBox();
          },
          metadata: const RouteMetadata(moduleId: 'system'),
        ),
        RouteUrlSpec(
          pattern: AppRoutePaths.settings,
          buildInvoker: (RouteServiceLocator locator) {
            final SystemNavigator navigator = locator.get<SystemNavigator>();
            return (RouteArgs args) => navigator.openSettings();
          },
          metadata: const RouteMetadata(moduleId: 'system'),
        ),
      ];
}
