import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:gxk_contracts/gxk_contracts.dart';

/// One bottom tab of the mobile shell.
@immutable
class GxkMobileTabItem {
  const GxkMobileTabItem({
    required this.label,
    required this.path,
    required this.prefix,
    required this.icon,
    required this.selectedIcon,
  });

  final String label;
  final String path;

  /// Route prefix used to keep the selected tab in sync with nested routes.
  final String prefix;
  final IconData icon;
  final IconData selectedIcon;
}

/// Canonical mobile bottom tabs (docs/04-desktop-mobile-module-plan.md §2.2).
/// No administration entry exists on mobile.
abstract final class GxkMobileShellNav {
  static const List<GxkMobileTabItem> tabs = <GxkMobileTabItem>[
    GxkMobileTabItem(
      label: '首页',
      path: AppRoutePaths.home,
      prefix: AppRoutePaths.home,
      icon: Icons.home_outlined,
      selectedIcon: Icons.home,
    ),
    GxkMobileTabItem(
      label: '发现',
      path: AppRoutePaths.discoverRank,
      prefix: '/discover',
      icon: Icons.explore_outlined,
      selectedIcon: Icons.explore,
    ),
    GxkMobileTabItem(
      label: '求资源',
      path: AppRoutePaths.community,
      prefix: AppRoutePaths.community,
      icon: Icons.chat_bubble_outline,
      selectedIcon: Icons.chat_bubble,
    ),
    GxkMobileTabItem(
      label: '会员',
      path: AppRoutePaths.membershipCheckin,
      prefix: '/membership',
      icon: Icons.workspace_premium_outlined,
      selectedIcon: Icons.workspace_premium,
    ),
    GxkMobileTabItem(
      label: '我的',
      path: AppRoutePaths.me,
      prefix: AppRoutePaths.me,
      icon: Icons.person_outline,
      selectedIcon: Icons.person,
    ),
  ];
}

/// Mobile shell page: an auto_route [AutoTabsRouter] over the five tab roots.
///
/// The five routes are declared as children of the shell route in the app
/// router ([AppRouter]), so:
/// - switching tabs calls [TabsRouter.setActiveIndex] — nothing is pushed and
///   each tab keeps its own state (`IndexedStack`);
/// - every secondary page (game detail, settings, login, ...) is pushed on the
///   root stack above the shell, so it takes the full viewport and covers the
///   bottom bar — no manual show/hide logic is needed.
class GxkMobileShellPage extends StatelessWidget {
  const GxkMobileShellPage({required this.tabRoutes, super.key});

  /// [PageRouteInfo]s of the five tab roots, in [GxkMobileShellNav.tabs] order.
  final List<PageRouteInfo> tabRoutes;

  @override
  Widget build(BuildContext context) {
    return AutoTabsRouter(
      routes: tabRoutes,
      builder: (BuildContext context, Widget child) {
        final TabsRouter tabsRouter = AutoTabsRouter.of(context);
        return Scaffold(
          body: SafeArea(top: false, bottom: false, child: child),
          bottomNavigationBar: SafeArea(
            child: NavigationBar(
              selectedIndex: tabsRouter.activeIndex,
              onDestinationSelected: tabsRouter.setActiveIndex,
              destinations: GxkMobileShellNav.tabs
                  .map(
                    (GxkMobileTabItem tab) => NavigationDestination(
                      icon: Icon(tab.icon),
                      selectedIcon: Icon(tab.selectedIcon),
                      label: tab.label,
                      // Shell sits outside the router's Overlay; disable long-press tooltips.
                      tooltip: '',
                    ),
                  )
                  .toList(growable: false),
            ),
          ),
        );
      },
    );
  }
}
