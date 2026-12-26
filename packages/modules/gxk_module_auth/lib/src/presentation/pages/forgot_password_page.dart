import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gxk_core/gxk_core.dart';
import 'package:gxk_l10n/gxk_l10n.dart';
import 'package:gxk_module_auth/src/presentation/state/auth_controller.dart';
import 'package:gxk_ui/gxk_ui.dart';

/// Email verification code password reset form.
@RoutePage()
class ForgotPasswordPage extends ConsumerStatefulWidget {
  const ForgotPasswordPage({super.key});

  @override
  ConsumerState<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends ConsumerState<ForgotPasswordPage> {
  static final RegExp _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
  static final RegExp _codePattern = RegExp(r'^\d{6}$');

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _codeController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  bool _obscure = true;
  bool _submitting = false;
  bool _sendingCode = false;
  int _cooldown = 0;
  Timer? _cooldownTimer;

  @override
  void dispose() {
    _cooldownTimer?.cancel();
    _emailController.dispose();
    _codeController.dispose();
    _passwordController.dispose();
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
      await ref.read(authRepositoryProvider).sendResetCode(email);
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
          .resetPassword(
            email: _emailController.text.trim(),
            code: _codeController.text.trim(),
            newPassword: _passwordController.text,
          );
      _snack('密码已重置，请重新登录');
      if (mounted && context.router.canPop()) {
        await context.router.maybePop();
      }
    } catch (error) {
      _snack('重置密码失败：${_failureText(error, t.common.unknownError)}');
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final bool busy = _submitting || _sendingCode;

    return Scaffold(
      appBar: AppBar(title: const Text('找回密码')),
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
                    '找回密码',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '通过邮箱验证码重置登录密码',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.outline),
                  ),
                  const SizedBox(height: 22),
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
                      labelText: '新密码',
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
                              const Text('重置中…'),
                            ],
                          )
                        : const Text('重置密码'),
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
