import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gxk_core/gxk_core.dart';
import '../state/admin_providers.dart';
import 'package:gxk_ui/gxk_ui.dart';

/// Compact page header with a title, description and right-aligned actions.
class AdminPageHeader extends StatelessWidget {
  const AdminPageHeader({super.key, required this.title, this.subtitle, this.actions});

  final String title;
  final String? subtitle;
  final List<Widget>? actions;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(title, style: theme.textTheme.titleMedium),
                if (subtitle != null) ...<Widget>[
                  const SizedBox(height: 2),
                  Text(
                    subtitle!,
                    style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.outline),
                  ),
                ],
              ],
            ),
          ),
          ...?actions,
        ],
      ),
    );
  }
}

/// Toolbar with a compact search box and custom action buttons.
class AdminToolbar extends StatelessWidget {
  const AdminToolbar({
    super.key,
    required this.hint,
    required this.onSearch,
    this.controller,
    this.actions = const <Widget>[],
  });

  final String hint;
  final ValueChanged<String> onSearch;
  final TextEditingController? controller;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: <Widget>[
          SizedBox(
            width: 240,
            child: TextField(
              controller: controller,
              onSubmitted: onSearch,
              decoration: InputDecoration(
                hintText: hint,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                prefixIcon: const Icon(Icons.search, size: 18),
                border: const OutlineInputBorder(),
              ),
            ),
          ),
          FilledButton.tonal(
            style: FilledButton.styleFrom(visualDensity: VisualDensity.compact),
            onPressed: () => onSearch(controller?.text ?? ''),
            child: const Text('查询'),
          ),
          ...actions,
        ],
      ),
    );
  }
}

/// Inline feedback banner for successful or failed admin operations.
class AdminFeedbackBanner extends StatelessWidget {
  const AdminFeedbackBanner({super.key, required this.state});

  final AdminActionState state;

  @override
  Widget build(BuildContext context) {
    if (state.busy) {
      return const LinearProgressIndicator(minHeight: 2);
    }
    if (state.message == null || state.message!.isEmpty) return const SizedBox.shrink();
    final ThemeData theme = Theme.of(context);
    final bool isError = state.failure != null;
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 4),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: isError
            ? theme.colorScheme.errorContainer
            : theme.colorScheme.primaryContainer.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: <Widget>[
          Icon(
            isError ? Icons.error_outline : Icons.check_circle_outline,
            size: 18,
            color: isError ? theme.colorScheme.error : theme.colorScheme.primary,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              state.message!,
              style: theme.textTheme.bodySmall?.copyWith(
                color: isError ? theme.colorScheme.onErrorContainer : null,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Displays an [AsyncValue] with `gxk_ui` status views and delegates rendering
/// of loaded data to [builder].
Widget adminAsyncView<T>(
  AsyncValue<T> asyncValue,
  Widget Function(T data) builder, {
  String emptyMessage = '暂无数据',
  bool Function(T data)? isEmpty,
}) => switch (asyncValue) {
  AsyncLoading() => const GxkLoadingView(),
  AsyncError(:final error) => GxkErrorView(message: '$error'),
  AsyncData(:final value) when (isEmpty?.call(value) ?? false) => GxkEmptyView(
    message: emptyMessage,
  ),
  AsyncData(:final value) => builder(value),
};

/// Card wrapper used for dense forms and charts.
class AdminSectionCard extends StatelessWidget {
  const AdminSectionCard({super.key, required this.title, required this.child, this.trailing});

  final String title;
  final Widget child;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: GxkSectionHeader(title: title, padding: EdgeInsets.zero),
                ),
                if (trailing != null) ...<Widget>[const SizedBox(width: 8), trailing!],
              ],
            ),
            const SizedBox(height: 10),
            child,
          ],
        ),
      ),
    );
  }
}

/// Confirmation dialog used before destructive operations.
Future<bool> adminConfirm(
  BuildContext context, {
  required String title,
  required String message,
  String confirmLabel = '确认',
}) async {
  final bool? result = await showDialog<bool>(
    context: context,
    builder: (BuildContext context) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: <Widget>[
        TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('取消')),
        FilledButton(onPressed: () => Navigator.of(context).pop(true), child: Text(confirmLabel)),
      ],
    ),
  );
  return result ?? false;
}

/// Formats an [AppFailure] for display, falling back to a plain message.
String adminFailureText(Object? error) => error is AppFailure ? error.message : '$error';

/// Compact pagination bar for the server-clamped 20-item admin tables.
class AdminPagination extends StatelessWidget {
  const AdminPagination({
    super.key,
    required this.page,
    required this.totalPages,
    required this.totalCount,
    required this.onChanged,
  });

  final int page;
  final int totalPages;
  final int totalCount;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final int safePages = totalPages < 1 ? 1 : totalPages;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: <Widget>[
          Text('共 $totalCount 条 · 第 $page / $safePages 页', style: theme.textTheme.bodySmall),
          const Spacer(),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(visualDensity: VisualDensity.compact),
            onPressed: page <= 1 ? null : () => onChanged(page - 1),
            icon: const Icon(Icons.chevron_left, size: 18),
            label: const Text('上一页'),
          ),
          const SizedBox(width: 8),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(visualDensity: VisualDensity.compact),
            onPressed: page >= safePages ? null : () => onChanged(page + 1),
            label: const Text('下一页'),
            icon: const Icon(Icons.chevron_right, size: 18),
          ),
        ],
      ),
    );
  }
}
