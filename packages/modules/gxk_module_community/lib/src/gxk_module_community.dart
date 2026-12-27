import 'package:auto_route/auto_route.dart';
import 'package:gxk_contracts/gxk_contracts.dart';
import 'package:gxk_module_community/src/router/community_module_router.dart';
import 'package:gxk_module_community/src/routing/community_route_contributor.dart';
import 'package:injectable/injectable.dart';

/// Community feature module descriptor.
///
/// Exposes its routes to the app layer ([AppModule]) and registers its
/// repository / navigator implementations under the contract interfaces in DI.
@Singleton()
class GxkModuleCommunity implements AppModule {
  GxkModuleCommunity();

  @override
  String get moduleId => 'community';

  @override
  List<AutoRoute> get routes => CommunityModuleRouter().routes;

  @override
  RouteContributor get routeContributor => const CommunityRouteContributor();
}
