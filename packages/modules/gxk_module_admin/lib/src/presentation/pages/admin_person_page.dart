import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gxk_contracts/gxk_contracts.dart';
import '../state/admin_providers.dart';
import '../widgets/admin_scaffold.dart';
import '../widgets/admin_widgets.dart';
import 'package:gxk_ui/gxk_ui.dart';

/// `/admin/person` — administrator profile, membership status and activity links.
@RoutePage()
class AdminPersonPage extends ConsumerWidget {
  const AdminPersonPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<AdminAccessState> access = ref.watch(adminAccessProvider);
    final AuthRepository? auth = ref.watch(adminAuthRepositoryProvider);
    final AuthSession? session = auth?.currentSession;
    final AsyncValue<UserProfile> profileAsync = ref.watch(adminProfileProvider);
    final ThemeData theme = Theme.of(context);

    return AdminPageFrame(
      title: '管理端资料',
      child: ListView(
        children: <Widget>[
          AdminPageHeader(title: '基本资料与活动', subtitle: '管理员账号、会员状态与打卡 / 抽奖 / 激活码入口'),
          AdminFeedbackBanner(
            state: AdminActionState(
              failure: access.value?.failure,
              message: access.value?.failure?.message,
            ),
          ),
          AdminSectionCard(
            title: '账号资料',
            child: profileAsync.when(
              loading: () => const GxkLoadingView(),
              error: (Object error, _) =>
                  Text('获取资料失败：${adminFailureText(error)}', style: theme.textTheme.bodySmall),
              data: (UserProfile profile) => Wrap(
                spacing: 18,
                runSpacing: 10,
                children: <Widget>[
                  _info(
                    context,
                    '昵称',
                    profile.name.isNotEmpty ? profile.name : (session?.user.name ?? '-'),
                  ),
                  _info(
                    context,
                    '邮箱',
                    profile.email.isNotEmpty ? profile.email : (session?.user.email ?? '-'),
                  ),
                  _info(context, '积分', '${profile.points}'),
                  _info(
                    context,
                    '会员状态',
                    profile.isPermanent
                        ? '永久会员'
                        : (profile.vipExpireDate != null ? '${profile.vipExpireDate}' : '普通用户'),
                  ),
                  _info(
                    context,
                    '角色',
                    profile.isAdmin || (session?.user.isAdmin ?? false) ? '管理员' : '用户',
                  ),
                ],
              ),
            ),
          ),
          AdminSectionCard(
            title: '活动快捷入口',
            child: Wrap(
              spacing: 10,
              runSpacing: 10,
              children: <Widget>[
                for (final (String label, String path) in const <(String, String)>[
                  ('每日打卡', '/membership/checkin'),
                  ('积分抽奖', '/membership/lottery'),
                  ('限时抽奖', '/membership/limited-lottery'),
                  ('激活码兑换', '/membership/activate'),
                ])
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(visualDensity: VisualDensity.compact),
                    onPressed: () => _openPath(context, path),
                    icon: const Icon(Icons.open_in_new, size: 16),
                    label: Text(label),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _info(BuildContext context, String label, String value) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: <Widget>[
      Text(label, style: Theme.of(context).textTheme.labelSmall),
      const SizedBox(height: 2),
      Text(value, style: Theme.of(context).textTheme.bodyMedium),
    ],
  );

  Future<void> _openPath(BuildContext context, String path) => adminNavigate(context, path);
}
