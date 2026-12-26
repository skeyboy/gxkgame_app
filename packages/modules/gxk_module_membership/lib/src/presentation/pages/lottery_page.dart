import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gxk_contracts/gxk_contracts.dart';
import 'package:gxk_module_membership/src/presentation/l10n/membership_labels.dart';
import 'package:gxk_module_membership/src/presentation/state/membership_providers.dart';
import 'package:gxk_module_membership/src/presentation/widgets/membership_widgets.dart';
import 'package:gxk_ui/gxk_ui.dart';

/// `/membership/lottery` — points lottery (first free, then 15 points/draw).
@RoutePage()
class LotteryPage extends ConsumerWidget {
  const LotteryPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final MembershipLabels labels = MembershipLabels.of(context);
    final AsyncValue<PointsInfo> points = ref.watch(membershipPointsProvider);
    final MembershipActionState<LotteryResult> state = ref.watch(
      membershipLotteryControllerProvider,
    );
    final LotteryController controller = ref.read(membershipLotteryControllerProvider.notifier);
    final MembershipNavigationActions actions = ref.watch(membershipNavigationActionsProvider);
    final int balance = points.value?.points ?? 0;
    final bool canDraw = controller.canDraw(points: balance);

    return MembershipScaffold(
      title: labels.lottery,
      actions: <Widget>[
        TextButton.icon(
          onPressed: actions.openLimitedLottery,
          icon: const Icon(Icons.auto_awesome_outlined, size: 18),
          label: Text(labels.limitedLottery),
        ),
      ],
      child: MembershipLoginGate(
        child: LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final bool desktop = constraints.maxWidth >= 760;
            final Widget info = Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                GxkStatChip(label: labels.points, value: '$balance', icon: Icons.stars_outlined),
                const SizedBox(height: 12),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(labels.lotteryHint),
                        const SizedBox(height: 8),
                        Text(labels.lotteryPool),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  children: <Widget>[
                    for (final int days in const <int>[3, 7, 15, 30])
                      Chip(label: Text(labels.prizeDays(days))),
                  ],
                ),
              ],
            );
            final Widget action = Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                if (state.errorMessage != null)
                  MembershipMessageBanner(message: state.errorMessage!),
                if (state.data != null)
                  MembershipMessageBanner(
                    message: '${labels.lastPrize}: ${_describePrize(state.data!, labels)}',
                    isError: false,
                  ),
                if (!canDraw && !state.submitting && state.data != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Text(
                      labels.notEnoughPoints,
                      style: Theme.of(
                        context,
                      ).textTheme.bodySmall?.copyWith(color: Theme.of(context).colorScheme.outline),
                    ),
                  ),
                FilledButton.icon(
                  onPressed: canDraw ? controller.draw : null,
                  icon: const Icon(Icons.casino_outlined),
                  label: Text(state.submitting ? labels.drawing : labels.drawNow),
                ),
              ],
            );
            return desktop
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Expanded(child: info),
                      const SizedBox(width: 20),
                      SizedBox(width: 320, child: action),
                    ],
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[info, const SizedBox(height: 16), action],
                  );
          },
        ),
      ),
    );
  }
}

String _describePrize(LotteryResult result, MembershipLabels labels) {
  final String name = result.prizeName.trim();
  final String detail = result.days > 0
      ? labels.prizeDays(result.days)
      : (result.points > 0 ? labels.prizePoints(result.points) : '');
  if (name.isEmpty) return detail.isEmpty ? result.message : detail;
  return detail.isEmpty ? name : '$name · $detail';
}
