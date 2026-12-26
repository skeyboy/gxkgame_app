import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gxk_contracts/gxk_contracts.dart';
import '../state/admin_providers.dart';
import '../widgets/admin_scaffold.dart';
import '../widgets/admin_widgets.dart';

/// `/admin/patch` — data-source import (沙克 / xdgame / xdgame 移植) and cache clear.
@RoutePage()
class AdminPatchPage extends ConsumerWidget {
  const AdminPatchPage({super.key});

  static const List<(String source, String label, String description)> sources =
      <(String source, String label, String description)>[
        ('shark', '沙克数据源', '采集沙克游戏数据并批量入库'),
        ('xdgame', 'xdgame 数据源', '采集 xdgame 最新资源与图片'),
        ('xdgame-port', 'xdgame 移植', '批量更新移植/开关数据'),
      ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AdminActionState action = ref.watch(adminActionControllerProvider('patch'));
    final String? lastMessage = action.message;
    return AdminPageFrame(
      title: '数据源',
      child: ListView(
        children: <Widget>[
          AdminPageHeader(
            title: '数据源采集',
            subtitle: '手动触发采集 / 批量入库 / 清除采集缓存',
            actions: <Widget>[
              FilledButton.tonalIcon(
                style: FilledButton.styleFrom(visualDensity: VisualDensity.compact),
                onPressed: action.busy ? null : () => _clearCache(ref),
                icon: const Icon(Icons.cleaning_services_outlined, size: 16),
                label: const Text('清缓存'),
              ),
            ],
          ),
          AdminFeedbackBanner(state: action),
          for (final (String source, String label, String description) in sources)
            AdminSectionCard(
              title: label,
              trailing: FilledButton(
                style: FilledButton.styleFrom(visualDensity: VisualDensity.compact),
                onPressed: action.busy ? null : () => _run(ref, source, label),
                child: const Text('开始采集'),
              ),
              child: Text(description, style: Theme.of(context).textTheme.bodySmall),
            ),
          if (lastMessage != null && lastMessage.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text('最近结果：$lastMessage', style: Theme.of(context).textTheme.bodySmall),
            ),
        ],
      ),
    );
  }

  Future<void> _run(WidgetRef ref, String source, String label) async {
    final AdminRepository? repository = ref.read(adminRepositoryProvider);
    if (repository == null) return;
    final AdminActionController controller = ref.read(
      adminActionControllerProvider('patch').notifier,
    );
    PatchResult? result;
    await controller.run(() async {
      result = await repository.runPatch(source);
      return result;
    });
    final PatchResult? patch = result;
    if (patch != null) {
      controller.succeed('$label 完成：成功 ${patch.success}，失败 ${patch.failed}');
    }
  }

  Future<void> _clearCache(WidgetRef ref) async {
    final AdminRepository? repository = ref.read(adminRepositoryProvider);
    if (repository == null) return;
    await ref
        .read(adminActionControllerProvider('patch').notifier)
        .run(repository.clearPatchCache, successMessage: '采集缓存已清除');
  }
}
