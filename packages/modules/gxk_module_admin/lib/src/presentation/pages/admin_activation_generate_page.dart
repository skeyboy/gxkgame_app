import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gxk_contracts/gxk_contracts.dart';
import '../state/admin_providers.dart';
import '../widgets/admin_scaffold.dart';
import '../widgets/admin_widgets.dart';

/// `/admin/activation` — batch generate 1–10000 codes for 3 / 7 / 15 / 30 days.
@RoutePage()
class AdminActivationGeneratePage extends ConsumerStatefulWidget {
  const AdminActivationGeneratePage({super.key});

  @override
  ConsumerState<AdminActivationGeneratePage> createState() => _AdminActivationGeneratePageState();
}

class _AdminActivationGeneratePageState extends ConsumerState<AdminActivationGeneratePage> {
  static const List<int> durations = <int>[3, 7, 15, 30];
  final Map<int, TextEditingController> _counts = <int, TextEditingController>{
    for (final int days in durations) days: TextEditingController(text: '10'),
  };
  List<AdminActivationCode> _lastGenerated = const <AdminActivationCode>[];

  @override
  void dispose() {
    for (final TextEditingController controller in _counts.values) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AdminActionState action = ref.watch(adminActionControllerProvider('activation-generate'));
    return AdminPageFrame(
      title: '激活码生成',
      child: ListView(
        children: <Widget>[
          AdminPageHeader(title: '批量生成激活码', subtitle: '3 / 7 / 15 / 30 天四类，每类可生成 1–10000 条'),
          AdminFeedbackBanner(state: action),
          for (final int days in durations)
            AdminSectionCard(
              title: '$days 天会员激活码',
              trailing: FilledButton.tonal(
                style: FilledButton.styleFrom(visualDensity: VisualDensity.compact),
                onPressed: action.busy ? null : () => _generate(days),
                child: const Text('生成'),
              ),
              child: SizedBox(
                width: 220,
                child: TextField(
                  controller: _counts[days],
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: '数量（1–10000）',
                    isDense: true,
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
            ),
          if (_lastGenerated.isNotEmpty)
            AdminSectionCard(
              title: '最近生成结果（${_lastGenerated.length} 条）',
              trailing: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(visualDensity: VisualDensity.compact),
                onPressed: () => _copyCodes(context),
                icon: const Icon(Icons.copy_all_outlined, size: 16),
                label: const Text('复制首批'),
              ),
              child: SelectableText(
                _lastGenerated.take(30).map((AdminActivationCode e) => e.code).join('\n'),
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _generate(int days) async {
    final AdminRepository? repository = ref.read(adminRepositoryProvider);
    if (repository == null) return;
    final int count = int.tryParse(_counts[days]?.text.trim() ?? '') ?? 0;
    final AdminActionController controller = ref.read(
      adminActionControllerProvider('activation-generate').notifier,
    );
    final List<AdminActivationCode>? generated = await controller.run(
      () => repository.generateCodes(days: days, count: count),
    );
    if (generated != null) {
      setState(() => _lastGenerated = generated);
      controller.succeed('已生成 ${generated.length} 条 $days 天激活码');
      ref.invalidate(adminActivationCodesProvider);
    }
  }

  Future<void> _copyCodes(BuildContext context) async {
    final String text = _lastGenerated.take(100).map((AdminActivationCode e) => e.code).join('\n');
    await showDialog<void>(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        title: const Text('激活码预览（前 100 条）'),
        content: SizedBox(
          width: 420,
          height: 320,
          child: SingleChildScrollView(child: SelectableText(text)),
        ),
        actions: <Widget>[
          TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('关闭')),
        ],
      ),
    );
  }
}
