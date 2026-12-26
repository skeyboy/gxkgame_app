import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gxk_core/gxk_core.dart';
import 'package:gxk_l10n/gxk_l10n.dart';
import 'package:gxk_module_auth/src/presentation/state/auth_controller.dart';
import 'package:gxk_ui/gxk_ui.dart';

/// Registration form: username (3–50), email verification code (6 digits),
/// password (>= 6) and confirmation. The password is AES-encrypted inside
/// [AuthRepositoryImpl] before it leaves the device.
@RoutePage()
class RegisterPage extends ConsumerStatefulWidget {
  const RegisterPage({super.key});

  @override
  ConsumerState<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends ConsumerState<RegisterPage> {
  static final RegExp _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
  static final RegExp _codePattern = RegExp(r'^\d{6}$');

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _codeController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmController = TextEditingController();

  bool _obscure = true;
  bool _submitting = false;
  bool _sendingCode = false;
  int _cooldown = 0;
  Timer? _cooldownTimer;

  @override
  void dispose() {
    _cooldownTimer?.cancel();
    _nameController.dispose();
    _emailController.dispose();
    _codeController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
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

  void _startCooldown() {
    _cooldownTimer?.cancel();
    setState(() => _cooldown = 60);
    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (Timer timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_cooldown <= 1) {
        timer.cancel();
        setState(() => _cooldown = 0);
      } else {
        setState(() => _cooldown--);
      }
    });
  }

  Future<void> _sendCode() async {
    final String email = _emailController.text.trim();
    if (!_emailPattern.hasMatch(email)) {
      _snack(context.t.login.emailInvalid);
      return;
    }
    setState(() => _sendingCode = true);
    try {
      await ref.read(authRepositoryProvider).sendRegisterCode(email);
      if (!mounted) return;
      _startCooldown();
      _snack('验证码已发送');
    } catch (error) {
      _snack(_failureText(error, '发送验证码失败'));
    } finally {
      if (mounted) setState(() => _sendingCode = false);
    }
  }

  Future<void> _submit() async {
    final Strings t = context.t;
    if (!(_formKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();
    setState(() => _submitting = true);
    try {
      await ref
          .read(authRepositoryProvider)
          .register(
            email: _emailController.text.trim(),
            name: _nameController.text.trim(),
            code: _codeController.text.trim(),
            password: _passwordController.text,
          );
      _snack(t.login.success);
      if (mounted && context.router.canPop()) {
        await context.router.maybePop();
      }
    } catch (error) {
      _snack('注册失败：${_failureText(error, t.common.unknownError)}');
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final bool busy = _submitting || _sendingCode;

    return Scaffold(
      appBar: AppBar(title: const Text('注册账号')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Assets.images.brandLogo.image(width: 64, height: 64),
                  const SizedBox(height: 14),
                  Text(
                    '注册账号',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '密码将经 AES-256-CBC 加密后提交',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.outline),
                  ),
                  const SizedBox(height: 22),
                  TextFormField(
                    controller: _nameController,
                    enabled: !busy,
                    decoration: const InputDecoration(
                      labelText: '用户名',
                      prefixIcon: Icon(Icons.person_outline_rounded),
                    ),
                    validator: (String? value) {
                      final String v = value?.trim() ?? '';
                      if (v.length < 3 || v.length > 50) return '用户名需为 3–50 个字符';
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    autofillHints: const <String>[AutofillHints.email],
                    enabled: !busy,
                    decoration: InputDecoration(
                      labelText: context.t.login.email,
                      prefixIcon: const Icon(Icons.alternate_email_rounded),
                    ),
                    validator: (String? value) {
                      final String v = value?.trim() ?? '';
                      if (v.isEmpty) return context.t.login.emailRequired;
                      if (!_emailPattern.hasMatch(v)) return context.t.login.emailInvalid;
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Expanded(
                        child: TextFormField(
                          controller: _codeController,
                          keyboardType: TextInputType.number,
                          maxLength: 6,
                          enabled: !busy,
                          decoration: const InputDecoration(
                            labelText: '邮箱验证码',
                            counterText: '',
                            prefixIcon: Icon(Icons.mark_email_read_outlined),
                          ),
                          validator: (String? value) {
                            final String v = value?.trim() ?? '';
                            if (!_codePattern.hasMatch(v)) return '请输入 6 位验证码';
                            return null;
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: OutlinedButton(
                          onPressed: _sendingCode || _cooldown > 0 || _submitting
                              ? null
                              : _sendCode,
                          child: Text(_cooldown > 0 ? '${_cooldown}s' : '发送验证码'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _passwordController,
                    obscureText: _obscure,
                    enabled: !_submitting,
                    autofillHints: const <String>[AutofillHints.newPassword],
                    decoration: InputDecoration(
                      labelText: context.t.login.password,
                      prefixIcon: const Icon(Icons.lock_outline_rounded),
                      suffixIcon: IconButton(
                        onPressed: () => setState(() => _obscure = !_obscure),
                        icon: Icon(
                          _obscure ? Icons.visibility_rounded : Icons.visibility_off_rounded,
                        ),
                      ),
                    ),
                    validator: (String? value) {
                      final String v = value ?? '';
                      if (v.isEmpty) return context.t.login.passwordRequired;
                      if (v.length < 6) return context.t.login.passwordTooShort;
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _confirmController,
                    obscureText: _obscure,
                    enabled: !_submitting,
                    decoration: const InputDecoration(
                      labelText: '确认密码',
                      prefixIcon: Icon(Icons.lock_reset_outlined),
                    ),
                    validator: (String? value) {
                      if (value != _passwordController.text) return '两次输入的密码不一致';
                      return null;
                    },
                    onFieldSubmitted: (_) => _submitting ? null : _submit(),
                  ),
                  const SizedBox(height: 22),
                  FilledButton(
                    onPressed: _submitting ? null : _submit,
                    child: _submitting
                        ? Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: <Widget>[
                              const SizedBox.square(
                                dimension: 16,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              ),
                              const SizedBox(width: 10),
                              const Text('注册中…'),
                            ],
                          )
                        : const Text('注册'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
