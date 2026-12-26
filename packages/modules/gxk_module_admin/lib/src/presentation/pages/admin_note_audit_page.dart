import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gxk_contracts/gxk_contracts.dart';
import '../state/admin_providers.dart';
import '../widgets/admin_data_table.dart';
import '../widgets/admin_scaffold.dart';
import '../widgets/admin_widgets.dart';

/// `/admin/note-audit` — approve / revoke visibility of community notes.
@RoutePage()
class AdminNoteAuditPage extends ConsumerStatefulWidget {
  const AdminNoteAuditPage({super.key});

  @override
  ConsumerState<AdminNoteAuditPage> createState() => _AdminNoteAuditPageState();
}

class _AdminNoteAuditPageState extends ConsumerState<AdminNoteAuditPage> {
  final TextEditingController _keyword = TextEditingController();
  String _keywordQuery = '';
  int? _type;

  @override
  void dispose() {
    _keyword.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AsyncValue<List<AdminNote>> notes = ref.watch(adminNotesAuditProvider(_keywordQuery));
    final AdminActionState action = ref.watch(adminActionControllerProvider('note-audit'));
    return AdminPageFrame(
      title: '留言审核',
      child: Column(
        children: <Widget>[
          AdminPageHeader(title: '留言 / 意见审核', subtitle: '通过展示或撤销展示，可按类型与关键字过滤'),
          AdminToolbar(
            controller: _keyword,
            hint: '搜索留言内容 / ID',
            onSearch: (String value) => setState(() => _keywordQuery = value.trim()),
            actions: <Widget>[
              for (final (String label, int? value) in const <(String, int?)>[
                ('全部', null),
                ('求资源', 1),
                ('意见', 2),
              ])
                FilterChip(
                  visualDensity: VisualDensity.compact,
                  label: Text(label),
                  selected: _type == value,
                  showCheckmark: false,
                  onSelected: (_) => setState(() => _type = value),
                ),
            ],
          ),
          AdminFeedbackBanner(state: action),
          Expanded(
            child: adminAsyncView(notes, (List<AdminNote> rows) {
              final List<AdminNote> filtered = _type == null
                  ? rows
                  : rows.where((AdminNote e) => e.type == _type).toList(growable: false);
              return AdminDataTable<AdminNote>(
                rows: filtered,
                idOf: (AdminNote e) => e.noteId,
                columns: <AdminColumn<AdminNote>>[
                  AdminColumn(label: 'ID', cell: (AdminNote e) => e.noteId, flex: 2),
                  AdminColumn(label: '内容', cell: (AdminNote e) => e.content, flex: 7),
                  AdminColumn(label: '类型', cell: (AdminNote e) => '${e.type}', flex: 1),
                  AdminColumn(
                    label: '状态',
                    cell: (AdminNote e) => e.visible ? '已展示' : '待审核',
                    flex: 2,
                  ),
                  AdminColumn(
                    label: '时间',
                    cell: (AdminNote e) => e.createTime?.toString().split('.').first ?? '-',
                    flex: 2,
                  ),
                ],
                rowActions: (AdminNote row) => Wrap(
                  spacing: 2,
                  children: <Widget>[
                    TextButton(
                      onPressed: action.busy ? null : () => _setVisible(row.noteId, true),
                      child: const Text('通过'),
                    ),
                    TextButton(
                      onPressed: action.busy ? null : () => _setVisible(row.noteId, false),
                      child: const Text('撤销'),
                    ),
                  ],
                ),
                emptyMessage: '暂无需要审核的留言',
              );
            }, emptyMessage: '暂无需要审核的留言'),
          ),
        ],
      ),
    );
  }

  Future<void> _setVisible(String noteId, bool visible) async {
    final AdminRepository? repository = ref.read(adminRepositoryProvider);
    if (repository == null) return;
    await ref
        .read(adminActionControllerProvider('note-audit').notifier)
        .run(
          () => repository.setNoteVisible(noteId, visible),
          successMessage: visible ? '已通过展示' : '已撤销展示',
        );
    ref.invalidate(adminNotesAuditProvider);
  }
}
