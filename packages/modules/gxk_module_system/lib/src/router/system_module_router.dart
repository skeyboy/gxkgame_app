import 'package:auto_route/auto_route.dart';
import 'package:gxk_contracts/gxk_contracts.dart';
import 'package:gxk_module_system/src/presentation/pages/about_page.dart';
import 'package:gxk_module_system/src/presentation/pages/game_box_page.dart';
import 'package:gxk_module_system/src/presentation/pages/settings_page.dart';
import 'package:gxk_module_system/src/presentation/pages/support_page.dart';

part 'system_module_router.gr.dart';

/// Module-local router: routes are declared next to the pages they own and
/// merged into the app root router through [AppModule.routes].
@AutoRouterConfig(replaceInRouteName: 'Page,Route')
class SystemModuleRouter extends RootStackRouter {
  @override
  List<AutoRoute> get routes => <AutoRoute>[
    AutoRoute(page: SystemAboutRoute.page, path: AppRoutePaths.systemAbout),
    AutoRoute(page: SystemSupportRoute.page, path: AppRoutePaths.systemSupport),
    AutoRoute(page: SystemGameBoxRoute.page, path: AppRoutePaths.systemGameBox),
    AutoRoute(page: SystemSettingsRoute.page, path: AppRoutePaths.settings),
  ];
}
