import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/admin_console_models.dart';
import '../state/admin_providers.dart';
import '../widgets/admin_data_table.dart';
import '../widgets/admin_scaffold.dart';
import '../widgets/admin_widgets.dart';

/// `/admin/favorites` — favourite records by name / category / time.
@RoutePage()
class AdminFavListPage extends ConsumerStatefulWidget {
  const AdminFavListPage({super.key});

  @override
  ConsumerState<AdminFavListPage> createState() => _AdminFavListPageState();
}

class _AdminFavListPageState extends ConsumerState<AdminFavListPage> {
  final TextEditingController _keyword = TextEditingController();
  String _keywordQuery = '';

  @override
  void dispose() {
    _keyword.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AsyncValue<List<AdminFavoriteRow>> rows = ref.watch(
      adminFavoritesProvider(_keywordQuery),
    );
    return AdminPageFrame(
      title: '收藏记录',
      child: Column(
        children: <Widget>[
          AdminPageHeader(title: '收藏记录', subtitle: '按名称 / 类型 / 时间查询站内收藏'),
          AdminToolbar(
            controller: _keyword,
            hint: '搜索标题 / 分类 / 文章 ID',
            onSearch: (String value) => setState(() => _keywordQuery = value.trim()),
          ),
          Expanded(
            child: adminAsyncView(
              rows,
              (List<AdminFavoriteRow> data) => AdminDataTable<AdminFavoriteRow>(
                rows: data,
                idOf: (AdminFavoriteRow e) => e.articleId,
                columns: <AdminColumn<AdminFavoriteRow>>[
                  AdminColumn(label: '文章 ID', cell: (AdminFavoriteRow e) => e.articleId, flex: 3),
                  AdminColumn(label: '名称', cell: (AdminFavoriteRow e) => e.title, flex: 6),
                  AdminColumn(label: '类型', cell: (AdminFavoriteRow e) => e.categoryName, flex: 3),
                  AdminColumn(
                    label: '收藏时间',
                    cell: (AdminFavoriteRow e) => e.addedAt?.toString().split('.').first ?? '-',
                    flex: 3,
                  ),
                ],
                emptyMessage: '暂无收藏记录',
              ),
              emptyMessage: '暂无收藏记录',
            ),
          ),
        ],
      ),
    );
  }
}
