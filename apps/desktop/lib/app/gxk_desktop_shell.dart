import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get_it/get_it.dart';
import 'package:gxk_contracts/gxk_contracts.dart';
import 'package:gxk_l10n/gxk_l10n.dart';

/// One permanent first-level destination of the desktop navigation rail.
@immutable
class GxkDesktopNavItem {
  const GxkDesktopNavItem({
    required this.label,
    required this.path,
    required this.prefix,
    required this.icon,
    this.adminOnly = false,
  });

  final String label;
  final String path;

  /// Route prefix used to keep the rail selection in sync with nested routes.
  final String prefix;
  final IconData icon;
  final bool adminOnly;
}

/// Canonical desktop rail destinations (docs/04-desktop-mobile-module-plan.md §2.1).
abstract final class GxkDesktopShellNav {
  static const List<GxkDesktopNavItem> primary = <GxkDesktopNavItem>[
    GxkDesktopNavItem(
      label: '首页',
      path: AppRoutePaths.home,
      prefix: AppRoutePaths.home,
      icon: Icons.home_outlined,
    ),
    GxkDesktopNavItem(
      label: '游戏库',
      path: AppRoutePaths.games,
      prefix: '/games',
      icon: Icons.videogame_asset_outlined,
    ),
    GxkDesktopNavItem(
      label: '发现',
      path: AppRoutePaths.discoverRank,
      prefix: '/discover',
      icon: Icons.explore_outlined,
    ),
    GxkDesktopNavItem(
      label: '社区',
      path: AppRoutePaths.communityNotes,
      prefix: '/community',
      icon: Icons.forum_outlined,
    ),
    GxkDesktopNavItem(
      label: '会员',
      path: AppRoutePaths.membershipCheckin,
      prefix: '/membership',
      icon: Icons.workspace_premium_outlined,
    ),
    GxkDesktopNavItem(
      label: '关于',
      path: AppRoutePaths.systemAbout,
      prefix: '/system',
      icon: Icons.info_outline,
    ),
  ];

  /// Desktop-only administration entry, always the last tab root so hiding it
  /// for non-admins never shifts the indices of [primary].
  static const GxkDesktopNavItem admin = GxkDesktopNavItem(
    label: '管理后台',
    path: AppRoutePaths.admin,
    prefix: AppRoutePaths.admin,
    icon: Icons.admin_panel_settings_outlined,
    adminOnly: true,
  );
}

/// Desktop shell page: an auto_route [AutoTabsRouter] over the first-level
/// rail destinations declared as children of the shell route in [AppRouter].
///
/// - Switching rail destinations calls [TabsRouter.setActiveIndex] — nothing
///   is pushed and each tab keeps its own page state (`IndexedStack`).
/// - Secondary pages (search, game detail, login, ...) are pushed on the root
///   stack above the shell via [AppRouter.push], covering the rail and top bar.
class GxkDesktopShellPage extends StatefulWidget {
  const GxkDesktopShellPage({
    required this.tabRoutes,
    required this.rootRouter,
    this.isAdmin,
    super.key,
  });

  /// [PageRouteInfo]s of the tab roots in [GxkDesktopShellNav] order
  /// (primary destinations followed by admin).
  final List<PageRouteInfo> tabRoutes;

  /// Root stack router used for secondary pages and tab-root interception.
  final RootStackRouter rootRouter;

  /// Admin role flag. When omitted, it is inferred from the current auth
  /// session if `AuthRepository` is registered; otherwise it defaults to false.
  final bool? isAdmin;

  @override
  State<GxkDesktopShellPage> createState() => _GxkDesktopShellPageState();
}

class _GxkDesktopShellPageState extends State<GxkDesktopShellPage> {
  AuthRepository? get _authRepository =>
      GetIt.I.isRegistered<AuthRepository>() ? GetIt.I<AuthRepository>() : null;

  AuthNavigator? get _authNavigator =>
      GetIt.I.isRegistered<AuthNavigator>() ? GetIt.I<AuthNavigator>() : null;

  bool _resolveIsAdmin() {
    final AuthSession? session = _authRepository?.currentSession;
    return session?.user.isAdmin ?? false;
  }

  /// Navigates through the root router so tab roots switch tabs and secondary
  /// routes push above the shell. Unregistered routes degrade to a no-op.
  Future<void> _openPath(String path) => pushRoutePath(widget.rootRouter, path);

  Future<void> _onAccountSelected(String action, TabsRouter tabsRouter) async {
    if (action == 'login') {
      final AuthNavigator? navigator = _authNavigator;
      if (navigator != null) {
        await navigator.openLogin();
      } else {
        await _openPath(AppRoutePaths.login);
      }
      return;
    }
    if (action == 'logout') {
      await _authRepository?.logout();
      if (mounted) {
        setState(() {});
        if (tabsRouter.activeIndex >= GxkDesktopShellNav.primary.length) {
          tabsRouter.setActiveIndex(0);
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return CallbackShortcuts(
      bindings: <ShortcutActivator, VoidCallback>{
        const SingleActivator(LogicalKeyboardKey.keyK, control: true): () =>
            _openPath(AppRoutePaths.search),
        const SingleActivator(LogicalKeyboardKey.keyK, meta: true): () =>
            _openPath(AppRoutePaths.search),
      },
      child: Focus(
        autofocus: true,
        child: AutoTabsRouter(
          routes: widget.tabRoutes,
          builder: (BuildContext context, Widget child) {
            final TabsRouter tabsRouter = AutoTabsRouter.of(context);
            final bool admin = widget.isAdmin ?? _resolveIsAdmin();
            final List<GxkDesktopNavItem> items = <GxkDesktopNavItem>[
              ...GxkDesktopShellNav.primary,
              if (admin) GxkDesktopShellNav.admin,
            ];
            final int selectedIndex = tabsRouter.activeIndex.clamp(0, items.length - 1);
            final String currentPath = widget.rootRouter.currentPath;
            return _buildShell(
              context: context,
              child: child,
              items: items,
              selectedIndex: selectedIndex,
              currentPath: currentPath,
              tabsRouter: tabsRouter,
            );
          },
        ),
      ),
    );
  }

  Widget _buildShell({
    required BuildContext context,
    required Widget child,
    required List<GxkDesktopNavItem> items,
    required int selectedIndex,
    required String currentPath,
    required TabsRouter tabsRouter,
  }) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final bool narrow = constraints.maxWidth < 900;
        return Scaffold(
          body: Row(
            children: <Widget>[
              NavigationRail(
                extended: !narrow,
                minWidth: 64,
                selectedIndex: selectedIndex,
                labelType: narrow ? NavigationRailLabelType.selected : null,
                onDestinationSelected: tabsRouter.setActiveIndex,
                leading: Padding(
                  padding: const EdgeInsets.only(top: 12, bottom: 8),
                  child: Icon(
                    Icons.sports_esports_outlined,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
                destinations: items
                    .map(
                      (GxkDesktopNavItem item) => NavigationRailDestination(
                        icon: Icon(item.icon),
                        label: Text(item.label),
                      ),
                    )
                    .toList(growable: false),
              ),
              const VerticalDivider(width: 1),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    _buildTopBar(
                      context: context,
                      currentPath: currentPath,
                      selectedItem: items[selectedIndex],
                      tabsRouter: tabsRouter,
                      narrow: narrow,
                    ),
                    Expanded(child: child),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildTopBar({
    required BuildContext context,
    required String currentPath,
    required GxkDesktopNavItem selectedItem,
    required TabsRouter tabsRouter,
    required bool narrow,
  }) {
    final ThemeData theme = Theme.of(context);
    final bool signedIn = _authRepository?.currentSession != null;
    final String shortcutHint = theme.platform == TargetPlatform.macOS ? '⌘K' : 'Ctrl+K';

    return Container(
      height: 56,
      padding: EdgeInsets.symmetric(horizontal: narrow ? 12 : 20),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: theme.colorScheme.outlineVariant)),
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Text(
              _titleFor(currentPath, selectedItem),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
          TextButton.icon(
            onPressed: () => _openPath(AppRoutePaths.search),
            icon: const Icon(Icons.search_rounded, size: 20),
            label: Text(narrow ? '搜索' : '全局搜索'),
          ),
          if (!narrow) ...<Widget>[
            const SizedBox(width: 6),
            Text(shortcutHint, style: theme.textTheme.labelSmall),
            const SizedBox(width: 12),
          ],
          TextButton.icon(
            onPressed: () => _onAccountSelected(signedIn ? 'logout' : 'login', tabsRouter),
            icon: Icon(Icons.account_circle_outlined, color: theme.colorScheme.primary),
            label: Text(signedIn ? t.nav.logout : t.nav.login),
          ),
        ],
      ),
    );
  }

  String _titleFor(String path, GxkDesktopNavItem selectedItem) {
    if (path == AppRoutePaths.search) return '全局搜索';
    if (path == AppRoutePaths.login) return t.nav.login;
    return selectedItem.label;
  }
}
