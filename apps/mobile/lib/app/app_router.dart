import 'package:auto_route/auto_route.dart';
import 'package:flutter/widgets.dart';
import 'package:gxk_contracts/gxk_contracts.dart';
import 'package:gxk_mobile/app/gxk_mobile_shell.dart';

/// App-wide root router assembled from every [AppModule] registered in DI.
///
/// The router instance is created *before* dependency injection runs (feature
/// modules resolve `RootStackRouter` from GetIt while they register), but the
/// route table itself is built lazily on first access, once all modules exist.
///
/// Mobile layout uses auto_route nested tabs: the home route (`/`) is a shell
/// page whose children are the five tab roots ([GxkMobileShellNav.tabs]); all
/// other module routes stay top-level and are pushed above the shell, covering
/// the bottom bar. Desktop keeps its flat route table (see `apps/desktop`).
class AppRouter extends RootStackRouter {
  AppRouter({required List<AppModule> Function() modules}) : _modules = modules;

  final List<AppModule> Function() _modules;

  /// auto_route page name of the shell route.
  static const String shellRouteName = 'GxkMobileShellRoute';

  late final _MobileRouteLayout _layout = _buildLayout();

  /// Module ids in merge order — used by diagnostics and tests.
  List<String> get moduleIds =>
      _modules().map((AppModule module) => module.moduleId).toList(growable: false);

  /// Page names of the five tab roots, in [GxkMobileShellNav.tabs] order.
  List<String> get tabRouteNames => _layout.tabRouteNames;

  @override
  List<AutoRoute> get routes => _layout.routes;

  /// Tab roots switch the active tab instead of pushing a second shell.
  ///
  /// Module navigators stay platform-agnostic: they still call `push(route)`
  /// for their own generated page or `pushRoutePath` with a canonical path.
  /// On mobile those pushes are funnelled here: a tab root pops back to the
  /// shell (if a secondary page is open) and switches the tab; everything else
  /// is a normal push above the shell (full-screen, no bottom bar).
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
    final int tabIndex = GxkMobileShellNav.tabs
        .indexWhere((GxkMobileTabItem tab) => tab.path == normalized);
    if (tabIndex >= 0) return _selectTab<T>(tabIndex);
    return super.pushPath<T>(
      path,
      includePrefixMatches: includePrefixMatches,
      onFailure: onFailure,
    );
  }

  _MobileRouteLayout _buildLayout() {
    final List<AutoRoute> flat = _modules()
        .expand((AppModule module) => module.routes)
        .toList(growable: false);
    final Map<String, AutoRoute> byPath = <String, AutoRoute>{
      for (final AutoRoute route in flat) route.path: route,
    };
    final Set<String> tabPaths = <String>{
      for (final GxkMobileTabItem tab in GxkMobileShellNav.tabs) tab.path,
    };

    final List<AutoRoute> children = <AutoRoute>[];
    final List<String> tabNames = <String>[];
    for (int index = 0; index < GxkMobileShellNav.tabs.length; index++) {
      final String tabPath = GxkMobileShellNav.tabs[index].path;
      final AutoRoute? source = byPath[tabPath];
      if (source == null) {
        throw StateError('Mobile tab root $tabPath is not registered by any AppModule');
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
        builder: (BuildContext context, RouteData data) =>
            GxkMobileShellPage(tabRoutes: tabRoutes),
      ),
      children: children,
    );

    return _MobileRouteLayout(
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
      // single initial child, e.g. `/me` → Shell(MeRoute); `/me/favorites`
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

class _MobileRouteLayout {
  const _MobileRouteLayout({required this.routes, required this.tabRouteNames});

  final List<AutoRoute> routes;
  final List<String> tabRouteNames;
}
