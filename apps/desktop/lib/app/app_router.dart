import 'package:auto_route/auto_route.dart';
import 'package:flutter/widgets.dart';
import 'package:gxk_contracts/gxk_contracts.dart';
import 'package:gxk_desktop/app/gxk_desktop_shell.dart';

/// App-wide root router assembled from every [AppModule] registered in DI.
///
/// The router instance is created *before* dependency injection runs (feature
/// modules resolve `RootStackRouter` from GetIt while they register), but the
/// route table itself is built lazily on first access, once all modules exist.
///
/// Desktop layout uses auto_route nested tabs (same mechanism as mobile): the
/// home route (`/`) is a shell page whose children are the first-level rail
/// destinations ([GxkDesktopShellNav.primary] plus the conditional admin tab).
/// All other module routes stay top-level and are pushed above the shell.
class AppRouter extends RootStackRouter {
  AppRouter({required List<AppModule> Function() modules, this.isAdmin})
      : _modules = modules;

  final List<AppModule> Function() _modules;

  /// Optional admin role flag forwarded to the shell page. When omitted, the
  /// shell infers it from the current auth session.
  final bool? isAdmin;

  /// auto_route page name of the shell route.
  static const String shellRouteName = 'GxkDesktopShellRoute';

  late final _DesktopRouteLayout _layout = _buildLayout();

  /// Module ids in merge order — used by diagnostics and tests.
  List<String> get moduleIds =>
      _modules().map((AppModule module) => module.moduleId).toList(growable: false);

  /// Page names of the tab roots, in [GxkDesktopShellNav] order.
  List<String> get tabRouteNames => _layout.tabRouteNames;

  @override
  List<AutoRoute> get routes => _layout.routes;

  /// Tab roots switch the active tab instead of pushing a second shell.
  ///
  /// Module navigators stay platform-agnostic: they still call `push(route)`
  /// for their own generated page or `pushRoutePath` with a canonical path.
  /// On desktop those pushes are funnelled here: a tab root pops back to the
  /// shell (if a secondary page is open) and switches the tab; everything else
  /// is a normal push above the shell.
  @override
  Future<T?> push<T extends Object?>(PageRouteInfo route, {OnNavigationFailure? onFailure}) {
    final int tabIndex = _tabIndexFor(route);
    if (tabIndex >= 0) return _selectTab<T>(tabIndex);
    return super.push<T>(route, onFailure: onFailure);
  }

  /// Same tab-root interception for string-path navigation.
  @override
  Future<T?> pushPath<T extends Object?>(
    String path, {
    bool includePrefixMatches = false,
    OnNavigationFailure? onFailure,
  }) {
    final String normalized = path.split('?').first;
    final int tabIndex = _desktopTabPaths
        .indexWhere((String tabPath) => tabPath == normalized);
    if (tabIndex >= 0) return _selectTab<T>(tabIndex);
    return super.pushPath<T>(
      path,
      includePrefixMatches: includePrefixMatches,
      onFailure: onFailure,
    );
  }

  _DesktopRouteLayout _buildLayout() {
    final List<AutoRoute> flat = _modules()
        .expand((AppModule module) => module.routes)
        .toList(growable: false);
    final Map<String, AutoRoute> byPath = <String, AutoRoute>{
      for (final AutoRoute route in flat) route.path: route,
    };
    final Set<String> tabPaths = _desktopTabPaths.toSet();

    final List<AutoRoute> children = <AutoRoute>[];
    final List<String> tabNames = <String>[];
    for (int index = 0; index < _desktopTabPaths.length; index++) {
      final String tabPath = _desktopTabPaths[index];
      final AutoRoute? source = byPath[tabPath];
      if (source == null) {
        throw StateError('Desktop tab root $tabPath is not registered by any AppModule');
      }
      tabNames.add(source.name);
      children.add(
        AutoRoute(
          page: source.page,
          path: tabPath == AppRoutePaths.home ? '' : tabPath.substring(1),
          initial: index == 0,
        ),
      );
    }

    final List<PageRouteInfo> tabRoutes = <PageRouteInfo>[
      for (final String name in tabNames) PageRouteInfo(name),
    ];
    final AutoRoute shell = AutoRoute(
      path: AppRoutePaths.home,
      initial: true,
      page: PageInfo.builder(
        shellRouteName,
        builder: (BuildContext context, RouteData data) => GxkDesktopShellPage(
          tabRoutes: tabRoutes,
          rootRouter: this,
          isAdmin: isAdmin,
        ),
      ),
      children: children,
    );

    return _DesktopRouteLayout(
      routes: <AutoRoute>[
        shell,
        ...flat.where((AutoRoute route) => !tabPaths.contains(route.path)),
      ],
      tabRouteNames: tabNames,
    );
  }

  int _tabIndexFor(PageRouteInfo route) {
    if (route.routeName == shellRouteName) {
      // Deep-link style resolution of a tab path yields the shell route with a
      // single initial child, e.g. `/games` → Shell(GamesRoute); `/games/hot`
      // stays a flat secondary route.
      final List<PageRouteInfo>? children = route.initialChildren;
      if (children == null || children.length != 1) return -1;
      return tabRouteNames.indexOf(children.first.routeName);
    }
    return tabRouteNames.indexOf(route.routeName);
  }

  Future<T?> _selectTab<T>(int index) async {
    final TabsRouter? tabsRouter = innerRouterOf<TabsRouter>(shellRouteName);
    if (tabsRouter == null) return null;
    if (canPop()) popUntilRoot();
    tabsRouter.setActiveIndex(index);
    return null;
  }
}

/// Canonical tab roots in navigation-rail order (admin last, visible only to
/// administrators). Kept as a top-level list so [AppRouter.pushPath] can
/// intercept both generated-route and string-path navigation.
final List<String> _desktopTabPaths = <String>[
  ...GxkDesktopShellNav.primary.map((GxkDesktopNavItem item) => item.path),
  GxkDesktopShellNav.admin.path,
];

class _DesktopRouteLayout {
  const _DesktopRouteLayout({required this.routes, required this.tabRouteNames});

  final List<AutoRoute> routes;
  final List<String> tabRouteNames;
}
