import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gxk_contracts/gxk_contracts.dart';
import '../state/admin_providers.dart';
import '../widgets/admin_data_table.dart';
import '../widgets/admin_scaffold.dart';
import '../widgets/admin_widgets.dart';

/// `/admin/drafts` — pre-release list with single / batch publish and a
/// success / failure summary.
@RoutePage()
class AdminDraftsPage extends ConsumerStatefulWidget {
  const AdminDraftsPage({super.key});

  @override
  ConsumerState<AdminDraftsPage> createState() => _AdminDraftsPageState();
}

class _AdminDraftsPageState extends ConsumerState<AdminDraftsPage> {
  final TextEditingController _keyword = TextEditingController();
  final Set<String> _selected = <String>{};
  String _keywordQuery = '';
  int _page = 1;
  int _success = 0;
  int _failed = 0;

  @override
  void dispose() {
    _keyword.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AsyncValue<GameListResult> asyncRows = ref.watch(
      adminDraftsProvider((page: _page, keyword: _keywordQuery)),
    );
    final AdminActionState action = ref.watch(adminActionControllerProvider('drafts'));
    return AdminPageFrame(
      title: '预发布',
      child: Column(
        children: <Widget>[
          AdminPageHeader(
            title: '预发布列表',
            subtitle: '单篇或批量发布草稿，并统计成功 / 失败篇数',
            actions: <Widget>[
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(visualDensity: VisualDensity.compact),
                onPressed: action.busy ? null : _publishAll,
                icon: const Icon(Icons.publish, size: 16),
                label: const Text('发布全部'),
              ),
              FilledButton.tonalIcon(
                style: FilledButton.styleFrom(visualDensity: VisualDensity.compact),
                onPressed: _selected.isEmpty || action.busy ? null : _publishSelected,
                icon: const Icon(Icons.cloud_upload_outlined, size: 16),
                label: Text('批量发布 (${_selected.length})'),
              ),
            ],
          ),
          AdminToolbar(
            controller: _keyword,
            hint: '搜索草稿标题 / ID',
            onSearch: (String value) => setState(() {
              _keywordQuery = value.trim();
              _page = 1;
              _selected.clear();
            }),
          ),
          AdminFeedbackBanner(state: action),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: <Widget>[
                Text(
                  '上次发布结果：成功 $_success 篇 / 失败 $_failed 篇',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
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
                      rowActions: (GameSummary row) => TextButton(
                        onPressed: action.busy ? null : () => _publish(<String>[row.articleId]),
                        child: const Text('发布'),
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
              emptyMessage: '暂无预发布草稿',
              isEmpty: (GameListResult r) => r.items.isEmpty,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _publishSelected() => _publish(_selected.toList(growable: false));

  Future<void> _publishAll() async {
    final AdminRepository? repository = ref.read(adminRepositoryProvider);
    if (repository == null) return;
    await ref
        .read(adminActionControllerProvider('drafts').notifier)
        .run(repository.publishAllDrafts, successMessage: '已执行全部草稿发布');
    ref.invalidate(adminDraftsProvider);
  }

  Future<void> _publish(List<String> ids) async {
    final AdminRepository? repository = ref.read(adminRepositoryProvider);
    if (repository == null || ids.isEmpty) return;
    await ref.read(adminActionControllerProvider('drafts').notifier).run(() async {
      int success = 0;
      int failed = 0;
      for (final String id in ids) {
        try {
          await repository.publishDraft(id);
          success++;
        } catch (_) {
          failed++;
        }
      }
      if (mounted)
        setState(() {
          _success = success;
          _failed = failed;
        });
      return null;
    }, successMessage: '发布完成：成功 $_success 篇，失败 $_failed 篇');
    ref.invalidate(adminDraftsProvider);
    ref.invalidate(adminGamesProvider);
  }
}
