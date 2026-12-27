import 'package:auto_route/auto_route.dart';
import 'package:gxk_contracts/gxk_contracts.dart';
import 'package:gxk_module_membership/src/router/membership_module_router.dart';
import 'package:gxk_module_membership/src/routing/membership_route_contributor.dart';
import 'package:injectable/injectable.dart';

/// Membership feature module descriptor.
///
/// Exposes its routes to the app layer ([AppModule]) and registers its
/// repository / navigator implementations under the contract interfaces in DI.
@Singleton()
class GxkModuleMembership implements AppModule {
  GxkModuleMembership();

  @override
  String get moduleId => 'membership';

  @override
  List<AutoRoute> get routes => MembershipModuleRouter().routes;

  @override
  RouteContributor get routeContributor => const MembershipRouteContributor();
}
