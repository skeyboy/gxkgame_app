import 'package:gxk_contracts/gxk_contracts.dart';

/// URL contracts contributed by the home module.
class HomeRouteContributor implements RouteContributor {
  const HomeRouteContributor();

  @override
  List<RouteUrlSpec> get routeSpecs => <RouteUrlSpec>[
        RouteUrlSpec(
          pattern: AppRoutePaths.home,
          buildInvoker: (RouteServiceLocator locator) {
            final HomeNavigator navigator = locator.get<HomeNavigator>();
            return (RouteArgs args) => navigator.toHome();
          },
          metadata: const RouteMetadata(moduleId: 'home'),
        ),
      ];
}
