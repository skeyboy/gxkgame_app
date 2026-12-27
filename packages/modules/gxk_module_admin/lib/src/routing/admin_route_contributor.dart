import 'package:gxk_contracts/gxk_contracts.dart';
import 'package:gxk_module_admin/src/navigation/admin_navigator.dart';
import 'package:gxk_module_admin/src/router/admin_route_paths.dart';

/// URL contracts contributed by the desktop-only admin module.
///
/// Every spec requires an admin session and opts out of external deep links:
/// admin surfaces must never be reachable from an OS/website link, only from
/// an authenticated in-app launch.
class AdminRouteContributor implements RouteContributor {
  const AdminRouteContributor();

  static const RouteMetadata _adminMetadata = RouteMetadata(
    moduleId: 'admin',
    requiresAuth: true,
    requiresAdmin: true,
    externalDeepLink: false,
  );

  @override
  List<RouteUrlSpec> get routeSpecs => <RouteUrlSpec>[
        _spec(AppRoutePaths.admin, (AdminNavigator n) => n.openAdminHome()),
        _spec(AdminRoutePaths.games, (AdminNavigator n) => n.openGames()),
        _spec(AdminRoutePaths.drafts, (AdminNavigator n) => n.openDrafts()),
        _spec(AdminRoutePaths.recycle, (AdminNavigator n) => n.openRecycle()),
        _spec(AdminRoutePaths.edit, (AdminNavigator n) => n.openArticleEdit()),
        RouteUrlSpec(
          pattern: AdminRoutePaths.editDetail,
          params: <RouteParamSpec<dynamic>>[
            RouteParamSpec<String>(
              name: 'articleId',
              location: ParamLocation.path,
              codec: const StringParamCodec(),
              isRequired: true,
            ),
          ],
          buildInvoker: (RouteServiceLocator locator) {
            final AdminNavigator navigator = locator.get<AdminNavigator>();
            return (RouteArgs args) =>
                navigator.openArticleEdit(articleId: args.get<String>('articleId'));
          },
          metadata: _adminMetadata,
        ),
        _spec(AdminRoutePaths.patch, (AdminNavigator n) => n.openPatch()),
        RouteUrlSpec(
          pattern: AdminRoutePaths.statistics,
          params: <RouteParamSpec<dynamic>>[
            RouteParamSpec<int>(
              name: 'days',
              location: ParamLocation.query,
              codec: const IntParamCodec(),
              defaultValue: 7,
            ),
          ],
          buildInvoker: (RouteServiceLocator locator) {
            final AdminNavigator navigator = locator.get<AdminNavigator>();
            return (RouteArgs args) => navigator.openStatistics(days: args.get<int>('days'));
          },
          metadata: _adminMetadata,
        ),
        _spec(AdminRoutePaths.topics, (AdminNavigator n) => n.openTopics()),
        _spec(AdminRoutePaths.noteAudit, (AdminNavigator n) => n.openNoteAudit()),
        _spec(AdminRoutePaths.activationGenerate, (AdminNavigator n) => n.openActivationGenerate()),
        _spec(AdminRoutePaths.activationList, (AdminNavigator n) => n.openActivationList()),
        _spec(AdminRoutePaths.orders, (AdminNavigator n) => n.openOrders()),
        _spec(AdminRoutePaths.users, (AdminNavigator n) => n.openUsers()),
        _spec(AdminRoutePaths.devices, (AdminNavigator n) => n.openDevices()),
        _spec(AdminRoutePaths.favorites, (AdminNavigator n) => n.openFavorites()),
        _spec(AdminRoutePaths.downloads, (AdminNavigator n) => n.openDownloads()),
        _spec(AdminRoutePaths.person, (AdminNavigator n) => n.openPerson()),
      ];

  static RouteUrlSpec _spec(String pattern, Future<void> Function(AdminNavigator) invoke) {
    return RouteUrlSpec(
      pattern: pattern,
      buildInvoker: (RouteServiceLocator locator) {
        final AdminNavigator navigator = locator.get<AdminNavigator>();
        return (RouteArgs args) => invoke(navigator);
      },
      metadata: _adminMetadata,
    );
  }
}
