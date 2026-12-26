import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gxk_contracts/gxk_contracts.dart';
import 'package:gxk_module_membership/src/presentation/l10n/membership_labels.dart';
import 'package:gxk_module_membership/src/presentation/state/membership_providers.dart';
import 'package:gxk_ui/gxk_ui.dart';

/// Adaptive scaffold shared by all membership pages: desktop constrains the
/// content column, mobile fills the width.
class MembershipScaffold extends StatelessWidget {
  const MembershipScaffold({
    super.key,
    required this.title,
    required this.child,
    this.actions,
    this.floatingActionButton,
  });

  final String title;
  final Widget child;
  final List<Widget>? actions;
  final Widget? floatingActionButton;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title), actions: actions),
      floatingActionButton: floatingActionButton,
      body: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final bool desktop = constraints.maxWidth >= 900;
          final Widget content = SizedBox(width: desktop ? 960 : double.infinity, child: child);
          return Center(
            child: SingleChildScrollView(
              padding: EdgeInsets.all(desktop ? 24 : 16),
              child: content,
            ),
          );
        },
      ),
    );
  }
}

/// Guards member-only pages: shows a loading state while a persisted session
/// restores, otherwise prompts the user to `/login`.
class MembershipLoginGate extends ConsumerWidget {
  const MembershipLoginGate({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<AuthSession?> session = ref.watch(membershipSessionProvider);
    final bool restoring = ref.watch(membershipTokenRestoringProvider);
    final AuthSession? value = session.value;

    if (restoring || (session.isLoading && value == null)) {
      return GxkLoadingView(message: MembershipLabels.of(context).restoring);
    }
    if (value == null) return const MembershipLoginPrompt();
    return child;
  }
}

/// Login prompt embedded in gated pages, with an explicit `/login` action.
class MembershipLoginPrompt extends ConsumerWidget {
  const MembershipLoginPrompt({super.key, this.message});

  final String? message;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final MembershipLabels labels = MembershipLabels.of(context);
    final MembershipNavigationActions actions = ref.watch(membershipNavigationActionsProvider);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(
              Icons.lock_outline_rounded,
              size: 44,
              color: Theme.of(context).colorScheme.outline,
            ),
            const SizedBox(height: 12),
            Text(
              message ?? labels.loginRequired,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyLarge,
            ),
            const SizedBox(height: 16),
            FilledButton(onPressed: actions.openLogin, child: Text(labels.loginNow)),
          ],
        ),
      ),
    );
  }
}

/// Inline status banner for action errors and confirmations.
class MembershipMessageBanner extends StatelessWidget {
  const MembershipMessageBanner({super.key, required this.message, this.isError = true});

  final String message;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Color color = isError ? theme.colorScheme.error : theme.colorScheme.primary;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: <Widget>[
          Icon(
            isError ? Icons.error_outline_rounded : Icons.check_circle_outline_rounded,
            size: 18,
            color: color,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(message, style: theme.textTheme.bodyMedium?.copyWith(color: color)),
          ),
        ],
      ),
    );
  }
}
