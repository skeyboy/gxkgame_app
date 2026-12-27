import 'package:auto_route/auto_route.dart';
import 'package:gxk_contracts/gxk_contracts.dart';
import 'package:gxk_module_discovery/src/router/discovery_module_router.dart';
import 'package:gxk_module_discovery/src/routing/discovery_route_contributor.dart';
import 'package:injectable/injectable.dart';

/// Discovery feature module descriptor.
///
/// Exposes its routes to the app layer ([AppModule]) and registers its
/// repository / navigator implementations under the contract interfaces in DI.
@Singleton()
class GxkModuleDiscovery implements AppModule {
  GxkModuleDiscovery();

  @override
  String get moduleId => 'discovery';

  @override
  List<AutoRoute> get routes => DiscoveryModuleRouter().routes;

  @override
  RouteContributor get routeContributor => const DiscoveryRouteContributor();
}
