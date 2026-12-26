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

  /// Desktop-only administration entry. Role resolution is reserved for the
  /// future admin module: `AuthRepository.currentSession?.user.isAdmin` can be
  /// passed through [GxkDesktopShell.isAdmin] once that module is registered.
  static const GxkDesktopNavItem admin = GxkDesktopNavItem(
    label: '管理后台',
    path: AppRoutePaths.admin,
    prefix: AppRoutePaths.admin,
    icon: Icons.admin_panel_settings_outlined,
    adminOnly: true,
  );
}

/// Desktop shell: persistent left [NavigationRail], top search/title/account
/// bar, and the root router content as its body.
///
/// [router] is the same [RootStackRouter] handed to `MaterialApp.router`; the
/// shell does not alter `bootstrap()` or the module route table. A
/// [StackRouterScope] is provided around the shell so `context.router` works
/// even though `MaterialApp.router`'s builder sits above the root `Router`.
class GxkDesktopShell extends StatefulWidget {
  const GxkDesktopShell({required this.router, this.child, this.isAdmin, super.key});

  final RootStackRouter router;

  /// Routed content supplied by `MaterialApp.router`; falls back to
  /// [AutoRouter] when the shell is embedded under a route directly.
  final Widget? child;

  /// Admin role flag. When omitted, it is inferred from the current auth
  /// session if `AuthRepository` is registered; otherwise it defaults to false.
  final bool? isAdmin;

  @override
  State<GxkDesktopShell> createState() => _GxkDesktopShellState();
}

class _GxkDesktopShellState extends State<GxkDesktopShell> {
  AuthRepository? get _authRepository =>
      GetIt.I.isRegistered<AuthRepository>() ? GetIt.I<AuthRepository>() : null;

  AuthNavigator? get _authNavigator =>
      GetIt.I.isRegistered<AuthNavigator>() ? GetIt.I<AuthNavigator>() : null;

  bool _resolveIsAdmin() {
    final AuthSession? session = _authRepository?.currentSession;
    return session?.user.isAdmin ?? false;
  }

  /// Navigates by canonical path without coupling the shell to generated route
  /// classes. Unregistered routes degrade silently while modules are added.
  Future<void> _openPath(BuildContext context, String path) async {
    final StackRouter router = context.router;
    final List<RouteMatch>? matches = router.matcher.match(path);
    if (matches == null || matches.isEmpty) return;
    await router.push<void>(PageRouteInfo.fromMatch(matches.first), onFailure: (_) {});
  }

  Future<void> _onAccountSelected(BuildContext context, String action) async {
    if (action == 'login') {
      final AuthNavigator? navigator = _authNavigator;
      if (navigator != null) {
        await navigator.openLogin();
      } else {
        await _openPath(context, AppRoutePaths.login);
      }
      return;
    }
    if (action == 'logout') {
      await _authRepository?.logout();
      if (mounted) setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.router,
      builder: (BuildContext context, Widget? _) {
        final bool admin = widget.isAdmin ?? _resolveIsAdmin();
        final List<GxkDesktopNavItem> items = <GxkDesktopNavItem>[
          ...GxkDesktopShellNav.primary,
          if (admin) GxkDesktopShellNav.admin,
        ];
        final String currentPath = widget.router.currentPath;
        final int selectedIndex = _selectedIndex(currentPath, items);

        return StackRouterScope(
          controller: widget.router,
          stateHash: widget.router.stateHash,
          child: Builder(
            builder: (BuildContext scopedContext) => Focus(
              autofocus: true,
              child: CallbackShortcuts(
                bindings: <ShortcutActivator, VoidCallback>{
                  const SingleActivator(LogicalKeyboardKey.keyK, control: true): () =>
                      _openPath(scopedContext, AppRoutePaths.search),
                  const SingleActivator(LogicalKeyboardKey.keyK, meta: true): () =>
                      _openPath(scopedContext, AppRoutePaths.search),
                },
                child: LayoutBuilder(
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
                            onDestinationSelected: (int index) =>
                                _openPath(scopedContext, items[index].path),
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
                                  context: scopedContext,
                                  items: items,
                                  currentPath: currentPath,
                                  narrow: narrow,
                                ),
                                Expanded(child: widget.child ?? const AutoRouter()),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildTopBar({
    required BuildContext context,
    required List<GxkDesktopNavItem> items,
    required String currentPath,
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
              _titleFor(currentPath, items),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
          Tooltip(
            message: '搜索 ($shortcutHint)',
            child: TextButton.icon(
              onPressed: () => _openPath(context, AppRoutePaths.search),
              icon: const Icon(Icons.search_rounded, size: 20),
              label: Text(narrow ? '搜索' : '全局搜索'),
            ),
          ),
          if (!narrow) ...<Widget>[
            const SizedBox(width: 6),
            Text(shortcutHint, style: theme.textTheme.labelSmall),
            const SizedBox(width: 12),
          ],
          PopupMenuButton<String>(
            tooltip: signedIn ? '账户' : t.nav.login,
            onSelected: (String action) => _onAccountSelected(context, action),
            itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
              if (signedIn)
                PopupMenuItem<String>(value: 'logout', child: Text(t.nav.logout))
              else
                PopupMenuItem<String>(value: 'login', child: Text(t.nav.login)),
            ],
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Icon(Icons.account_circle_outlined, color: theme.colorScheme.primary),
                if (!narrow) ...<Widget>[
                  const SizedBox(width: 6),
                  Text(signedIn ? '账户' : t.nav.login),
                  const Icon(Icons.expand_more, size: 18),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _titleFor(String path, List<GxkDesktopNavItem> items) {
    if (path == AppRoutePaths.search) return '全局搜索';
    if (path == AppRoutePaths.login) return t.nav.login;
    return items[_selectedIndex(path, items)].label;
  }
}

int _selectedIndex(String path, List<GxkDesktopNavItem> items) {
  int bestIndex = 0;
  int bestLength = -1;
  for (int i = 0; i < items.length; i++) {
    final String prefix = items[i].prefix;
    if ((path == prefix || path.startsWith('$prefix/')) && prefix.length > bestLength) {
      bestIndex = i;
      bestLength = prefix.length;
    }
  }
  return bestIndex;
}
