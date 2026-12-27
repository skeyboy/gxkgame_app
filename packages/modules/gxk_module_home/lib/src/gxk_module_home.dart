import 'package:auto_route/auto_route.dart';
import 'package:gxk_contracts/gxk_contracts.dart';
import 'package:gxk_module_home/src/router/home_module_router.dart';
import 'package:gxk_module_home/src/routing/home_route_contributor.dart';
import 'package:injectable/injectable.dart';

/// Home feature module descriptor — owns the initial route `/`.
@Singleton()
class GxkModuleHome implements AppModule {
  GxkModuleHome();

  @override
  String get moduleId => 'home';

  @override
  List<AutoRoute> get routes => HomeModuleRouter().routes;

  @override
  RouteContributor get routeContributor => const HomeRouteContributor();
}
