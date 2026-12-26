import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gxk_contracts/gxk_contracts.dart';
import 'package:gxk_module_membership/src/presentation/l10n/membership_labels.dart';
import 'package:gxk_module_membership/src/presentation/state/membership_providers.dart';
import 'package:gxk_module_membership/src/presentation/widgets/membership_widgets.dart';

/// `/membership/limited-lottery` — limited-time event lottery (once per day).
@RoutePage()
class LimitedLotteryPage extends ConsumerWidget {
  const LimitedLotteryPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final MembershipLabels labels = MembershipLabels.of(context);
    final AsyncValue<PointsInfo> points = ref.watch(membershipPointsProvider);
    final MembershipActionState<LotteryResult> state = ref.watch(
      membershipLimitedLotteryControllerProvider,
    );
    final LotteryController controller = ref.read(
      membershipLimitedLotteryControllerProvider.notifier,
    );
    final bool canDraw = controller.canDraw(points: points.value?.points ?? 0);

    return MembershipScaffold(
      title: labels.limitedLottery,
      child: MembershipLoginGate(
        child: LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final bool desktop = constraints.maxWidth >= 760;
            final Widget info = Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Row(
                          children: <Widget>[
                            const Icon(Icons.auto_awesome_outlined),
                            const SizedBox(width: 8),
                            Text(
                              labels.limitedLottery,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(labels.limitedHint),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          children: <Widget>[
                            for (final int days in const <int>[1, 2, 3, 4, 5])
                              Chip(label: Text(labels.prizeDays(days))),
                          ],
                        ),
                      ],
                    ),
                  ),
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
                FilledButton.icon(
                  onPressed: canDraw ? controller.draw : null,
                  icon: const Icon(Icons.card_giftcard_outlined),
                  label: Text(
                    state.submitting
                        ? labels.drawing
                        : (state.data != null ? labels.limitedOnce : labels.drawNow),
                  ),
                ),
              ],
            );
            return desktop
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Expanded(child: info),
                      const SizedBox(width: 20),
                      SizedBox(width: 300, child: action),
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
