import 'package:auto_route/auto_route.dart';
import 'package:gxk_contracts/gxk_contracts.dart';
import 'package:gxk_module_system/src/router/system_module_router.dart';
import 'package:gxk_module_system/src/routing/system_route_contributor.dart';
import 'package:injectable/injectable.dart';

/// System feature module descriptor.
///
/// Exposes its routes to the app layer ([AppModule]) and registers its
/// repository / navigator implementations under the contract interfaces in DI.
@Singleton()
class GxkModuleSystem implements AppModule {
  GxkModuleSystem();

  @override
  String get moduleId => 'system';

  @override
  List<AutoRoute> get routes => SystemModuleRouter().routes;

  @override
  RouteContributor get routeContributor => const SystemRouteContributor();
}
