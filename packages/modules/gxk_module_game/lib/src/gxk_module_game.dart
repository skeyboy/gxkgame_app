import 'package:auto_route/auto_route.dart';
import 'package:gxk_module_game/src/router/game_module_router.dart';
import 'package:gxk_module_game/src/routing/game_route_contributor.dart';
import 'package:gxk_contracts/gxk_contracts.dart';
import 'package:injectable/injectable.dart';

/// Game feature module descriptor.
///
/// Exposes its routes to the app layer ([AppModule]) and registers its
/// repository / navigator implementations under the contract interfaces in DI.
@Singleton()
class GxkModuleGame implements AppModule {
  GxkModuleGame();

  @override
  String get moduleId => 'game';

  @override
  List<AutoRoute> get routes => GameModuleRouter().routes;

  @override
  RouteContributor get routeContributor => const GameRouteContributor();
}
