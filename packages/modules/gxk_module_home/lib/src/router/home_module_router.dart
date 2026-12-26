import 'package:auto_route/auto_route.dart';
import 'package:gxk_contracts/gxk_contracts.dart';
import 'package:gxk_module_home/src/presentation/pages/home_page.dart';

part 'home_module_router.gr.dart';

/// Module-local router for the home feature (initial route of the app).
@AutoRouterConfig(replaceInRouteName: 'Page,Route')
class HomeModuleRouter extends RootStackRouter {
  @override
  List<AutoRoute> get routes => <AutoRoute>[
        AutoRoute(page: HomeRoute.page, path: AppRoutePaths.home, initial: true),
      ];
}
