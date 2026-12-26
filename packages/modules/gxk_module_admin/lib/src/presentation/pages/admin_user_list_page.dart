import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gxk_contracts/gxk_contracts.dart';
import '../state/admin_providers.dart';
import '../widgets/admin_data_table.dart';
import '../widgets/admin_scaffold.dart';
import '../widgets/admin_widgets.dart';

/// `/admin/users` — user list with membership status and keyword search.
@RoutePage()
class AdminUserListPage extends ConsumerStatefulWidget {
  const AdminUserListPage({super.key});

  @override
  ConsumerState<AdminUserListPage> createState() => _AdminUserListPageState();
}

class _AdminUserListPageState extends ConsumerState<AdminUserListPage> {
  final TextEditingController _keyword = TextEditingController();
  String _keywordQuery = '';

  @override
  void dispose() {
    _keyword.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AsyncValue<List<AdminUser>> users = ref.watch(adminUsersProvider(_keywordQuery));
    return AdminPageFrame(
      title: '用户列表',
      child: Column(
        children: <Widget>[
          AdminPageHeader(title: '用户列表', subtitle: '用户名 / 邮箱 / ID 搜索，会员状态与到期时间'),
          AdminToolbar(
            controller: _keyword,
            hint: '搜索用户名 / 邮箱 / ID',
            onSearch: (String value) => setState(() => _keywordQuery = value.trim()),
          ),
          Expanded(
            child: adminAsyncView(
              users,
              (List<AdminUser> rows) => AdminDataTable<AdminUser>(
                rows: rows,
                idOf: (AdminUser e) => e.id,
                columns: <AdminColumn<AdminUser>>[
                  AdminColumn(label: 'ID', cell: (AdminUser e) => e.id, flex: 3),
                  AdminColumn(label: '用户名', cell: (AdminUser e) => e.name, flex: 3),
                  AdminColumn(label: '邮箱', cell: (AdminUser e) => e.email, flex: 4),
                  AdminColumn(label: '会员', cell: _vipText, flex: 2),
                  AdminColumn(label: '角色', cell: _roleText, flex: 2),
                  AdminColumn(label: '到期时间', cell: _expireText, flex: 3),
                ],
                emptyMessage: '暂无用户数据',
              ),
              emptyMessage: '暂无用户数据',
            ),
          ),
        ],
      ),
    );
  }

  static String _vipText(AdminUser e) {
    if (e.isPermanent) return '永久会员';
    return e.isVip ? '会员' : '普通';
  }

  static String _roleText(AdminUser e) => e.isAdmin ? '管理员' : '用户';

  static String _expireText(AdminUser e) => e.vipExpireDate?.toString().split(' ').first ?? '-';
}
