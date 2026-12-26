import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gxk_contracts/gxk_contracts.dart';
import 'package:gxk_module_system/src/data/system_static_data.dart';
import 'package:gxk_module_system/src/presentation/l10n/system_labels.dart';
import 'package:gxk_module_system/src/presentation/state/system_providers.dart';
import 'package:gxk_module_system/src/presentation/widgets/system_widgets.dart';

/// `/system/support` — delegates to [MembershipNavigator.openSupport] when
/// available; otherwise renders static sponsorship tiers and guidance.
@RoutePage()
class SystemSupportPage extends ConsumerStatefulWidget {
  const SystemSupportPage({super.key});

  @override
  ConsumerState<SystemSupportPage> createState() => _SystemSupportPageState();
}

class _SystemSupportPageState extends ConsumerState<SystemSupportPage> {
  bool _delegated = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _delegateIfAvailable());
  }

  Future<void> _delegateIfAvailable() async {
    if (_delegated || !mounted) return;
    final MembershipNavigator? membership = ref.read(systemMembershipNavigatorProvider);
    if (membership == null) return;
    _delegated = true;
    await membership.openSupport();
  }

  @override
  Widget build(BuildContext context) {
    final SystemLabels labels = SystemLabels.of(context);
    final MembershipNavigator? membership = ref.watch(systemMembershipNavigatorProvider);

    return Scaffold(
      appBar: AppBar(title: Text(labels.support)),
      body: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final bool desktop = constraints.maxWidth >= 900;
          final Widget content = membership != null
              ? _DelegationCard(labels: labels, onOpen: _delegateIfAvailable)
              : _StaticSupportView(labels: labels, desktop: desktop);
          return SingleChildScrollView(
            padding: EdgeInsets.all(desktop ? 20 : 12),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1080),
                child: content,
              ),
            ),
          );
        },
      ),
    );
  }
}

class _DelegationCard extends StatelessWidget {
  const _DelegationCard({required this.labels, required this.onOpen});

  final SystemLabels labels;
  final Future<void> Function() onOpen;

  @override
  Widget build(BuildContext context) {
    return SystemSectionCard(
      title: labels.supportOpening,
      icon: Icons.volunteer_activism_outlined,
      body: labels.supportHint,
      child: Padding(
        padding: const EdgeInsets.only(top: 16),
        child: FilledButton.tonal(onPressed: onOpen, child: Text(labels.openSupport)),
      ),
    );
  }
}

class _StaticSupportView extends StatelessWidget {
  const _StaticSupportView({required this.labels, required this.desktop});

  final SystemLabels labels;
  final bool desktop;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Widget tiers = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        SystemSectionCard(
          title: labels.support,
          icon: Icons.workspace_premium_outlined,
          body: '${labels.supportHint} ${labels.supportUnavailable}',
        ),
        const SizedBox(height: 12),
        for (final ({String title, int coins, String benefit}) tier
            in SystemStaticData.supportTiers)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: <Widget>[
                    Icon(
                      Icons.volunteer_activism_outlined,
                      size: 28,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(tier.title, style: theme.textTheme.titleMedium),
                          const SizedBox(height: 2),
                          Text(
                            labels.coins(tier.coins),
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.primary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(tier.benefit, style: theme.textTheme.bodySmall),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        Card(
          child: ListTile(
            leading: const Icon(Icons.smartphone_outlined),
            title: Text(labels.freeViaMiniProgram),
          ),
        ),
      ],
    );

    final Widget qr = SystemSectionCard(
      title: labels.aboutDonate,
      icon: Icons.qr_code_outlined,
      body: labels.supportHint,
      child: SystemQrPlaceholder(label: '${labels.aboutDonate} · ${labels.qrPlaceholder}'),
    );

    if (desktop) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Expanded(child: tiers),
          const SizedBox(width: 20),
          SizedBox(width: 320, child: qr),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[tiers, const SizedBox(height: 12), qr],
    );
  }
}
