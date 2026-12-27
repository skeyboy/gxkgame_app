import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gxk_contracts/gxk_contracts.dart';
import 'package:gxk_mobile/app/app_router.dart';
import 'package:gxk_mobile/app/gxk_mobile_shell.dart';
import 'package:gxk_ui/gxk_ui.dart';

const List<String> _shellPaths = <String>[
  AppRoutePaths.home,
  AppRoutePaths.discoverRank,
  AppRoutePaths.community,
  AppRoutePaths.membershipCheckin,
  AppRoutePaths.me,
  AppRoutePaths.games,
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<AppRouter> pumpShell(WidgetTester tester) async {
    final AppRouter router = AppRouter(modules: () => <AppModule>[_ShellTestModule()]);
    await tester.pumpWidget(
      MaterialApp.router(
        theme: GxkTheme.light(),
        routerConfig: router.config(),
        builder: (BuildContext context, Widget? child) =>
            GxkMobileShell(router: router, child: child),
      ),
    );
    await tester.pumpAndSettle();
    return router;
  }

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

  testWidgets('mobile shell renders 5 tabs and updates selection with route', (
    WidgetTester tester,
  ) async {
    final AppRouter router = await pumpShell(tester);

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byType(NavigationDestination), findsNWidgets(5));
    for (final String label in <String>['首页', '发现', '求资源', '会员', '我的']) {
      expect(find.text(label), findsOneWidget);
    }
    expect(tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex, 0);

    await tester.tap(find.text('会员'));
    await tester.pumpAndSettle();

    expect(router.currentPath, AppRoutePaths.membershipCheckin);
    expect(tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex, 3);

    await tester.tap(find.text('我的'));
    await tester.pumpAndSettle();
    expect(router.currentPath, AppRoutePaths.me);
    expect(tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex, 4);
  });

  testWidgets('non-tab route keeps shell intact and defaults to home tab', (
    WidgetTester tester,
  ) async {
    final AppRouter router = await pumpShell(tester);

    // Do not await navigation: the route transition needs tester.pump to advance.
    router.pushPath(AppRoutePaths.games);
    await tester.pumpAndSettle();

    expect(router.currentPath, AppRoutePaths.games);
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex, 0);
    expect(tester.takeException(), isNull);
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
