import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gxk_ui/gxk_ui.dart';

import '../../router/admin_route_paths.dart';
import '../state/admin_providers.dart';

/// Permission-gated desktop shell with a 16-entry secondary navigation rail.
///
/// Every admin page is wrapped in [AdminPageFrame] so deep links never bypass
/// the `isAdmin` check. Navigation degrades to a no-op when no auto_route
/// scope is present (e.g. in isolated widget tests).
class AdminPageFrame extends ConsumerWidget {
  const AdminPageFrame({
    super.key,
    required this.title,
    required this.child,
    this.actions,
    this.currentPath,
  });

  final String title;
  final Widget child;
  final List<Widget>? actions;
  final String? currentPath;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<AdminAccessState> access = ref.watch(adminAccessProvider);
    return switch (access) {
      AsyncLoading() => Scaffold(
        appBar: AppBar(title: Text(title)),
        body: const GxkLoadingView(message: '正在校验管理员权限…'),
      ),
      AsyncData(:final value) when value.allowed => Scaffold(
        appBar: AppBar(
          title: Text('管理后台 · $title'),
          actions: <Widget>[
            if (value.userName.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: Center(
                  child: Text(value.userName, style: Theme.of(context).textTheme.bodySmall),
                ),
              ),
            ...?actions,
          ],
        ),
        body: LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final String activePath = currentPath ?? _currentPath(context);
            if (constraints.maxWidth < 760) {
              return Column(
                children: <Widget>[
                  SizedBox(
                    height: 56,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      itemCount: AdminRoutePaths.entries.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 6),
                      itemBuilder: (BuildContext context, int index) => FilterChip(
                        visualDensity: VisualDensity.compact,
                        label: Text(AdminRoutePaths.entries[index].label),
                        selected: _isActive(activePath, AdminRoutePaths.entries[index].path),
                        showCheckmark: false,
                        onSelected: (_) => _navigate(context, AdminRoutePaths.entries[index].path),
                      ),
                    ),
                  ),
                  const Divider(height: 1),
                  Expanded(child: child),
                ],
              );
            }
            return Row(
              children: <Widget>[
                SizedBox(
                  width: 190,
                  child: _AdminRail(
                    currentPath: activePath,
                    onSelect: (String path) => _navigate(context, path),
                  ),
                ),
                const VerticalDivider(width: 1),
                Expanded(child: child),
              ],
            );
          },
        ),
      ),
      _ => Scaffold(
        appBar: AppBar(title: Text(title)),
        body: GxkErrorView(
          message: access.value?.message ?? access.error?.toString() ?? '无管理权限',
          retryLabel: '重新校验',
          onRetry: () => ref.invalidate(adminAccessProvider),
        ),
      ),
    };
  }

  static String _currentPath(BuildContext context) {
    final RouterScope? scope = context.findAncestorWidgetOfExactType<RouterScope>();
    final Object? controller = scope?.controller;
    return controller is RootStackRouter ? controller.currentPath : '';
  }

  static bool _isActive(String currentPath, String path) =>
      currentPath == path ||
      (path == AdminRoutePaths.edit && currentPath.startsWith('${AdminRoutePaths.edit}/'));

  static Future<void> _navigate(BuildContext context, String path) => adminNavigate(context, path);
}

/// Pushes a canonical admin path when an auto_route scope is available;
/// no-op otherwise (e.g. in isolated widget tests).
Future<void> adminNavigate(BuildContext context, String path) async {
  final RouterScope? scope = context.findAncestorWidgetOfExactType<RouterScope>();
  final Object? controller = scope?.controller;
  if (controller is! RootStackRouter) return;
  final PageRouteInfo? route = controller.buildPageRoute(path);
  if (route == null) return;
  await controller.push<void>(route);
}

class _AdminRail extends StatelessWidget {
  const _AdminRail({required this.currentPath, required this.onSelect});

  final String currentPath;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return ColoredBox(
      color: theme.colorScheme.surfaceContainerLow,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 10, 6),
            child: Text(
              '后台管理（16）',
              style: theme.textTheme.labelMedium?.copyWith(color: theme.colorScheme.outline),
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              itemCount: AdminRoutePaths.entries.length,
              itemBuilder: (BuildContext context, int index) {
                final ({String label, String path}) entry = AdminRoutePaths.entries[index];
                final bool selected = AdminPageFrame._isActive(currentPath, entry.path);
                return Padding(
                  padding: const EdgeInsets.only(bottom: 2),
                  child: Material(
                    color: Colors.transparent,
                    child: ListTile(
                      dense: true,
                      visualDensity: VisualDensity.compact,
                      selected: selected,
                      leading: Icon(_iconFor(index), size: 18),
                      title: Text(entry.label, style: theme.textTheme.bodySmall),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      onTap: () => onSelect(entry.path),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  static IconData _iconFor(int index) => switch (index) {
    0 => Icons.sports_esports_outlined,
    1 => Icons.cloud_upload_outlined,
    2 => Icons.delete_outline,
    3 => Icons.edit_note_outlined,
    4 => Icons.sync_alt_outlined,
    5 => Icons.insert_chart_outlined,
    6 => Icons.collections_bookmark_outlined,
    7 => Icons.rate_review_outlined,
    8 => Icons.vpn_key_outlined,
    9 => Icons.key_outlined,
    10 => Icons.receipt_long_outlined,
    11 => Icons.people_outline,
    12 => Icons.devices_other_outlined,
    13 => Icons.favorite_border,
    14 => Icons.download_outlined,
    _ => Icons.admin_panel_settings_outlined,
  };
}
