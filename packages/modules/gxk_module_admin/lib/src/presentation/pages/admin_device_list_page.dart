import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gxk_contracts/gxk_contracts.dart';
import '../state/admin_providers.dart';
import '../widgets/admin_data_table.dart';
import '../widgets/admin_scaffold.dart';
import '../widgets/admin_widgets.dart';
import 'package:gxk_ui/gxk_ui.dart';

/// `/admin/devices` — device online status, client version and heartbeat stats.
@RoutePage()
class AdminDeviceListPage extends ConsumerWidget {
  const AdminDeviceListPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<List<AdminDevice>> devices = ref.watch(adminDevicesProvider);
    return AdminPageFrame(
      title: '设备列表',
      child: Column(
        children: <Widget>[
          AdminPageHeader(title: '设备 / 客户端在线状态', subtitle: '设备 ID、客户端版本、最后心跳与在线 / 离线统计'),
          devices.when(
            loading: () => const Expanded(child: GxkLoadingView()),
            error: (Object error, _) =>
                Expanded(child: GxkErrorView(message: adminFailureText(error))),
            data: (List<AdminDevice> rows) {
              final int online = rows.where((AdminDevice e) => e.online).length;
              final int offline = rows.length - online;
              final DateTime? latest = rows
                  .map((AdminDevice e) => e.lastHeartbeat)
                  .whereType<DateTime>()
                  .fold<DateTime?>(
                    null,
                    (DateTime? acc, DateTime e) => acc == null || e.isAfter(acc) ? e : acc,
                  );
              return Expanded(
                child: Column(
                  children: <Widget>[
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Wrap(
                        spacing: 10,
                        runSpacing: 8,
                        children: <Widget>[
                          GxkStatChip(
                            label: '在线设备',
                            value: '$online',
                            icon: Icons.cloud_done_outlined,
                            accent: Colors.green,
                          ),
                          GxkStatChip(
                            label: '离线设备',
                            value: '$offline',
                            icon: Icons.cloud_off_outlined,
                          ),
                          GxkStatChip(
                            label: '最近心跳',
                            value: latest?.toString().split('.').first ?? '-',
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Expanded(
                      child: AdminDataTable<AdminDevice>(
                        rows: rows,
                        idOf: (AdminDevice e) => e.deviceId,
                        columns: <AdminColumn<AdminDevice>>[
                          AdminColumn(label: '设备 ID', cell: (AdminDevice e) => e.deviceId, flex: 5),
                          AdminColumn(
                            label: '客户端版本',
                            cell: (AdminDevice e) => e.clientVersion,
                            flex: 3,
                          ),
                          AdminColumn(
                            label: '状态',
                            cell: (AdminDevice e) => e.online ? '在线' : '离线',
                            flex: 2,
                          ),
                          AdminColumn(
                            label: '最后心跳',
                            cell: (AdminDevice e) =>
                                e.lastHeartbeat?.toString().split('.').first ?? '-',
                            flex: 4,
                          ),
                        ],
                        emptyMessage: '暂无设备心跳记录',
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
