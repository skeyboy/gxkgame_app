import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:get_it/get_it.dart';
import 'package:gxk_contracts/gxk_contracts.dart';
import 'package:gxk_core/gxk_core.dart';
import 'package:gxk_l10n/gxk_l10n.dart';
import 'package:gxk_module_auth/src/data/auth_mapper.dart';
import 'package:gxk_module_auth/src/presentation/state/auth_controller.dart';
import 'package:gxk_module_auth/src/presentation/state/profile_providers.dart';

/// User profile page: membership status, expiry, nickname editing, password
/// change and logout. Unauthenticated visitors are guided to `/login`.
@RoutePage()
class ProfilePage extends ConsumerStatefulWidget {
  const ProfilePage({super.key});

  @override
  ConsumerState<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends ConsumerState<ProfilePage> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController();

  UserProfile? _profile;
  bool _loading = true;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _snack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  String _failureText(Object error, String fallback) =>
      error is AppFailure ? error.message : fallback;

  Future<void> _load() async {
    final AuthSession? session = ref.read(authRepositoryProvider).currentSession;
    if (session == null) {
      if (mounted) setState(() => _loading = false);
      return;
    }
    final UserProfile local = session.user.toProfile();
    if (mounted) {
      setState(() {
        _profile = local;
        _nameController.text = local.name;
        _loading = false;
      });
    }
    try {
      final UserProfile remote = await ref.read(profileRepositoryProvider).fetchProfile();
      if (!mounted) return;
      setState(() {
        _profile = remote;
        _nameController.text = remote.name;
        _error = null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = _failureText(error, '获取用户资料失败'));
    }
  }

  Future<void> _goToLogin() async {
    if (GetIt.I.isRegistered<AuthNavigator>()) {
      await GetIt.I<AuthNavigator>().openLogin();
      return;
    }
    final PageRouteInfo? route = context.router.buildPageRoute(AppRoutePaths.login);
    if (route != null) await context.router.replace<void>(route);
  }

  Future<void> _saveName() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final String name = _nameController.text.trim();
    setState(() => _saving = true);
    try {
      await ref.read(profileRepositoryProvider).saveProfile(name: name);
      if (!mounted) return;
      setState(() {
        _profile = (_profile ?? UserProfile(id: '')).copyWith(name: name);
        _error = null;
      });
      _snack('资料已保存');
    } catch (error) {
      _snack('保存资料失败：${_failureText(error, context.t.common.unknownError)}');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _showChangePasswordDialog() async {
    await showDialog<void>(
      context: context,
      builder: (BuildContext context) => const _ChangePasswordDialog(),
    );
  }

  Future<void> _logout() async {
    await ref.read(authControllerProvider.notifier).logout();
    if (!mounted) return;
    final PageRouteInfo? route = context.router.buildPageRoute(AppRoutePaths.login);
    if (route != null) await context.router.replace<void>(route);
  }

  String _membershipLabel(UserProfile profile) {
    if (profile.isPermanent) return '永久会员';
    final DateTime? exp = profile.vipExpireDate;
    if (exp != null) {
      final String date =
          '${exp.year}-${exp.month.toString().padLeft(2, '0')}-${exp.day.toString().padLeft(2, '0')}';
      return '会员 · 到期 $date';
    }
    return '普通用户';
  }

  @override
  Widget build(BuildContext context) {
    final Strings t = context.t;
    final ThemeData theme = Theme.of(context);
    final UserProfile? profile = _profile;

    return Scaffold(
      appBar: AppBar(title: const Text('个人资料')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : profile == null
                ? Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      const Icon(Icons.person_off_outlined, size: 56),
                      const SizedBox(height: 12),
                      const Text('未登录，登录后可查看与编辑个人资料'),
                      const SizedBox(height: 16),
                      FilledButton(onPressed: _goToLogin, child: Text(t.nav.login)),
                    ],
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            children: <Widget>[
                              CircleAvatar(
                                radius: 36,
                                child: Text(
                                  profile.name.isNotEmpty ? profile.name.substring(0, 1) : '?',
                                  style: theme.textTheme.headlineMedium,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                profile.name,
                                style: theme.textTheme.titleLarge?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Wrap(
                                spacing: 8,
                                alignment: WrapAlignment.center,
                                children: <Widget>[
                                  Chip(label: Text(_membershipLabel(profile))),
                                  if (profile.isAdmin) Chip(label: Text(t.home.adminBadge)),
                                  Chip(label: Text('积分 ${profile.points}')),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Text(
                                '邮箱：${profile.email.isEmpty ? '未设置' : profile.email}',
                                style: theme.textTheme.bodySmall,
                              ),
                              Text(
                                '用户 ID：${profile.id}',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.outline,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (_error != null) ...<Widget>[
                        const SizedBox(height: 12),
                        Row(
                          children: <Widget>[
                            Expanded(
                              child: Text(
                                _error!,
                                style: TextStyle(color: theme.colorScheme.error),
                              ),
                            ),
                            TextButton(onPressed: _load, child: Text(t.common.retry)),
                          ],
                        ),
                      ],
                      const SizedBox(height: 20),
                      Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: <Widget>[
                            TextFormField(
                              controller: _nameController,
                              enabled: !_saving,
                              decoration: const InputDecoration(
                                labelText: '昵称',
                                prefixIcon: Icon(Icons.edit_outlined),
                              ),
                              validator: (String? value) {
                                final String v = value?.trim() ?? '';
                                if (v.length < 3 || v.length > 50) {
                                  return '用户名需为 3–50 个字符';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 12),
                            FilledButton(
                              onPressed: _saving ? null : _saveName,
                              child: Text(_saving ? '保存中…' : '保存资料'),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: _showChangePasswordDialog,
                        icon: const Icon(Icons.lock_reset_outlined),
                        label: const Text('修改密码'),
                      ),
                      const SizedBox(height: 24),
                      FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: theme.colorScheme.errorContainer,
                          foregroundColor: theme.colorScheme.onErrorContainer,
                        ),
                        onPressed: _logout,
                        icon: const Icon(Icons.logout_rounded),
                        label: Text(t.nav.logout),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

class _ChangePasswordDialog extends ConsumerStatefulWidget {
  const _ChangePasswordDialog();

  @override
  ConsumerState<_ChangePasswordDialog> createState() => _ChangePasswordDialogState();
}

class _ChangePasswordDialogState extends ConsumerState<_ChangePasswordDialog> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _oldController = TextEditingController();
  final TextEditingController _newController = TextEditingController();
  bool _submitting = false;

  @override
  void dispose() {
    _oldController.dispose();
    _newController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _submitting = true);
    try {
      await ref
          .read(profileRepositoryProvider)
          .changePassword(oldPassword: _oldController.text, newPassword: _newController.text);
      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('密码已修改')));
    } catch (error) {
      if (!mounted) return;
      final String message = error is AppFailure ? error.message : '修改密码失败';
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(message)));
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final Strings t = context.t;
    return AlertDialog(
      title: const Text('修改密码'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            TextFormField(
              controller: _oldController,
              obscureText: true,
              enabled: !_submitting,
              decoration: const InputDecoration(labelText: '原密码'),
              validator: (String? value) => (value ?? '').isEmpty ? '请输入原密码' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _newController,
              obscureText: true,
              enabled: !_submitting,
              decoration: const InputDecoration(labelText: '新密码'),
              validator: (String? value) {
                final String v = value ?? '';
                if (v.isEmpty) return t.login.passwordRequired;
                if (v.length < 6) return t.login.passwordTooShort;
                return null;
              },
            ),
          ],
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: _submitting ? null : () => Navigator.of(context).pop(),
          child: Text(t.common.back),
        ),
        FilledButton(onPressed: _submitting ? null : _submit, child: const Text('确认修改')),
      ],
    );
  }
}
