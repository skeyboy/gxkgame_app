import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gxk_contracts/gxk_contracts.dart';
import 'package:gxk_core/gxk_core.dart';
import 'package:gxk_l10n/gxk_l10n.dart';
import 'package:gxk_module_discovery/src/data/discovery_static_data.dart';
import 'package:gxk_module_discovery/src/presentation/l10n/discovery_labels.dart';
import 'package:gxk_module_discovery/src/presentation/state/discovery_providers.dart';
import 'package:gxk_ui/gxk_ui.dart';

/// `/discover/recommend` — 22 genre multi-select × 4 mood single-choice,
/// backed by `DiscoveryRepository.fetchRecommend` (`GET /Game/recommend`).
@RoutePage()
class DiscoverRecommendPage extends ConsumerWidget {
  const DiscoverRecommendPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final DiscoveryLabels labels = DiscoveryLabels.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(labels.recommend)),
      body: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) =>
            DiscoverRecommendView(desktop: constraints.maxWidth >= 900),
      ),
    );
  }
}

/// Recommendation filter + results content shared by route and `/discover` shell.
class DiscoverRecommendView extends ConsumerWidget {
  const DiscoverRecommendView({super.key, required this.desktop});

  final bool desktop;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final RecommendFilterState filter = ref.watch(recommendFilterProvider);
    final DiscoveryLabels labels = DiscoveryLabels.of(context);
    final Widget filterPanel = _FilterPanel(filter: filter, labels: labels);
    final Widget results = _ResultPanel(query: filter.query, page: filter.page, desktop: desktop);

    if (desktop) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          SizedBox(width: 320, child: SingleChildScrollView(child: filterPanel)),
          const VerticalDivider(width: 1),
          Expanded(child: results),
        ],
      );
    }
    return Column(
      children: <Widget>[
        ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 280),
          child: SingleChildScrollView(child: filterPanel),
        ),
        const Divider(height: 1),
        Expanded(child: results),
      ],
    );
  }
}

class _FilterPanel extends ConsumerWidget {
  const _FilterPanel({required this.filter, required this.labels});

  final RecommendFilterState filter;
  final DiscoveryLabels labels;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ThemeData theme = Theme.of(context);
    final RecommendFilterController controller = ref.read(recommendFilterProvider.notifier);

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            labels.recommendHint,
            style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.outline),
          ),
          const SizedBox(height: 14),
          GxkSectionHeader(title: labels.pickTypes, padding: EdgeInsets.zero),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: <Widget>[
              for (final String type in DiscoveryStaticData.recommendTypes)
                FilterChip(
                  visualDensity: VisualDensity.compact,
                  label: Text(type),
                  selected: filter.types.contains(type),
                  onSelected: (_) => controller.toggleType(type),
                ),
            ],
          ),
          const SizedBox(height: 14),
          GxkSectionHeader(title: labels.mood, padding: EdgeInsets.zero),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: <Widget>[
              for (final String mood in DiscoveryStaticData.recommendMoods)
                ChoiceChip(
                  visualDensity: VisualDensity.compact,
                  label: Text(mood),
                  selected: filter.mood == mood,
                  onSelected: (_) => controller.selectMood(mood),
                ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: <Widget>[
              Expanded(
                child: FilledButton.icon(
                  onPressed: controller.generate,
                  icon: const Icon(Icons.auto_awesome_rounded, size: 18),
                  label: Text(labels.generate),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: filter.generated ? controller.nextBatch : null,
                  icon: const Icon(Icons.shuffle_rounded, size: 18),
                  label: Text(labels.nextBatch),
                ),
              ),
            ],
          ),
          if (filter.types.isEmpty && filter.mood == null) ...<Widget>[
            const SizedBox(height: 8),
            Text(
              labels.noTypeSelected,
              style: theme.textTheme.labelSmall?.copyWith(color: theme.colorScheme.outline),
            ),
          ],
        ],
      ),
    );
  }
}

class _ResultPanel extends ConsumerWidget {
  const _ResultPanel({required this.query, required this.page, required this.desktop});

  final RecommendQuery? query;
  final int page;
  final bool desktop;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final DiscoveryLabels labels = DiscoveryLabels.of(context);
    final Strings t = context.t;
    final DiscoveryNavigationActions actions = ref.watch(discoveryNavigationActionsProvider);
    if (query == null) {
      return GxkEmptyView(message: labels.emptyRecommend, icon: Icons.auto_awesome_outlined);
    }

    final AsyncValue<GameListResult> asyncResult = ref.watch(
      discoveryRecommendProvider((query: query!, page: page)),
    );
    return asyncResult.when(
      loading: () => GxkLoadingView(message: t.common.loading),
      error: (Object error, StackTrace stackTrace) => GxkErrorView(
        message: error is AppFailure ? error.message : t.common.error,
        retryLabel: t.common.retry,
        onRetry: () => ref.invalidate(discoveryRecommendProvider((query: query!, page: page))),
      ),
      data: (GameListResult result) {
        if (result.items.isEmpty) {
          return GxkEmptyView(message: labels.emptyRecommend, icon: Icons.auto_awesome_outlined);
        }
        return LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final int crossAxisCount = desktop
                ? (constraints.maxWidth >= 1100 ? 3 : 2)
                : (constraints.maxWidth >= 520 ? 2 : 1);
            final double aspect = desktop ? 3.6 : (crossAxisCount == 2 ? 0.85 : 1.9);
            return GridView.builder(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
              itemCount: result.items.length,
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: crossAxisCount,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                childAspectRatio: aspect,
              ),
              itemBuilder: (BuildContext context, int index) {
                final GameSummary game = result.items[index];
                return GxkGameCard(
                  title: game.title,
                  categoryName: game.categoryName,
                  imageUrl: game.imageUrl,
                  publishDate: game.publishDate,
                  isTop: game.isTop,
                  layout: desktop ? GxkGameCardLayout.horizontal : GxkGameCardLayout.vertical,
                  onTap: () => actions.openGame(game.articleId),
                );
              },
            );
          },
        );
      },
    );
  }
}
