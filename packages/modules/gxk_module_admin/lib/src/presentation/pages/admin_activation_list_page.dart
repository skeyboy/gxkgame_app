import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gxk_contracts/gxk_contracts.dart';
import '../state/admin_providers.dart';
import '../widgets/admin_data_table.dart';
import '../widgets/admin_scaffold.dart';
import '../widgets/admin_widgets.dart';

/// `/admin/activation/list` — activation code usage lookup with keyword,
/// duration and status filters.
@RoutePage()
class AdminActivationListPage extends ConsumerStatefulWidget {
  const AdminActivationListPage({super.key});

  @override
  ConsumerState<AdminActivationListPage> createState() => _AdminActivationListPageState();
}

class _AdminActivationListPageState extends ConsumerState<AdminActivationListPage> {
  final TextEditingController _keyword = TextEditingController();
  String _keywordQuery = '';
  int? _daysFilter;
  bool? _usedFilter;

  @override
  void dispose() {
    _keyword.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AsyncValue<List<AdminActivationCode>> codes = ref.watch(
      adminActivationCodesProvider(_keywordQuery),
    );
    return AdminPageFrame(
      title: '激活码查询',
      child: Column(
        children: <Widget>[
          AdminPageHeader(title: '激活码使用查询', subtitle: '按激活码 / 时长 / 使用状态 / 使用用户筛选'),
          AdminToolbar(
            controller: _keyword,
            hint: '搜索激活码或使用用户',
            onSearch: (String value) => setState(() => _keywordQuery = value.trim()),
            actions: <Widget>[
              for (final (String label, bool? value) in const <(String, bool?)>[
                ('全部', null),
                ('未使用', false),
                ('已使用', true),
              ])
                FilterChip(
                  visualDensity: VisualDensity.compact,
                  label: Text(label),
                  selected: _usedFilter == value,
                  showCheckmark: false,
                  onSelected: (_) => setState(() => _usedFilter = value),
                ),
              for (final int? days in const <int?>[null, 3, 7, 15, 30])
                FilterChip(
                  visualDensity: VisualDensity.compact,
                  label: Text(days == null ? '不限时长' : '$days 天'),
                  selected: _daysFilter == days,
                  showCheckmark: false,
                  onSelected: (_) => setState(() => _daysFilter = days),
                ),
            ],
          ),
          Expanded(
            child: adminAsyncView(codes, (List<AdminActivationCode> rows) {
              final List<AdminActivationCode> filtered = rows
                  .where((AdminActivationCode e) {
                    if (_daysFilter != null && e.days != _daysFilter) return false;
                    if (_usedFilter != null && e.used != _usedFilter) return false;
                    return true;
                  })
                  .toList(growable: false);
              return AdminDataTable<AdminActivationCode>(
                rows: filtered,
                idOf: (AdminActivationCode e) => e.code,
                columns: <AdminColumn<AdminActivationCode>>[
                  AdminColumn(label: '激活码', cell: (AdminActivationCode e) => e.code, flex: 4),
                  AdminColumn(label: '时长', cell: (AdminActivationCode e) => '${e.days} 天', flex: 2),
                  AdminColumn(
                    label: '状态',
                    cell: (AdminActivationCode e) => e.used ? '已使用' : '未使用',
                    flex: 2,
                  ),
                  AdminColumn(
                    label: '使用用户',
                    cell: (AdminActivationCode e) => e.usedBy ?? '-',
                    flex: 3,
                  ),
                  AdminColumn(
                    label: '使用时间',
                    cell: (AdminActivationCode e) => e.usedAt?.toString().split('.').first ?? '-',
                    flex: 3,
                  ),
                ],
                emptyMessage: '暂无激活码记录',
              );
            }, emptyMessage: '暂无激活码记录'),
          ),
        ],
      ),
    );
  }
}
