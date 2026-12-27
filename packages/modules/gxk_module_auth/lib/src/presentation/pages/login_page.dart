import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:get_it/get_it.dart';
import 'package:gxk_contracts/gxk_contracts.dart';
import 'package:gxk_l10n/gxk_l10n.dart';
import 'package:gxk_module_auth/src/presentation/state/auth_controller.dart';
import 'package:gxk_ui/gxk_ui.dart';

/// Email + password sign-in form. The password is encrypted inside
/// [AuthRepositoryImpl] before it leaves the device.
@RoutePage()
class LoginPage extends ConsumerStatefulWidget {
  const LoginPage({super.key});

  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  bool _obscure = true;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final Strings t = context.t;
    if (!(_formKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();

    final bool ok = await ref.read(authControllerProvider.notifier).login(
          email: _emailController.text.trim(),
          password: _passwordController.text,
        );
    if (!mounted) return;
    final AuthState state = ref.read(authControllerProvider);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            ok ? t.login.success : t.login.failed(message: state.errorMessage ?? t.common.unknownError),
          ),
        ),
      );
    if (ok && context.router.canPop()) {
      await context.router.maybePop();
    }
  }

  Future<void> _openRegister() async {
    FocusScope.of(context).unfocus();
    if (GetIt.I.isRegistered<AuthNavigator>()) {
      await GetIt.I<AuthNavigator>().openRegister();
      return;
    }
    await pushRoutePath(context.router, AppRoutePaths.register);
  }

  Future<void> _openForgotPassword() async {
    FocusScope.of(context).unfocus();
    if (GetIt.I.isRegistered<AuthNavigator>()) {
      await GetIt.I<AuthNavigator>().openForgotPassword();
      return;
    }
    await pushRoutePath(context.router, AppRoutePaths.forgotPassword);
  }

  @override
  Widget build(BuildContext context) {
    final Strings t = context.t;
    final ThemeData theme = Theme.of(context);
    final bool submitting = ref.watch(authControllerProvider.select((AuthState s) => s.submitting));

    return Scaffold(
      appBar: AppBar(title: Text(t.login.title)),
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
                  Assets.images.brandLogo.image(width: 72, height: 72),
                  const SizedBox(height: 16),
                  Text(
                    t.login.title,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    t.login.subtitle,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.outline),
                  ),
                  const SizedBox(height: 24),
                  TextFormField(
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    autofillHints: const <String>[AutofillHints.email],
                    enabled: !submitting,
                    decoration: InputDecoration(
                      labelText: t.login.email,
                      prefixIcon: const Icon(Icons.alternate_email_rounded),
                    ),
                    validator: (String? value) {
                      final String v = value?.trim() ?? '';
                      if (v.isEmpty) return t.login.emailRequired;
                      if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v)) {
                        return t.login.emailInvalid;
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _passwordController,
                    obscureText: _obscure,
                    enabled: !submitting,
                    autofillHints: const <String>[AutofillHints.password],
                    onFieldSubmitted: (_) => submitting ? null : _submit(),
                    decoration: InputDecoration(
                      labelText: t.login.password,
                      prefixIcon: const Icon(Icons.lock_outline_rounded),
                      suffixIcon: IconButton(
                        onPressed: () => setState(() => _obscure = !_obscure),
                        icon: Icon(_obscure ? Icons.visibility_rounded : Icons.visibility_off_rounded),
                      ),
                    ),
                    validator: (String? value) {
                      final String v = value ?? '';
                      if (v.isEmpty) return t.login.passwordRequired;
                      if (v.length < 6) return t.login.passwordTooShort;
                      return null;
                    },
                  ),
                  const SizedBox(height: 22),
                  FilledButton(
                    onPressed: submitting ? null : _submit,
                    child: submitting
                        ? Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: <Widget>[
                              const SizedBox.square(
                                dimension: 16,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              ),
                              const SizedBox(width: 10),
                              Text(t.login.submitting),
                            ],
                          )
                        : Text(t.login.submit),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: <Widget>[
                      TextButton(
                        onPressed: submitting ? null : _openForgotPassword,
                        child: Text(t.login.forgotPassword),
                      ),
                    ],
                  ),
                  const Divider(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: <Widget>[
                      Text(
                        t.login.noAccount,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.outline,
                        ),
                      ),
                      TextButton(
                        onPressed: submitting ? null : _openRegister,
                        child: Text(t.login.goRegister),
                      ),
                    ],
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
