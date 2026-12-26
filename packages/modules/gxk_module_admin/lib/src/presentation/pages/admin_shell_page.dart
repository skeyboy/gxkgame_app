import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gxk_contracts/gxk_contracts.dart';
import '../state/admin_providers.dart';
import '../widgets/admin_scaffold.dart';
import '../widgets/admin_widgets.dart';
import '../../router/admin_route_paths.dart';
import 'package:gxk_ui/gxk_ui.dart';

/// `/admin` secondary-rail shell with permission gating and 16 entry points.
///
/// The permission check lives in [AdminPageFrame], so both `/admin` and every
/// sub-route are protected by the same `isAdmin` gate.
@RoutePage()
class AdminShellPage extends ConsumerWidget {
  const AdminShellPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<AdminStatistics> stats = ref.watch(adminStatisticsProvider(7));
    return AdminPageFrame(
      title: '总览',
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: <Widget>[
          AdminPageHeader(title: '管理后台', subtitle: '仅管理员可见 · 共 16 个业务入口'),
          const SizedBox(height: 8),
          stats.when(
            loading: () =>
                const SizedBox(height: 84, child: Center(child: CircularProgressIndicator())),
            error: (_, __) => const SizedBox.shrink(),
            data: (AdminStatistics value) => Wrap(
              spacing: 10,
              runSpacing: 10,
              children: <Widget>[
                GxkStatChip(label: '近 7 天打卡', value: '${value.checkinUsers}'),
                GxkStatChip(label: '近 7 天抽奖', value: '${value.lotteryCount}'),
                GxkStatChip(label: '近 7 天注册', value: '${value.registerUsers}'),
                GxkStatChip(label: '近 7 天下载', value: '${value.downloadCount}'),
              ],
            ),
          ),
          const SizedBox(height: 16),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 210,
              childAspectRatio: 2.6,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
            ),
            itemCount: AdminRoutePaths.entries.length,
            itemBuilder: (BuildContext context, int index) {
              final ({String label, String path}) entry = AdminRoutePaths.entries[index];
              return Card(
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () async {
                    await adminNavigate(context, entry.path);
                  },
                  child: Center(
                    child: ListTile(
                      dense: true,
                      leading: Icon(Icons.arrow_forward_ios_rounded, size: 16),
                      trailing: Text(entry.label, style: Theme.of(context).textTheme.titleSmall),
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
