import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gxk_contracts/gxk_contracts.dart';
import 'package:gxk_desktop/app/app_router.dart';
import 'package:gxk_desktop/app/gxk_desktop_shell.dart';
import 'package:gxk_ui/gxk_ui.dart';

const List<String> _tabPaths = <String>[
  AppRoutePaths.home,
  AppRoutePaths.games,
  AppRoutePaths.discoverRank,
  AppRoutePaths.communityNotes,
  AppRoutePaths.membershipCheckin,
  AppRoutePaths.systemAbout,
  AppRoutePaths.admin,
];

const List<String> _secondaryPaths = <String>[
  AppRoutePaths.search,
  AppRoutePaths.login,
  AppRoutePaths.hotRank,
  '/games/42',
  AppRoutePaths.settings,
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  AppRouter createRouter({bool? isAdmin}) => AppRouter(
        modules: () => <AppModule>[_ShellTestModule()],
        isAdmin: isAdmin,
      );

  Future<AppRouter> pumpShell(
    WidgetTester tester, {
    bool? isAdmin,
    Size surfaceSize = const Size(1280, 800),
  }) async {
    tester.view.physicalSize = surfaceSize;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final AppRouter router = createRouter(isAdmin: isAdmin);
    await tester.pumpWidget(
      MaterialApp.router(
        theme: GxkTheme.light(),
        routerConfig: router.config(),
      ),
    );
    await tester.pumpAndSettle();
    return router;
  }

  Finder railLabel(String label) => find.descendant(
        of: find.byType(NavigationRail),
        matching: find.text(label),
      );

  int selectedRail(WidgetTester tester) =>
      tester.widget<NavigationRail>(find.byType(NavigationRail)).selectedIndex ?? -1;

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

  testWidgets('rail taps switch the AutoTabsRouter in place without pushing routes', (
    WidgetTester tester,
  ) async {
    final AppRouter router = await pumpShell(tester);

    expect(find.byType(NavigationRail), findsOneWidget);
    expect(tester.widget<NavigationRail>(find.byType(NavigationRail)).destinations.length, 6);
    for (final String label in <String>['首页', '游戏库', '发现', '社区', '会员', '关于']) {
      expect(railLabel(label), findsOneWidget);
    }
    expect(find.widgetWithText(TextButton, '全局搜索'), findsOneWidget);
    expect(find.widgetWithText(TextButton, '登录'), findsOneWidget);
    expect(router.currentPath, AppRoutePaths.home);
    expect(selectedRail(tester), 0);
    expect(find.text('page:/'), findsOneWidget);

    for (final (int index, String label) in <(int, String)>[
      (1, '游戏库'),
      (2, '发现'),
      (3, '社区'),
      (4, '会员'),
      (5, '关于'),
      (0, '首页'),
    ]) {
      await tester.tap(railLabel(label));
      await tester.pumpAndSettle();

      expect(router.stack, hasLength(1), reason: 'switching to $label must not push');
      expect(router.currentPath, _tabPaths[index], reason: 'tab $label');
      expect(selectedRail(tester), index, reason: 'tab $label');
      expect(find.byType(NavigationRail), findsOneWidget, reason: 'tab $label keeps the rail');
      expect(find.text('page:${_tabPaths[index]}'), findsOneWidget, reason: 'tab $label body');
    }
  });

  testWidgets('admin entry is shown only when isAdmin is true', (WidgetTester tester) async {
    final AppRouter router = await pumpShell(tester, isAdmin: true);

    expect(tester.widget<NavigationRail>(find.byType(NavigationRail)).destinations.length, 7);
    expect(railLabel('管理后台'), findsOneWidget);
    expect(router.tabRouteNames, hasLength(7));

    await tester.tap(railLabel('管理后台'));
    await tester.pumpAndSettle();
    expect(router.stack, hasLength(1));
    expect(router.currentPath, AppRoutePaths.admin);
    expect(selectedRail(tester), 6);

    await pumpShell(tester, isAdmin: false);
    expect(tester.widget<NavigationRail>(find.byType(NavigationRail)).destinations.length, 6);
    expect(railLabel('管理后台'), findsNothing);
  });

  testWidgets('secondary pages cover the shell and hide the rail', (WidgetTester tester) async {
    final AppRouter router = await pumpShell(tester);

    for (final String secondary in _secondaryPaths) {
      // Do not await navigation: the route transition needs tester.pump to advance.
      router.pushPath(secondary);
      await tester.pumpAndSettle();

      expect(router.currentPath, secondary);
      expect(router.stack, hasLength(2), reason: '$secondary is pushed above the shell');
      expect(find.byType(NavigationRail), findsNothing, reason: '$secondary must cover the rail');
      expect(find.text('page:$secondary'), findsOneWidget);
      expect(find.text('page:/'), findsNothing);
      expect(tester.takeException(), isNull);

      router.pop();
      await tester.pumpAndSettle();
      expect(router.currentPath, AppRoutePaths.home);
      expect(find.byType(NavigationRail), findsOneWidget, reason: 'popping $secondary restores rail');
      expect(selectedRail(tester), 0);
    }
  });

  testWidgets('returning from a secondary page keeps the tab that opened it', (
    WidgetTester tester,
  ) async {
    final AppRouter router = await pumpShell(tester);

    await tester.tap(railLabel('发现'));
    await tester.pumpAndSettle();
    expect(router.currentPath, AppRoutePaths.discoverRank);

    router.pushPath(AppRoutePaths.search);
    await tester.pumpAndSettle();
    expect(find.byType(NavigationRail), findsNothing);

    router.pop();
    await tester.pumpAndSettle();
    expect(router.currentPath, AppRoutePaths.discoverRank);
    expect(find.byType(NavigationRail), findsOneWidget);
    expect(selectedRail(tester), 2);
  });

  testWidgets('a tab-root push switches tab instead of stacking a second shell', (
    WidgetTester tester,
  ) async {
    final AppRouter router = await pumpShell(tester);

    router.pushPath(AppRoutePaths.games);
    await tester.pumpAndSettle();
    expect(router.stack, hasLength(1));
    expect(router.currentPath, AppRoutePaths.games);
    expect(selectedRail(tester), 1);
    expect(find.byType(NavigationRail), findsOneWidget);

    // From a secondary page, navigating to a tab root returns to the shell and
    // selects that tab.
    router.pushPath(AppRoutePaths.search);
    await tester.pumpAndSettle();
    expect(find.byType(NavigationRail), findsNothing);

    router.pushPath(AppRoutePaths.communityNotes);
    await tester.pumpAndSettle();
    expect(router.stack, hasLength(1));
    expect(router.currentPath, AppRoutePaths.communityNotes);
    expect(selectedRail(tester), 3);
    expect(find.byType(NavigationRail), findsOneWidget);
  });

  testWidgets('Ctrl+K shortcut and search button open /search', (WidgetTester tester) async {
    final AppRouter router = await pumpShell(tester);

    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyK);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pumpAndSettle();
    expect(router.currentPath, AppRoutePaths.search);

    // Secondary pages cover the shell: pop back before tapping a rail item.
    router.pop();
    await tester.pumpAndSettle();
    await tester.tap(railLabel('首页'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, '全局搜索'));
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
  List<AutoRoute> get routes => <String>[..._tabPaths, ..._secondaryPaths]
      .map(
        (String path) => AutoRoute(
          path: path,
          page: PageInfo.builder(
            _routeName(path),
            builder: (BuildContext context, RouteData data) => Center(child: Text('page:$path')),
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
