import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gxk_contracts/gxk_contracts.dart';
import '../state/admin_providers.dart';
import '../widgets/admin_data_table.dart';
import '../../router/admin_route_paths.dart';
import '../widgets/admin_scaffold.dart';
import '../widgets/admin_widgets.dart';

/// `/admin/games` — published game list with search, operation-type filter,
/// create/edit, single and batch synchronization.
@RoutePage()
class AdminGamesPage extends ConsumerStatefulWidget {
  const AdminGamesPage({super.key});

  @override
  ConsumerState<AdminGamesPage> createState() => _AdminGamesPageState();
}

class _AdminGamesPageState extends ConsumerState<AdminGamesPage> {
  final TextEditingController _keyword = TextEditingController();
  final Set<String> _selected = <String>{};
  String _keywordQuery = '';
  int? _type;
  int _page = 1;

  static const List<(String, int?)> _typeFilters = <(String label, int? value)>[
    ('全部', null),
    ('百度/常规', 1),
    ('夸克/更新', 2),
    ('付费', 3),
  ];

  @override
  void dispose() {
    _keyword.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AsyncValue<GameListResult> asyncRows = ref.watch(
      adminGamesProvider((page: _page, keyword: _keywordQuery, type: _type)),
    );
    final AdminActionState action = ref.watch(adminActionControllerProvider('games'));
    return AdminPageFrame(
      title: '游戏列表',
      child: Column(
        children: <Widget>[
          AdminPageHeader(
            title: '游戏列表管理',
            subtitle: '搜索、筛选、添加、编辑、同步与批量同步',
            actions: <Widget>[
              FilledButton.tonalIcon(
                style: FilledButton.styleFrom(visualDensity: VisualDensity.compact),
                onPressed: () => adminNavigate(context, AdminRoutePaths.edit),
                icon: const Icon(Icons.add, size: 18),
                label: const Text('添加文章'),
              ),
            ],
          ),
          AdminToolbar(
            controller: _keyword,
            hint: '搜索标题 / 文章 ID',
            onSearch: (String value) => setState(() {
              _keywordQuery = value.trim();
              _page = 1;
              _selected.clear();
            }),
            actions: <Widget>[
              for (final (String label, int? value) in _typeFilters)
                FilterChip(
                  visualDensity: VisualDensity.compact,
                  label: Text(label),
                  selected: _type == value,
                  showCheckmark: false,
                  onSelected: (_) => setState(() {
                    _type = value;
                    _page = 1;
                  }),
                ),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(visualDensity: VisualDensity.compact),
                onPressed: _selected.isEmpty || action.busy ? null : _batchSync,
                icon: const Icon(Icons.sync, size: 16),
                label: Text('批量同步 (${_selected.length})'),
              ),
            ],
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
                        AdminColumn(label: 'ID', cell: _id, flex: 2),
                        AdminColumn(label: '标题', cell: _title, flex: 5),
                        AdminColumn(label: '分类', cell: _category, flex: 2),
                        AdminColumn(label: '发布时间', cell: _date, flex: 2),
                        AdminColumn(label: '网盘', cell: _panType, flex: 1),
                        AdminColumn(label: '成人', cell: _adult, flex: 1),
                      ],
                      rowActions: (GameSummary row) => Wrap(
                        spacing: 2,
                        children: <Widget>[
                          TextButton(
                            onPressed: action.busy ? null : () => _editOne(row.articleId),
                            child: const Text('编辑'),
                          ),
                          TextButton(
                            onPressed: action.busy ? null : () => _syncOne(row.articleId),
                            child: const Text('同步'),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
                      child: TextButton.icon(
                        onPressed: _selected.isEmpty || action.busy ? null : _editSelected,
                        icon: const Icon(Icons.edit_outlined, size: 16),
                        label: const Text('编辑选中'),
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
              emptyMessage: '暂无已发布游戏',
              isEmpty: (GameListResult r) => r.items.isEmpty,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _editSelected() async {
    if (_selected.isEmpty) return;
    await adminNavigate(context, AdminRoutePaths.editOf(_selected.first));
  }

  Future<void> _editOne(String articleId) async {
    await adminNavigate(context, AdminRoutePaths.editOf(articleId));
  }

  Future<void> _syncOne(String articleId) async {
    final AdminRepository? repository = ref.read(adminRepositoryProvider);
    if (repository == null) return;
    await ref
        .read(adminActionControllerProvider('games').notifier)
        .run(() => repository.syncGame(articleId), successMessage: '已同步 $articleId');
    ref.invalidate(adminGamesProvider);
  }

  Future<void> _batchSync() async {
    final AdminRepository? repository = ref.read(adminRepositoryProvider);
    if (repository == null) return;
    final List<String> ids = _selected.toList(growable: false);
    int success = 0;
    int failed = 0;
    await ref.read(adminActionControllerProvider('games').notifier).run(() async {
      for (final String id in ids) {
        try {
          await repository.syncGame(id);
          success++;
        } catch (_) {
          failed++;
        }
      }
      return null;
    }, successMessage: '批量同步完成：成功 $success 篇，失败 $failed 篇');
    ref.invalidate(adminGamesProvider);
  }

  static String _id(GameSummary e) => e.articleId;
  static String _title(GameSummary e) => e.title;
  static String _category(GameSummary e) => e.categoryName;
  static String _date(GameSummary e) => e.publishDate?.toString().split(' ').first ?? '-';
  static String _panType(GameSummary e) => e.downLinkKQ != null ? '夸克' : '百度';
  static String _adult(GameSummary e) => e.isAdult ? '是' : '否';
}
