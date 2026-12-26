import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/admin_console_models.dart';
import '../state/admin_providers.dart';
import '../widgets/admin_data_table.dart';
import '../widgets/admin_scaffold.dart';
import '../widgets/admin_widgets.dart';

/// `/admin/downloads` — download logs with user, time, mobile and pan-type columns.
@RoutePage()
class AdminDownListPage extends ConsumerStatefulWidget {
  const AdminDownListPage({super.key});

  @override
  ConsumerState<AdminDownListPage> createState() => _AdminDownListPageState();
}

class _AdminDownListPageState extends ConsumerState<AdminDownListPage> {
  final TextEditingController _keyword = TextEditingController();
  String _keywordQuery = '';

  @override
  void dispose() {
    _keyword.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AsyncValue<List<AdminDownloadRow>> rows = ref.watch(
      adminDownloadsProvider(_keywordQuery),
    );
    return AdminPageFrame(
      title: '下载记录',
      child: Column(
        children: <Widget>[
          AdminPageHeader(title: '下载记录', subtitle: '用户 ID / 下载时间 / 是否移动端 / 网盘类型'),
          AdminToolbar(
            controller: _keyword,
            hint: '搜索标题 / 用户 ID / 文章 ID',
            onSearch: (String value) => setState(() => _keywordQuery = value.trim()),
          ),
          Expanded(
            child: adminAsyncView(
              rows,
              (List<AdminDownloadRow> data) => AdminDataTable<AdminDownloadRow>(
                rows: data,
                idOf: (AdminDownloadRow e) =>
                    '${e.articleId}_${e.userId}_${e.downloadTime?.microsecondsSinceEpoch ?? 0}',
                columns: <AdminColumn<AdminDownloadRow>>[
                  AdminColumn(label: '文章 ID', cell: (AdminDownloadRow e) => e.articleId, flex: 3),
                  AdminColumn(label: '标题', cell: (AdminDownloadRow e) => e.title, flex: 5),
                  AdminColumn(label: '用户 ID', cell: (AdminDownloadRow e) => e.userId, flex: 3),
                  AdminColumn(
                    label: '下载时间',
                    cell: (AdminDownloadRow e) =>
                        e.downloadTime?.toString().split('.').first ?? '-',
                    flex: 4,
                  ),
                  AdminColumn(
                    label: '移动端',
                    cell: (AdminDownloadRow e) => e.isMobile ? '是' : '否',
                    flex: 1,
                  ),
                  AdminColumn(label: '网盘', cell: (AdminDownloadRow e) => e.panType, flex: 2),
                ],
                emptyMessage: '暂无下载记录',
              ),
              emptyMessage: '暂无下载记录',
            ),
          ),
        ],
      ),
    );
  }
}
