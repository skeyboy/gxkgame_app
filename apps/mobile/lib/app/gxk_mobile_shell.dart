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
  /// `/community` (求资源留言 Tab) is owned by the community module; replace it
  /// with an `AppRoutePaths` constant once that path is added to the contracts.
  static const String community = '/community';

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
      path: community,
      prefix: community,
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

/// Mobile shell: safe-area-aware bottom [NavigationBar] with 5 tabs and the
/// root router content as its body.
///
/// [router] is the same [RootStackRouter] handed to `MaterialApp.router`; the
/// shell does not alter `bootstrap()` or the module route table. A
/// [StackRouterScope] is provided around the shell so `context.router` works
/// even though `MaterialApp.router`'s builder sits above the root `Router`.
class GxkMobileShell extends StatelessWidget {
  const GxkMobileShell({required this.router, this.child, super.key});

  final RootStackRouter router;

  /// Routed content supplied by `MaterialApp.router`; falls back to
  /// [AutoRouter] when the shell is embedded under a route directly.
  final Widget? child;

  Future<void> _openPath(BuildContext context, String path) async {
    final StackRouter router = context.router;
    final List<RouteMatch>? matches = router.matcher.match(path);
    if (matches == null || matches.isEmpty) return;
    await router.push<void>(PageRouteInfo.fromMatch(matches.first), onFailure: (_) {});
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: router,
      builder: (BuildContext context, Widget? _) {
        final int selectedIndex = _selectedIndex(router.currentPath);
        return StackRouterScope(
          controller: router,
          stateHash: router.stateHash,
          child: Builder(
            builder: (BuildContext scopedContext) => Scaffold(
              body: SafeArea(top: false, bottom: false, child: child ?? const AutoRouter()),
              bottomNavigationBar: SafeArea(
                child: NavigationBar(
                  selectedIndex: selectedIndex,
                  onDestinationSelected: (int index) =>
                      _openPath(scopedContext, GxkMobileShellNav.tabs[index].path),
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
            ),
          ),
        );
      },
    );
  }
}

int _selectedIndex(String path) {
  int bestIndex = 0;
  int bestLength = -1;
  final List<GxkMobileTabItem> tabs = GxkMobileShellNav.tabs;
  for (int i = 0; i < tabs.length; i++) {
    final String prefix = tabs[i].prefix;
    if ((path == prefix || path.startsWith('$prefix/')) && prefix.length > bestLength) {
      bestIndex = i;
      bestLength = prefix.length;
    }
  }
  return bestIndex;
}
