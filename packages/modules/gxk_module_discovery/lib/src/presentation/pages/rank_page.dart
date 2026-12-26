import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gxk_contracts/gxk_contracts.dart';
import 'package:gxk_core/gxk_core.dart';
import 'package:gxk_l10n/gxk_l10n.dart';
import 'package:gxk_module_discovery/src/presentation/l10n/discovery_labels.dart';
import 'package:gxk_module_discovery/src/presentation/state/discovery_providers.dart';
import 'package:gxk_ui/gxk_ui.dart';

/// `/discover/rank` — today / yesterday / last-month Top 15 download ranks,
/// fed by `GameRepository.fetchStats()` (`GET /game/sta`).
@RoutePage()
class DiscoverRankPage extends ConsumerWidget {
  const DiscoverRankPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final Strings t = context.t;
    final AsyncValue<GameStats> stats = ref.watch(discoveryStatsProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(t.hot.title),
        actions: <Widget>[
          IconButton(
            tooltip: t.common.retry,
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () => ref.invalidate(discoveryStatsProvider),
          ),
        ],
      ),
      body: stats.when(
        loading: () => GxkLoadingView(message: t.common.loading),
        error: (Object error, StackTrace stackTrace) => GxkErrorView(
          message: error is AppFailure ? error.message : t.common.error,
          retryLabel: t.common.retry,
          onRetry: () => ref.invalidate(discoveryStatsProvider),
        ),
        data: (GameStats data) => LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) =>
              DiscoverRankView(stats: data, desktop: constraints.maxWidth >= 900),
        ),
      ),
    );
  }
}

/// Ranking content shared by the standalone route and the `/discover` shell.
class DiscoverRankView extends ConsumerWidget {
  const DiscoverRankView({super.key, required this.desktop, this.stats});

  final bool desktop;
  final GameStats? stats;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<GameStats> asyncStats = ref.watch(discoveryStatsProvider);
    final GameStats data = stats ?? asyncStats.value ?? const GameStats();
    final Strings t = context.t;
    final DiscoveryLabels labels = DiscoveryLabels.of(context);

    if (asyncStats.isLoading && stats == null) {
      return GxkLoadingView(message: t.common.loading);
    }
    if (asyncStats.hasError && stats == null) {
      return GxkErrorView(
        message: t.common.error,
        retryLabel: t.common.retry,
        onRetry: () => ref.invalidate(discoveryStatsProvider),
      );
    }
    if (data.isEmpty) {
      return GxkEmptyView(message: labels.noRanks, icon: Icons.leaderboard_outlined);
    }

    final List<String> titles = <String>[t.hot.today, t.hot.yesterday, labels.thisMonth];
    final List<List<HotGame>> lists = <List<HotGame>>[data.today, data.yesterday, data.lastMonth];

    if (desktop) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          for (int i = 0; i < 3; i++)
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  GxkSectionHeader(
                    title: '${titles[i]} · ${labels.top15}',
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                  ),
                  Expanded(child: _RankList(items: lists[i])),
                ],
              ),
            ),
        ],
      );
    }

    return DefaultTabController(
      length: 3,
      child: Column(
        children: <Widget>[
          TabBar(
            labelStyle: Theme.of(context).textTheme.titleSmall,
            tabs: <Widget>[
              for (final String title in titles) Tab(text: '$title · ${labels.top15}'),
            ],
          ),
          const SizedBox(height: 4),
          Expanded(
            child: TabBarView(
              children: <Widget>[for (final List<HotGame> list in lists) _RankList(items: list)],
            ),
          ),
        ],
      ),
    );
  }
}

class _RankList extends ConsumerWidget {
  const _RankList({required this.items});

  final List<HotGame> items;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final Strings t = context.t;
    final DiscoveryLabels labels = DiscoveryLabels.of(context);
    final ThemeData theme = Theme.of(context);
    final DiscoveryNavigationActions actions = ref.watch(discoveryNavigationActionsProvider);
    final List<HotGame> top = items.take(15).toList(growable: false);

    if (top.isEmpty) {
      return GxkEmptyView(message: labels.noRanks, icon: Icons.leaderboard_outlined);
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 20),
      itemCount: top.length,
      separatorBuilder: (BuildContext context, int index) => const SizedBox(height: 6),
      itemBuilder: (BuildContext context, int index) {
        final HotGame item = top[index];
        final int rank = index + 1;
        final Color rankColor = switch (rank) {
          1 => const Color(0xFFD4A017),
          2 => const Color(0xFF8C9BA5),
          3 => const Color(0xFFB87333),
          _ => theme.colorScheme.outline,
        };
        return Card(
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => actions.openGame(item.articleId),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Row(
                children: <Widget>[
                  SizedBox(
                    width: 30,
                    child: Text(
                      '$rank',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.titleLarge?.copyWith(
                        color: rankColor,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          item.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          t.hot.downloads(count: item.downloadCount),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.outline,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right_rounded, color: theme.colorScheme.outline),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
