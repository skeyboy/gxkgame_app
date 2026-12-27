import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gxk_contracts/gxk_contracts.dart';
import 'package:gxk_desktop/app/app_router.dart';
import 'package:gxk_desktop/app/gxk_desktop_shell.dart';
import 'package:gxk_ui/gxk_ui.dart';

const List<String> _shellPaths = <String>[
  AppRoutePaths.home,
  AppRoutePaths.games,
  AppRoutePaths.discoverRank,
  AppRoutePaths.communityNotes,
  AppRoutePaths.membershipCheckin,
  AppRoutePaths.systemAbout,
  AppRoutePaths.admin,
  AppRoutePaths.search,
  AppRoutePaths.login,
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  AppRouter createRouter() => AppRouter(modules: () => <AppModule>[_ShellTestModule()]);

  Future<AppRouter> pumpShell(
    WidgetTester tester, {
    bool? isAdmin,
    Size surfaceSize = const Size(1280, 800),
  }) async {
    tester.view.physicalSize = surfaceSize;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final AppRouter router = createRouter();
    await tester.pumpWidget(
      MaterialApp.router(
        theme: GxkTheme.light(),
        routerConfig: router.config(),
        builder: (BuildContext context, Widget? child) =>
            GxkDesktopShell(router: router, child: child, isAdmin: isAdmin),
      ),
    );
    await tester.pumpAndSettle();
    return router;
  }

  test('primary rail exposes six canonical destinations', () {
    expect(GxkDesktopShellNav.primary, hasLength(6));
    expect(GxkDesktopShellNav.primary.map((GxkDesktopNavItem item) => item.path).toList(), <String>[
      AppRoutePaths.home,
      AppRoutePaths.games,
      AppRoutePaths.discoverRank,
      AppRoutePaths.communityNotes,
      AppRoutePaths.membershipCheckin,
      AppRoutePaths.systemAbout,
    ]);
    expect(GxkDesktopShellNav.admin.path, AppRoutePaths.admin);
    expect(GxkDesktopShellNav.admin.adminOnly, isTrue);
  });

  testWidgets('desktop shell renders 6 rail items, top bar and navigates', (
    WidgetTester tester,
  ) async {
    final AppRouter router = await pumpShell(tester);

    expect(find.byType(NavigationRail), findsOneWidget);
    expect(tester.widget<NavigationRail>(find.byType(NavigationRail)).destinations.length, 6);
    for (final String label in <String>['首页', '游戏库', '发现', '社区', '会员', '关于']) {
      expect(
        find.descendant(of: find.byType(NavigationRail), matching: find.text(label)),
        findsOneWidget,
      );
    }
    expect(find.text('全局搜索'), findsOneWidget);
    expect(find.widgetWithText(TextButton, '登录'), findsOneWidget);
    expect(router.currentPath, AppRoutePaths.home);

    await tester.tap(find.text('发现'));
    await tester.pumpAndSettle();

    expect(router.currentPath, AppRoutePaths.discoverRank);
    expect(tester.widget<NavigationRail>(find.byType(NavigationRail)).selectedIndex, 2);
  });

  testWidgets('admin entry is shown only when isAdmin is true', (WidgetTester tester) async {
    await pumpShell(tester, isAdmin: true);

    expect(tester.widget<NavigationRail>(find.byType(NavigationRail)).destinations.length, 7);
    expect(find.text('管理后台'), findsOneWidget);

    await pumpShell(tester, isAdmin: false);
    expect(tester.widget<NavigationRail>(find.byType(NavigationRail)).destinations.length, 6);
    expect(find.text('管理后台'), findsNothing);
  });

  testWidgets('Ctrl+K shortcut and search button open /search', (WidgetTester tester) async {
    final AppRouter router = await pumpShell(tester);

    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyK);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pumpAndSettle();
    expect(router.currentPath, AppRoutePaths.search);

    await tester.tap(find.text('首页'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('全局搜索'));
    await tester.pumpAndSettle();
    expect(router.currentPath, AppRoutePaths.search);
  });

  testWidgets('account menu degrades safely without AuthNavigator', (WidgetTester tester) async {
    final AppRouter router = await pumpShell(tester);

    final Finder accountButton = find.widgetWithText(TextButton, '登录');
    expect(accountButton, findsOneWidget);

    await tester.tap(accountButton);
    await tester.pumpAndSettle();
    expect(router.currentPath, AppRoutePaths.login);
  });

  testWidgets('narrow window keeps the persistent rail without overflow', (
    WidgetTester tester,
  ) async {
    final AppRouter router = await pumpShell(tester, surfaceSize: const Size(640, 800));

    expect(tester.takeException(), isNull);
    expect(find.byType(NavigationRail), findsOneWidget);
    expect(tester.widget<NavigationRail>(find.byType(NavigationRail)).destinations.length, 6);

    await tester.tap(find.byIcon(Icons.videogame_asset_outlined));
    await tester.pumpAndSettle();
    expect(router.currentPath, AppRoutePaths.games);
  });
}

class _ShellTestModule implements AppModule {
  @override
  String get moduleId => 'shell_test';

  @override
  RouteContributor get routeContributor => const _NoopRouteContributor();

  @override
  List<AutoRoute> get routes => _shellPaths
      .map(
        (String path) => AutoRoute(
          path: path,
          page: PageInfo.builder(
            _routeName(path),
            builder: (BuildContext context, RouteData data) => Center(child: Text('route:$path')),
          ),
        ),
      )
      .toList(growable: false);
}

String _routeName(String path) => 'ShellTest${path.replaceAll('/', '_').replaceAll(':', '')}';


class _NoopRouteContributor implements RouteContributor {
  const _NoopRouteContributor();

  @override
  List<RouteUrlSpec> get routeSpecs => const <RouteUrlSpec>[];
}
