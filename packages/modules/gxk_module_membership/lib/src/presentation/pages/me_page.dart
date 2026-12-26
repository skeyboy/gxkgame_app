import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gxk_contracts/gxk_contracts.dart';
import 'package:gxk_l10n/gxk_l10n.dart';
import 'package:gxk_module_membership/src/presentation/l10n/membership_labels.dart';
import 'package:gxk_module_membership/src/presentation/state/membership_providers.dart';
import 'package:gxk_module_membership/src/presentation/widgets/membership_widgets.dart';
import 'package:gxk_ui/gxk_ui.dart';

/// `/me` — personal center compatible with the Mobile 「我的」 Tab.
@RoutePage()
class MePage extends ConsumerWidget {
  const MePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final MembershipLabels labels = MembershipLabels.of(context);
    final Strings t = context.t;
    final AsyncValue<PointsInfo> points = ref.watch(membershipPointsProvider);
    final AuthSession? session = ref.watch(membershipSessionProvider).value;
    final MembershipNavigationActions actions = ref.watch(membershipNavigationActionsProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(labels.me),
        actions: <Widget>[
          IconButton(
            tooltip: t.common.retry,
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () => ref.invalidate(membershipPointsProvider),
          ),
        ],
      ),
      body: MembershipLoginGate(
        child: LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final bool desktop = constraints.maxWidth >= 900;
            final Widget profile = _ProfileCard(
              points: points.value ?? const PointsInfo(),
              session: session,
              labels: labels,
              onEditProfile: actions.openProfile,
            );
            final Widget grid = _EntryGrid(desktop: desktop, labels: labels, actions: actions);
            return Center(
              child: SingleChildScrollView(
                padding: EdgeInsets.all(desktop ? 24 : 16),
                child: SizedBox(
                  width: desktop ? 1020 : double.infinity,
                  child: desktop
                      ? Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            SizedBox(width: 310, child: profile),
                            const SizedBox(width: 20),
                            Expanded(child: grid),
                          ],
                        )
                      : Column(children: <Widget>[profile, const SizedBox(height: 16), grid]),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _ProfileCard extends StatelessWidget {
  const _ProfileCard({
    required this.points,
    required this.session,
    required this.labels,
    required this.onEditProfile,
  });

  final PointsInfo points;
  final AuthSession? session;
  final MembershipLabels labels;
  final Future<void> Function() onEditProfile;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final String name = points.userName.isNotEmpty
        ? points.userName
        : (session?.user.name ?? labels.guest);
    final String email = points.email.isNotEmpty ? points.email : (session?.user.email ?? '');
    final String badge = points.isPermanentVip
        ? labels.permanentVip
        : (points.isVip ? labels.vip : labels.regularMember);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                CircleAvatar(
                  radius: 28,
                  backgroundColor: theme.colorScheme.primaryContainer,
                  child: Icon(Icons.person_rounded, color: theme.colorScheme.primary),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      if (email.isNotEmpty) ...<Widget>[
                        const SizedBox(height: 2),
                        Text(
                          email,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.outline,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: <Widget>[
                Chip(
                  avatar: Icon(
                    points.isVip ? Icons.workspace_premium_rounded : Icons.person_outline_rounded,
                    size: 16,
                  ),
                  label: Text(badge),
                  visualDensity: VisualDensity.compact,
                ),
                if (points.vipExpireDate != null) ...<Widget>[
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${labels.expireAt}: ${_formatDate(points.vipExpireDate!)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.outline),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: <Widget>[
                Expanded(
                  child: GxkStatChip(label: labels.points, value: '${points.points}'),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: GxkStatChip(
                    label: labels.continuousDays,
                    value: '${points.continuousDays}',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: onEditProfile,
                icon: const Icon(Icons.edit_outlined, size: 16),
                label: Text(labels.editProfile),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EntryGrid extends StatelessWidget {
  const _EntryGrid({required this.desktop, required this.labels, required this.actions});

  final bool desktop;
  final MembershipLabels labels;
  final MembershipNavigationActions actions;

  @override
  Widget build(BuildContext context) {
    final List<_Entry> entries = <_Entry>[
      _Entry(Icons.favorite_border_rounded, labels.favorites, actions.openFavorites),
      _Entry(Icons.download_outlined, labels.downloads, actions.openDownloads),
      _Entry(Icons.calendar_today_outlined, labels.checkin, actions.openCheckin),
      _Entry(Icons.casino_outlined, labels.lottery, actions.openLottery),
      _Entry(Icons.card_giftcard_outlined, labels.activate, actions.openActivate),
      _Entry(Icons.volunteer_activism_outlined, labels.support, actions.openSupport),
      _Entry(Icons.receipt_long_outlined, labels.orders, actions.openOrders),
      _Entry(Icons.settings_outlined, labels.settings, actions.openSettings),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: desktop ? 4 : 2,
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: desktop ? 1.35 : 1.45,
          children: <Widget>[for (final _Entry entry in entries) _EntryTile(entry: entry)],
        ),
        const SizedBox(height: 8),
        Center(
          child: TextButton.icon(
            onPressed: actions.openLimitedLottery,
            icon: const Icon(Icons.auto_awesome_outlined, size: 18),
            label: Text(labels.limitedLottery),
          ),
        ),
      ],
    );
  }
}

class _Entry {
  const _Entry(this.icon, this.label, this.onTap);

  final IconData icon;
  final String label;
  final Future<void> Function() onTap;
}

class _EntryTile extends StatelessWidget {
  const _EntryTile({required this.entry});

  final _Entry entry;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: entry.onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Icon(entry.icon, size: 26, color: theme.colorScheme.primary),
            const SizedBox(height: 8),
            Text(
              entry.label,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }
}

String _formatDate(DateTime date) =>
    '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
