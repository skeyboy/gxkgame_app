import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gxk_contracts/gxk_contracts.dart';
import 'package:gxk_module_membership/src/presentation/l10n/membership_labels.dart';
import 'package:gxk_module_membership/src/presentation/state/membership_providers.dart';
import 'package:gxk_module_membership/src/presentation/widgets/membership_widgets.dart';
import 'package:gxk_ui/gxk_ui.dart';

/// `/membership/checkin` — daily check-in, points and streak display.
@RoutePage()
class CheckinPage extends ConsumerWidget {
  const CheckinPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final MembershipLabels labels = MembershipLabels.of(context);
    final AsyncValue<PointsInfo> points = ref.watch(membershipPointsProvider);
    final MembershipActionState<CheckinResult> state = ref.watch(
      membershipCheckinControllerProvider,
    );
    final CheckinController controller = ref.read(membershipCheckinControllerProvider.notifier);
    final bool checkedInToday = points.value?.checkedInToday ?? false;
    final bool canCheckin = !state.submitting && !checkedInToday;

    return MembershipScaffold(
      title: labels.checkin,
      child: MembershipLoginGate(
        child: LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final bool desktop = constraints.maxWidth >= 700;
            final PointsInfo info = points.value ?? const PointsInfo();
            final Widget stats = Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: GxkStatChip(
                        label: labels.points,
                        value: '${info.points}',
                        icon: Icons.stars_outlined,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: GxkStatChip(
                        label: labels.continuousDays,
                        value: '${info.continuousDays}',
                        icon: Icons.local_fire_department_outlined,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Card(
                  child: ListTile(
                    leading: Icon(
                      checkedInToday
                          ? Icons.check_circle_rounded
                          : Icons.radio_button_unchecked_rounded,
                      color: checkedInToday ? Colors.green : null,
                    ),
                    title: Text(checkedInToday ? labels.checkedInToday : labels.notCheckedInToday),
                    subtitle: Text(labels.checkinHint),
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
                    message: state.data!.message.isEmpty
                        ? '${labels.checkinSuccess} +${state.data!.pointsAwarded} ${labels.points}'
                        : '${state.data!.message} +${state.data!.pointsAwarded} ${labels.points}',
                    isError: false,
                  ),
                FilledButton.icon(
                  onPressed: canCheckin ? controller.checkin : null,
                  icon: const Icon(Icons.calendar_today_outlined),
                  label: Text(
                    state.submitting
                        ? labels.loading
                        : (checkedInToday ? labels.checkedInToday : labels.checkinNow),
                  ),
                ),
              ],
            );
            return desktop
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Expanded(child: stats),
                      const SizedBox(width: 20),
                      SizedBox(width: 280, child: action),
                    ],
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[stats, const SizedBox(height: 16), action],
                  );
          },
        ),
      ),
    );
  }
}
