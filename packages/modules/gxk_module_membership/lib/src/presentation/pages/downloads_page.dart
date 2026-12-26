import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gxk_contracts/gxk_contracts.dart';
import 'package:gxk_l10n/gxk_l10n.dart';
import 'package:gxk_module_membership/src/presentation/l10n/membership_labels.dart';
import 'package:gxk_module_membership/src/presentation/state/membership_providers.dart';
import 'package:gxk_module_membership/src/presentation/widgets/membership_widgets.dart';
import 'package:gxk_ui/gxk_ui.dart';

/// `/me/downloads` — local download / interaction logs with offline retention.
@RoutePage()
class DownloadsPage extends ConsumerWidget {
  const DownloadsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final MembershipLabels labels = MembershipLabels.of(context);
    final Strings t = context.t;
    final AsyncValue<List<DownloadRecord>> logs = ref.watch(membershipDownloadLogsProvider);

    return MembershipScaffold(
      title: labels.downloads,
      actions: <Widget>[
        IconButton(
          tooltip: t.common.retry,
          icon: const Icon(Icons.refresh_rounded),
          onPressed: () => ref.invalidate(membershipDownloadLogsProvider),
        ),
      ],
      child: MembershipLoginGate(
        child: LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final bool desktop = constraints.maxWidth >= 900;
            if (logs.isLoading) return GxkLoadingView(message: t.common.loading);
            final List<DownloadRecord> items = logs.value ?? const <DownloadRecord>[];
            if (items.isEmpty) {
              return GxkEmptyView(message: labels.noDownloads, icon: Icons.download_outlined);
            }
            final Widget list = ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: items.length,
              separatorBuilder: (BuildContext context, int index) => const SizedBox(height: 8),
              itemBuilder: (BuildContext context, int index) => _LogTile(item: items[index]),
            );
            return desktop
                ? GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      mainAxisExtent: 84,
                      crossAxisSpacing: 10,
                      mainAxisSpacing: 10,
                    ),
                    itemCount: items.length,
                    itemBuilder: (BuildContext context, int index) => _LogTile(item: items[index]),
                  )
                : list;
          },
        ),
      ),
    );
  }
}

class _LogTile extends ConsumerWidget {
  const _LogTile({required this.item});

  final DownloadRecord item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ThemeData theme = Theme.of(context);
    final MembershipLabels labels = MembershipLabels.of(context);
    final MembershipNavigationActions actions = ref.watch(membershipNavigationActionsProvider);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        onTap: () => actions.openGameDetail(item.articleId),
        leading: const Icon(Icons.history_rounded),
        title: Text(
          item.title.isEmpty ? item.articleId : item.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Text(
          <String>[
            labels.actionLabel(item.action),
            if (item.downloadType.isNotEmpty) item.downloadType,
            if (item.createdAt != null) _formatDateTime(item.createdAt!),
          ].join(' · '),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.outline),
        ),
      ),
    );
  }
}

String _formatDateTime(DateTime date) =>
    '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')} '
    '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
