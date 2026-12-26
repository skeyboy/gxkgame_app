import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gxk_contracts/gxk_contracts.dart';
import '../state/admin_providers.dart';
import '../widgets/admin_data_table.dart';
import '../widgets/admin_scaffold.dart';
import '../widgets/admin_widgets.dart';

/// `/admin/orders` — payment orders with 全部 / 会员 / 单游戏 / 通用 filter.
@RoutePage()
class AdminPaidListPage extends ConsumerStatefulWidget {
  const AdminPaidListPage({super.key});

  @override
  ConsumerState<AdminPaidListPage> createState() => _AdminPaidListPageState();
}

class _AdminPaidListPageState extends ConsumerState<AdminPaidListPage> {
  String? _type;

  static const List<(String, String?)> filters = <(String label, String? value)>[
    ('全部', null),
    ('会员', 'member'),
    ('单游戏', 'game'),
    ('通用', 'common'),
  ];

  @override
  Widget build(BuildContext context) {
    final AsyncValue<List<AdminOrder>> orders = ref.watch(adminOrdersProvider(_type));
    return AdminPageFrame(
      title: '支付订单',
      child: Column(
        children: <Widget>[
          AdminPageHeader(title: '支付订单列表', subtitle: '订单号、商品、金额与支付时间'),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
            child: Wrap(
              spacing: 8,
              children: <Widget>[
                for (final (String label, String? value) in filters)
                  FilterChip(
                    visualDensity: VisualDensity.compact,
                    label: Text(label),
                    selected: _type == value,
                    showCheckmark: false,
                    onSelected: (_) => setState(() => _type = value),
                  ),
              ],
            ),
          ),
          Expanded(
            child: adminAsyncView(
              orders,
              (List<AdminOrder> rows) => AdminDataTable<AdminOrder>(
                rows: rows,
                idOf: (AdminOrder e) => e.orderId,
                columns: <AdminColumn<AdminOrder>>[
                  AdminColumn(label: '订单号', cell: (AdminOrder e) => e.orderId, flex: 4),
                  AdminColumn(label: '类型', cell: (AdminOrder e) => e.type, flex: 2),
                  AdminColumn(label: '文章 / 商品', cell: (AdminOrder e) => e.articleTitle, flex: 4),
                  AdminColumn(
                    label: '金额',
                    cell: (AdminOrder e) => '¥${e.amount.toStringAsFixed(2)}',
                    flex: 2,
                    align: TextAlign.right,
                  ),
                  AdminColumn(label: '状态', cell: (AdminOrder e) => e.status, flex: 2),
                  AdminColumn(
                    label: '支付时间',
                    cell: (AdminOrder e) => e.paidAt?.toString().split('.').first ?? '-',
                    flex: 3,
                  ),
                ],
                emptyMessage: '暂无支付订单',
              ),
              emptyMessage: '暂无支付订单',
            ),
          ),
        ],
      ),
    );
  }
}
