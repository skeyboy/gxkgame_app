import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gxk_contracts/gxk_contracts.dart';
import 'package:gxk_module_membership/src/data/membership_mapper.dart';
import 'package:gxk_module_membership/src/presentation/l10n/membership_labels.dart';
import 'package:gxk_module_membership/src/presentation/state/membership_providers.dart';
import 'package:gxk_module_membership/src/presentation/widgets/membership_widgets.dart';
import 'package:gxk_ui/gxk_ui.dart';

/// `/membership/support` — three sponsorship tiers, WeChat QR payment and
/// bounded `queryStatus` polling.
@RoutePage()
class SupportPage extends ConsumerWidget {
  const SupportPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final MembershipLabels labels = MembershipLabels.of(context);
    final MembershipActionState<PaymentOrder> state = ref.watch(
      membershipSupportPaymentControllerProvider,
    );
    final SupportPaymentController controller = ref.read(
      membershipSupportPaymentControllerProvider.notifier,
    );
    final PaymentOrder? order = state.data;

    return MembershipScaffold(
      title: labels.support,
      child: MembershipLoginGate(
        child: LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final bool desktop = constraints.maxWidth >= 900;
            final Widget tiers = Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Text(labels.supportHint),
                const SizedBox(height: 12),
                ...<Widget>[
                  for (final _Tier tier in _tiers(labels))
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _TierCard(
                        tier: tier,
                        busy: state.submitting,
                        onSelect: () => controller.startPayment(tier.tier),
                      ),
                    ),
                ],
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.smartphone_outlined),
                    title: Text(labels.miniProgramFree),
                  ),
                ),
              ],
            );
            final Widget payment = _PaymentPanel(
              labels: labels,
              state: state,
              order: order,
              onCancel: controller.cancelPolling,
              onCheck: () => controller.checkStatus(order!.orderId),
            );
            return desktop
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Expanded(child: tiers),
                      const SizedBox(width: 24),
                      SizedBox(width: 340, child: payment),
                    ],
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[tiers, const SizedBox(height: 16), payment],
                  );
          },
        ),
      ),
    );
  }
}

class _Tier {
  const _Tier(this.tier, this.title, this.coins, this.icon);

  final int tier;
  final String title;
  final String coins;
  final IconData icon;
}

List<_Tier> _tiers(MembershipLabels labels) => <_Tier>[
  _Tier(
    MembershipPlans.monthlyTier,
    labels.monthlyPlan,
    labels.coins(8),
    Icons.calendar_month_outlined,
  ),
  _Tier(
    MembershipPlans.quarterlyTier,
    labels.quarterlyPlan,
    labels.coins(20),
    Icons.date_range_outlined,
  ),
  _Tier(
    MembershipPlans.lifetimeTier,
    labels.lifetimePlan,
    labels.coins(49),
    Icons.workspace_premium_outlined,
  ),
];

class _TierCard extends StatelessWidget {
  const _TierCard({required this.tier, required this.busy, required this.onSelect});

  final _Tier tier;
  final bool busy;
  final Future<bool> Function() onSelect;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: <Widget>[
            Icon(tier.icon, size: 28, color: theme.colorScheme.primary),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(tier.title, style: theme.textTheme.titleMedium),
                  const SizedBox(height: 2),
                  Text(
                    tier.coins,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            FilledButton.tonal(
              onPressed: busy ? null : onSelect,
              child: Text(MembershipLabels.of(context).selectPlan),
            ),
          ],
        ),
      ),
    );
  }
}

class _PaymentPanel extends StatelessWidget {
  const _PaymentPanel({
    required this.labels,
    required this.state,
    required this.order,
    required this.onCancel,
    required this.onCheck,
  });

  final MembershipLabels labels;
  final MembershipActionState<PaymentOrder> state;
  final PaymentOrder? order;
  final VoidCallback onCancel;
  final Future<bool> Function() onCheck;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final String qr = order?.qrCode.trim() ?? '';
    final String payUrl = order?.payUrl.trim() ?? '';
    final bool succeeded = order != null && isPaymentSuccess(order!.status);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(labels.scanQr, style: theme.textTheme.titleMedium),
            const SizedBox(height: 12),
            if (order == null)
              GxkEmptyView(message: labels.selectPlan, icon: Icons.qr_code_2_outlined)
            else ...<Widget>[
              if (qr.startsWith('http://') || qr.startsWith('https://'))
                Image.network(
                  qr,
                  height: 170,
                  fit: BoxFit.contain,
                  errorBuilder: (BuildContext context, Object error, StackTrace? stack) =>
                      SelectableText(qr),
                )
              else if (qr.isNotEmpty)
                SelectableText(qr, style: const TextStyle(fontFamily: 'monospace'))
              else
                GxkEmptyView(message: labels.qrCodeLabel, icon: Icons.qr_code_outlined),
              if (payUrl.isNotEmpty && payUrl != qr) ...<Widget>[
                const SizedBox(height: 8),
                SelectableText(
                  payUrl,
                  style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.outline),
                ),
              ],
              const SizedBox(height: 10),
              Text('${labels.orderId}: ${order!.orderId}', style: theme.textTheme.bodySmall),
              if (order!.amount > 0) Text('${labels.amount}: ${order!.amount.toStringAsFixed(2)}'),
              Text('${labels.status}: ${order!.status.isEmpty ? labels.unknown : order!.status}'),
            ],
            const SizedBox(height: 12),
            if (state.polling) ...<Widget>[
              const SizedBox.square(
                dimension: 22,
                child: CircularProgressIndicator(strokeWidth: 2.5),
              ),
              const SizedBox(height: 8),
              Text(labels.waitingPayment, textAlign: TextAlign.center),
              const SizedBox(height: 8),
              OutlinedButton(onPressed: onCancel, child: Text(labels.cancelPolling)),
            ],
            if (succeeded)
              MembershipMessageBanner(message: labels.paymentSucceeded, isError: false),
            if (state.errorMessage != null && !succeeded)
              MembershipMessageBanner(message: state.errorMessage!),
            if (!state.polling && order != null && !succeeded && state.errorMessage != null)
              OutlinedButton.icon(
                onPressed: onCheck,
                icon: const Icon(Icons.refresh_rounded),
                label: Text(labels.checkAgain),
              ),
          ],
        ),
      ),
    );
  }
}
