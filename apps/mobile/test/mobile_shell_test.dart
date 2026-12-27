import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gxk_contracts/gxk_contracts.dart';
import 'package:gxk_mobile/app/app_router.dart';
import 'package:gxk_mobile/app/gxk_mobile_shell.dart';
import 'package:gxk_ui/gxk_ui.dart';

const List<String> _tabPaths = <String>[
  AppRoutePaths.home,
  AppRoutePaths.discoverRank,
  AppRoutePaths.community,
  AppRoutePaths.membershipCheckin,
  AppRoutePaths.me,
];

const List<String> _secondaryPaths = <String>[
  AppRoutePaths.games,
  AppRoutePaths.login,
  AppRoutePaths.settings,
  AppRoutePaths.meFavorites,
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<AppRouter> pumpShell(WidgetTester tester) async {
    final AppRouter router = AppRouter(modules: () => <AppModule>[_ShellTestModule()]);
    await tester.pumpWidget(
      MaterialApp.router(
        theme: GxkTheme.light(),
        routerConfig: router.config(),
      ),
    );
    await tester.pumpAndSettle();
    return router;
  }

  int selectedTab(WidgetTester tester) =>
      tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex;

  test('bottom bar exposes five canonical tabs and no admin path', () {
    expect(GxkMobileShellNav.tabs, hasLength(5));
    expect(GxkMobileShellNav.tabs.map((GxkMobileTabItem tab) => tab.path).toList(), <String>[
      AppRoutePaths.home,
      AppRoutePaths.discoverRank,
      AppRoutePaths.community,
      AppRoutePaths.membershipCheckin,
      AppRoutePaths.me,
    ]);
    expect(GxkMobileShellNav.tabs.map((GxkMobileTabItem tab) => tab.label).toList(), <String>[
      '首页',
      '发现',
      '求资源',
      '会员',
      '我的',
    ]);
    expect(
      GxkMobileShellNav.tabs.any((GxkMobileTabItem tab) => tab.path == AppRoutePaths.admin),
      isFalse,
    );
  });

  testWidgets('tab taps switch the AutoTabsRouter in place without pushing routes', (
    WidgetTester tester,
  ) async {
    final AppRouter router = await pumpShell(tester);

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byType(NavigationDestination), findsNWidgets(5));
    for (final String label in <String>['首页', '发现', '求资源', '会员', '我的']) {
      expect(find.text(label), findsOneWidget);
    }
    expect(selectedTab(tester), 0);
    expect(find.text('page:/'), findsOneWidget);

    for (final (int index, String label) in <(int, String)>[
      (1, '发现'),
      (2, '求资源'),
      (3, '会员'),
      (4, '我的'),
      (0, '首页'),
    ]) {
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();

      expect(router.stack, hasLength(1), reason: 'switching to $label must not push');
      expect(router.currentPath, _tabPaths[index], reason: 'tab $label');
      expect(selectedTab(tester), index, reason: 'tab $label');
      expect(find.byType(NavigationBar), findsOneWidget, reason: 'tab $label keeps the bar');
      expect(find.text('page:${_tabPaths[index]}'), findsOneWidget, reason: 'tab $label body');
    }
  });

  testWidgets('secondary pages cover the shell and hide the bottom bar', (
    WidgetTester tester,
  ) async {
    final AppRouter router = await pumpShell(tester);

    for (final String secondary in _secondaryPaths) {
      // Do not await navigation: the route transition needs tester.pump to advance.
      router.pushPath(secondary);
      await tester.pumpAndSettle();

      expect(router.currentPath, secondary);
      expect(router.stack, hasLength(2), reason: '$secondary is pushed above the shell');
      expect(find.byType(NavigationBar), findsNothing, reason: '$secondary must cover the tab bar');
      expect(find.text('page:$secondary'), findsOneWidget);
      expect(find.text('page:/'), findsNothing);
      expect(tester.takeException(), isNull);

      router.pop();
      await tester.pumpAndSettle();
      expect(router.currentPath, AppRoutePaths.home);
      expect(find.byType(NavigationBar), findsOneWidget, reason: 'popping $secondary restores the bar');
      expect(selectedTab(tester), 0);
    }
  });

  testWidgets('returning from a secondary page keeps the tab that opened it', (
    WidgetTester tester,
  ) async {
    final AppRouter router = await pumpShell(tester);

    await tester.tap(find.text('发现'));
    await tester.pumpAndSettle();
    expect(router.currentPath, AppRoutePaths.discoverRank);

    router.pushPath(AppRoutePaths.games);
    await tester.pumpAndSettle();
    expect(find.byType(NavigationBar), findsNothing);

    router.pop();
    await tester.pumpAndSettle();
    expect(router.currentPath, AppRoutePaths.discoverRank);
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(selectedTab(tester), 1);
  });

  testWidgets('a tab-root push switches tab instead of stacking a second shell', (
    WidgetTester tester,
  ) async {
    final AppRouter router = await pumpShell(tester);

    router.pushPath(AppRoutePaths.me);
    await tester.pumpAndSettle();
    expect(router.stack, hasLength(1));
    expect(router.currentPath, AppRoutePaths.me);
    expect(selectedTab(tester), 4);
    expect(find.byType(NavigationBar), findsOneWidget);

    // From a secondary page, navigating to a tab root returns to the shell and
    // selects that tab.
    router.pushPath(AppRoutePaths.games);
    await tester.pumpAndSettle();
    expect(find.byType(NavigationBar), findsNothing);

    router.pushPath(AppRoutePaths.community);
    await tester.pumpAndSettle();
    expect(router.stack, hasLength(1));
    expect(router.currentPath, AppRoutePaths.community);
    expect(selectedTab(tester), 2);
    expect(find.byType(NavigationBar), findsOneWidget);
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
