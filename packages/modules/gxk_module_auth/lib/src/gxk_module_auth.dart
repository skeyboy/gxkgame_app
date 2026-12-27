import 'package:auto_route/auto_route.dart';
import 'package:gxk_contracts/gxk_contracts.dart';
import 'package:gxk_module_auth/src/router/auth_module_router.dart';
import 'package:gxk_module_auth/src/routing/auth_route_contributor.dart';
import 'package:injectable/injectable.dart';

/// Auth feature module descriptor.
@Singleton()
class GxkModuleAuth implements AppModule {
  GxkModuleAuth();

  @override
  String get moduleId => 'auth';

  @override
  List<AutoRoute> get routes => AuthModuleRouter().routes;

  @override
  RouteContributor get routeContributor => const AuthRouteContributor();
}
