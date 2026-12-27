import 'package:auto_route/auto_route.dart';
import 'package:get_it/get_it.dart';
import 'package:gxk_contracts/gxk_contracts.dart';
import 'package:gxk_core/gxk_core.dart';
import 'package:gxk_l10n/gxk_l10n.dart';
import 'package:gxk_routing/gxk_routing.dart';
import 'package:gxk_module_admin/gxk_module_admin.dart';
import 'package:gxk_module_auth/gxk_module_auth.dart';
import 'package:gxk_module_community/gxk_module_community.dart';
import 'package:gxk_module_discovery/gxk_module_discovery.dart';
import 'package:gxk_module_game/gxk_module_game.dart';
import 'package:gxk_module_home/gxk_module_home.dart';
import 'package:gxk_module_membership/gxk_module_membership.dart';
import 'package:gxk_module_system/gxk_module_system.dart';

import '../app/app_router.dart';
import 'di.dart';

/// Boots the desktop app: DI first, then localization, then the UI.
///
/// The root router is registered *before* `configureDependencies()` because
/// feature modules resolve `RootStackRouter` while they register their
/// navigators. Its route table stays lazy until every [AppModule] exists.
Future<AppRouter> bootstrap() async {
  final GetIt getIt = GetIt.I;
  if (getIt.isRegistered<RootStackRouter>()) {
    await getIt.reset();
  }

  final AppRouter router = AppRouter(modules: _registeredModules);
  getIt.registerSingleton<RootStackRouter>(router);

  await configureDependencies();
  await getIt<AuthTokenStore>().restore();
  await _initLocalization();
  GxkRouting.install(
    getIt: getIt,
    modules: _registeredModules(),
    authGuard: SessionRouteAuthGuard(GetItRouteServiceLocator(getIt)),
  );
  return router;
}

/// Feature modules in navigation-stack order (home owns the initial route).
/// Desktop registers every shared module plus the desktop-only admin console.
List<AppModule> _registeredModules() => <AppModule>[
      GetIt.I<GxkModuleHome>(),
      GetIt.I<GxkModuleGame>(),
      GetIt.I<GxkModuleDiscovery>(),
      GetIt.I<GxkModuleCommunity>(),
      GetIt.I<GxkModuleMembership>(),
      GetIt.I<GxkModuleAuth>(),
      GetIt.I<GxkModuleSystem>(),
      GetIt.I<GxkModuleAdmin>(),
    ];

Future<void> _initLocalization() async {
  try {
    await LocaleSettings.useDeviceLocale();
  } catch (_) {
    await LocaleSettings.setLocale(AppLocale.zhCn);
  }
}
