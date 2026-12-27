import 'package:auto_route/auto_route.dart';
import 'package:gxk_contracts/gxk_contracts.dart';
import './router/admin_module_router.dart';
import './routing/admin_route_contributor.dart';
import 'package:injectable/injectable.dart';

/// Desktop-only administration feature module descriptor.
///
/// Exposes its routes to the desktop app layer ([AppModule]) and registers its
/// repository / navigator implementations under their DI contracts.
@Singleton()
class GxkModuleAdmin implements AppModule {
  GxkModuleAdmin();

  @override
  String get moduleId => 'admin';

  @override
  List<AutoRoute> get routes => AdminModuleRouter().routes;

  @override
  RouteContributor get routeContributor => const AdminRouteContributor();
}
