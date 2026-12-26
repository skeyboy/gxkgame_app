import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gxk_contracts/gxk_contracts.dart';
import '../state/admin_providers.dart';
import '../widgets/admin_data_table.dart';
import '../widgets/admin_scaffold.dart';
import '../widgets/admin_widgets.dart';

/// `/admin/topics` — topic CRUD, ordering and batch article add / remove.
@RoutePage()
class AdminTopicManagePage extends ConsumerStatefulWidget {
  const AdminTopicManagePage({super.key});

  @override
  ConsumerState<AdminTopicManagePage> createState() => _AdminTopicManagePageState();
}

class _AdminTopicManagePageState extends ConsumerState<AdminTopicManagePage> {
  final TextEditingController _topicKey = TextEditingController();
  final TextEditingController _topicName = TextEditingController();
  final TextEditingController _sort = TextEditingController(text: '0');
  final TextEditingController _articleIds = TextEditingController();
  String? _selectedTopicKey;

  @override
  void dispose() {
    _topicKey.dispose();
    _topicName.dispose();
    _sort.dispose();
    _articleIds.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AsyncValue<List<GameTopic>> topics = ref.watch(adminTopicsProvider);
    final AdminActionState action = ref.watch(adminActionControllerProvider('topics'));
    return AdminPageFrame(
      title: '专题管理',
      child: ListView(
        children: <Widget>[
          AdminPageHeader(title: '专题管理', subtitle: '专题增删改、排序与文章批量加入 / 移出'),
          AdminFeedbackBanner(state: action),
          AdminSectionCard(
            title: '新增 / 编辑专题',
            child: Wrap(
              spacing: 10,
              runSpacing: 10,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: <Widget>[
                _input(_topicKey, '专题标识 key', width: 220),
                _input(_topicName, '专题名称', width: 240),
                _input(_sort, '排序', width: 100),
                FilledButton.tonal(
                  style: FilledButton.styleFrom(visualDensity: VisualDensity.compact),
                  onPressed: action.busy ? null : _saveTopic,
                  child: const Text('保存专题'),
                ),
              ],
            ),
          ),
          AdminSectionCard(
            title: '批量加入 / 移出文章',
            child: Wrap(
              spacing: 10,
              runSpacing: 10,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: <Widget>[
                SizedBox(
                  width: 240,
                  child: DropdownButtonFormField<String>(
                    isDense: true,
                    decoration: const InputDecoration(
                      labelText: '选择专题',
                      border: OutlineInputBorder(),
                    ),
                    initialValue: _selectedTopicKey,
                    items: topics.value
                        ?.map(
                          (GameTopic e) =>
                              DropdownMenuItem<String>(value: e.topicKey, child: Text(e.topicName)),
                        )
                        .toList(growable: false),
                    onChanged: (String? value) => setState(() => _selectedTopicKey = value),
                  ),
                ),
                SizedBox(width: 380, child: _input(_articleIds, '文章 ID（逗号 / 换行分隔）')),
                OutlinedButton(
                  style: OutlinedButton.styleFrom(visualDensity: VisualDensity.compact),
                  onPressed: action.busy || _selectedTopicKey == null
                      ? null
                      : () => _updateArticles(true),
                  child: const Text('批量加入'),
                ),
                OutlinedButton(
                  style: OutlinedButton.styleFrom(visualDensity: VisualDensity.compact),
                  onPressed: action.busy || _selectedTopicKey == null
                      ? null
                      : () => _updateArticles(false),
                  child: const Text('批量移出'),
                ),
              ],
            ),
          ),
          adminAsyncView(
            topics,
            (List<GameTopic> rows) => AdminDataTable<GameTopic>(
              rows: rows,
              idOf: (GameTopic e) => e.topicKey,
              selectedIds: _selectedTopicKey == null ? <String>{} : <String>{_selectedTopicKey!},
              onSelectionChanged: (Set<String> ids) {
                setState(() => _selectedTopicKey = ids.isEmpty ? null : ids.first);
              },
              columns: <AdminColumn<GameTopic>>[
                AdminColumn(label: '标识', cell: (GameTopic e) => e.topicKey, flex: 3),
                AdminColumn(label: '名称', cell: (GameTopic e) => e.topicName, flex: 4),
                AdminColumn(
                  label: '排序',
                  cell: (GameTopic e) => '${e.sort}',
                  flex: 1,
                  align: TextAlign.center,
                ),
                AdminColumn(
                  label: '文章数',
                  cell: (GameTopic e) => '${e.articleCount}',
                  flex: 2,
                  align: TextAlign.center,
                ),
              ],
              rowActions: (GameTopic row) => Wrap(
                spacing: 2,
                children: <Widget>[
                  TextButton(
                    onPressed: action.busy
                        ? null
                        : () {
                            setState(() {
                              _topicKey.text = row.topicKey;
                              _topicName.text = row.topicName;
                              _sort.text = '${row.sort}';
                            });
                          },
                    child: const Text('编辑'),
                  ),
                  TextButton(
                    onPressed: action.busy ? null : () => _deleteTopic(row.topicKey),
                    child: const Text('删除'),
                  ),
                ],
              ),
              emptyMessage: '暂无专题',
            ),
            emptyMessage: '暂无专题',
          ),
        ],
      ),
    );
  }

  Widget _input(TextEditingController controller, String label, {double width = 220}) => SizedBox(
    width: width,
    child: TextField(
      controller: controller,
      decoration: InputDecoration(
        labelText: label,
        isDense: true,
        border: const OutlineInputBorder(),
      ),
    ),
  );

  List<String> _splitIds() => _articleIds.text
      .split(RegExp(r'[,，\s;；\n]+'))
      .map((String e) => e.trim())
      .where((String e) => e.isNotEmpty)
      .toList(growable: false);

  Future<void> _saveTopic() async {
    final AdminRepository? repository = ref.read(adminRepositoryProvider);
    if (repository == null) return;
    await ref
        .read(adminActionControllerProvider('topics').notifier)
        .run(
          () => repository.saveTopic(
            topicKey: _topicKey.text.trim(),
            topicName: _topicName.text.trim(),
            sort: int.tryParse(_sort.text.trim()) ?? 0,
          ),
          successMessage: '专题已保存',
        );
    ref.invalidate(adminTopicsProvider);
  }

  Future<void> _deleteTopic(String key) async {
    final AdminRepository? repository = ref.read(adminRepositoryProvider);
    if (repository == null) return;
    final bool confirmed = await adminConfirm(context, title: '删除专题', message: '确定删除专题「$key」吗？');
    if (!confirmed || !mounted) return;
    await ref
        .read(adminActionControllerProvider('topics').notifier)
        .run(() => repository.deleteTopic(key), successMessage: '已删除专题 $key');
    ref.invalidate(adminTopicsProvider);
  }

  Future<void> _updateArticles(bool add) async {
    final AdminRepository? repository = ref.read(adminRepositoryProvider);
    final String? topicKey = _selectedTopicKey;
    final List<String> ids = _splitIds();
    if (repository == null || topicKey == null || ids.isEmpty) return;
    await ref.read(adminActionControllerProvider('topics').notifier).run(() async {
      for (final String id in ids) {
        if (add) {
          await repository.addTopicArticle(topicKey, id);
        } else {
          await repository.removeTopicArticle(topicKey, id);
        }
      }
      return null;
    }, successMessage: '${add ? '加入' : '移出'}专题完成：${ids.length} 篇');
    ref.invalidate(adminTopicsProvider);
  }
}
