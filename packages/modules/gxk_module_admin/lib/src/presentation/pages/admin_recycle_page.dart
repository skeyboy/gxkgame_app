import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gxk_contracts/gxk_contracts.dart';
import '../state/admin_providers.dart';
import '../widgets/admin_data_table.dart';
import '../widgets/admin_scaffold.dart';
import '../widgets/admin_widgets.dart';

/// `/admin/recycle` — deleted articles, restore and confirmed permanent delete.
@RoutePage()
class AdminRecyclePage extends ConsumerStatefulWidget {
  const AdminRecyclePage({super.key});

  @override
  ConsumerState<AdminRecyclePage> createState() => _AdminRecyclePageState();
}

class _AdminRecyclePageState extends ConsumerState<AdminRecyclePage> {
  final TextEditingController _keyword = TextEditingController();
  final Set<String> _selected = <String>{};
  String _keywordQuery = '';
  int _page = 1;

  @override
  void dispose() {
    _keyword.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AsyncValue<GameListResult> asyncRows = ref.watch(
      adminRecycleProvider((page: _page, keyword: _keywordQuery)),
    );
    final AdminActionState action = ref.watch(adminActionControllerProvider('recycle'));
    return AdminPageFrame(
      title: '回收站',
      child: Column(
        children: <Widget>[
          AdminPageHeader(
            title: '回收站',
            subtitle: '已删除文章可恢复，彻底删除需二次确认',
            actions: <Widget>[
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(visualDensity: VisualDensity.compact),
                onPressed: _selected.isEmpty || action.busy ? null : _batchRestore,
                icon: const Icon(Icons.restore, size: 16),
                label: Text('批量恢复 (${_selected.length})'),
              ),
              FilledButton.tonalIcon(
                style: FilledButton.styleFrom(visualDensity: VisualDensity.compact),
                onPressed: _selected.isEmpty || action.busy ? null : _batchDelete,
                icon: const Icon(Icons.delete_forever_outlined, size: 16),
                label: Text('批量彻底删除 (${_selected.length})'),
              ),
            ],
          ),
          AdminToolbar(
            controller: _keyword,
            hint: '搜索已删除文章',
            onSearch: (String value) => setState(() {
              _keywordQuery = value.trim();
              _page = 1;
              _selected.clear();
            }),
          ),
          AdminFeedbackBanner(state: action),
          Expanded(
            child: adminAsyncView(
              asyncRows,
              (GameListResult result) => Column(
                children: <Widget>[
                  Expanded(
                    child: AdminDataTable<GameSummary>(
                      rows: result.items,
                      idOf: (GameSummary e) => e.articleId,
                      selectedIds: _selected,
                      onSelectionChanged: (Set<String> ids) {
                        setState(() {
                          _selected.clear();
                          _selected.addAll(ids);
                        });
                      },
                      columns: <AdminColumn<GameSummary>>[
                        AdminColumn(label: 'ID', cell: (GameSummary e) => e.articleId, flex: 2),
                        AdminColumn(label: '标题', cell: (GameSummary e) => e.title, flex: 5),
                        AdminColumn(label: '分类', cell: (GameSummary e) => e.categoryName, flex: 2),
                        AdminColumn(
                          label: '发布时间',
                          cell: (GameSummary e) =>
                              e.publishDate?.toString().split(' ').first ?? '-',
                          flex: 2,
                        ),
                      ],
                      rowActions: (GameSummary row) => Wrap(
                        spacing: 2,
                        children: <Widget>[
                          TextButton(
                            onPressed: action.busy ? null : () => _restore(<String>[row.articleId]),
                            child: const Text('恢复'),
                          ),
                          TextButton(
                            onPressed: action.busy ? null : () => _delete(<String>[row.articleId]),
                            child: const Text('删除'),
                          ),
                        ],
                      ),
                    ),
                  ),
                  AdminPagination(
                    page: result.page,
                    totalPages: result.totalPages,
                    totalCount: result.totalCount,
                    onChanged: (int page) => setState(() => _page = page),
                  ),
                ],
              ),
              emptyMessage: '回收站为空',
              isEmpty: (GameListResult r) => r.items.isEmpty,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _batchRestore() => _restore(_selected.toList(growable: false));

  Future<void> _batchDelete() => _delete(_selected.toList(growable: false));

  Future<void> _restore(List<String> ids) async {
    final AdminRepository? repository = ref.read(adminRepositoryProvider);
    if (repository == null || ids.isEmpty) return;
    int count = 0;
    await ref.read(adminActionControllerProvider('recycle').notifier).run(() async {
      for (final String id in ids) {
        await repository.restoreDeleted(id);
        count++;
      }
      return null;
    }, successMessage: '已恢复 $count 篇文章');
    _refresh();
  }

  Future<void> _delete(List<String> ids) async {
    final AdminRepository? repository = ref.read(adminRepositoryProvider);
    if (repository == null || ids.isEmpty) return;
    final bool confirmed = await adminConfirm(
      context,
      title: '彻底删除',
      message: '将永久删除 ${ids.length} 篇文章且不可恢复，是否继续？',
      confirmLabel: '彻底删除',
    );
    if (!confirmed || !mounted) return;
    await ref.read(adminActionControllerProvider('recycle').notifier).run(() async {
      for (final String id in ids) {
        await repository.permanentlyDelete(id);
      }
      return null;
    }, successMessage: '已彻底删除 ${ids.length} 篇文章');
    _refresh();
  }

  void _refresh() {
    setState(() => _selected.clear());
    ref.invalidate(adminRecycleProvider);
  }
}
