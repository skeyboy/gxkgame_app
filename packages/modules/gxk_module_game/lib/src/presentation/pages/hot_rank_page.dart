import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gxk_contracts/gxk_contracts.dart';
import 'package:gxk_core/gxk_core.dart';
import 'package:gxk_l10n/gxk_l10n.dart';
import 'package:gxk_module_game/src/presentation/state/game_providers.dart';
import 'package:gxk_module_game/src/router/game_module_router.dart';
import 'package:gxk_ui/gxk_ui.dart';

/// Download rankings fed by `/game/sta`.
@RoutePage()
class HotRankPage extends ConsumerWidget {
  const HotRankPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final Strings t = context.t;
    final AsyncValue<GameStats> asyncStats = ref.watch(gameStatsProvider);

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: Text(t.hot.title),
          bottom: TabBar(
            tabs: <Tab>[
              Tab(text: t.hot.today),
              Tab(text: t.hot.yesterday),
              Tab(text: t.hot.lastMonth),
            ],
          ),
        ),
        body: asyncStats.when(
          loading: () => GxkLoadingView(message: t.common.loading),
          error: (Object error, StackTrace stackTrace) => GxkErrorView(
            message: error is AppFailure ? error.message : t.common.error,
            retryLabel: t.common.retry,
            onRetry: () => ref.invalidate(gameStatsProvider),
          ),
          data: (GameStats stats) => TabBarView(
            children: <Widget>[
              _RankList(items: stats.today),
              _RankList(items: stats.yesterday),
              _RankList(items: stats.lastMonth),
            ],
          ),
        ),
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
    final ThemeData theme = Theme.of(context);
    if (items.isEmpty) {
      return GxkEmptyView(message: t.hot.empty, icon: Icons.leaderboard_outlined);
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      itemCount: items.length,
      separatorBuilder: (BuildContext context, int index) => const SizedBox(height: 8),
      itemBuilder: (BuildContext context, int index) {
        final HotGame item = items[index];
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
            onTap: () => context.router.push(GameDetailRoute(articleId: item.articleId)),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                children: <Widget>[
                  SizedBox(
                    width: 34,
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
                        const SizedBox(height: 4),
                        Text(
                          t.hot.downloads(count: item.downloadCount),
                          style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.outline),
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
