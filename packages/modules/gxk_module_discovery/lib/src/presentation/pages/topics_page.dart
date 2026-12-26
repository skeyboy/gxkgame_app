import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gxk_contracts/gxk_contracts.dart';
import 'package:gxk_core/gxk_core.dart';
import 'package:gxk_l10n/gxk_l10n.dart';
import 'package:gxk_module_discovery/src/presentation/l10n/discovery_labels.dart';
import 'package:gxk_module_discovery/src/presentation/state/discovery_providers.dart';
import 'package:gxk_ui/gxk_ui.dart';

/// `/discover/topics` — curated topic grid (`GET /Game/topicList`);
/// tapping a card opens the topic's article list via `DiscoveryNavigator`.
@RoutePage()
class DiscoverTopicsPage extends ConsumerWidget {
  const DiscoverTopicsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final DiscoveryLabels labels = DiscoveryLabels.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(labels.topics),
        actions: <Widget>[
          IconButton(
            tooltip: context.t.common.retry,
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () => ref.invalidate(discoveryTopicsProvider),
          ),
        ],
      ),
      body: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) =>
            DiscoverTopicsView(desktop: constraints.maxWidth >= 900),
      ),
    );
  }
}

/// Topic card grid shared by route and `/discover` shell.
class DiscoverTopicsView extends ConsumerWidget {
  const DiscoverTopicsView({super.key, required this.desktop});

  final bool desktop;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final Strings t = context.t;
    final DiscoveryLabels labels = DiscoveryLabels.of(context);
    final AsyncValue<List<GameTopic>> asyncTopics = ref.watch(discoveryTopicsProvider);

    return asyncTopics.when(
      loading: () => GxkLoadingView(message: t.common.loading),
      error: (Object error, StackTrace stackTrace) => GxkErrorView(
        message: error is AppFailure ? error.message : t.common.error,
        retryLabel: t.common.retry,
        onRetry: () => ref.invalidate(discoveryTopicsProvider),
      ),
      data: (List<GameTopic> topics) {
        if (topics.isEmpty) {
          return GxkEmptyView(
            message: labels.emptyTopics,
            icon: Icons.collections_bookmark_outlined,
          );
        }
        final DiscoveryNavigationActions actions = ref.watch(discoveryNavigationActionsProvider);
        return LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final int crossAxisCount = desktop
                ? (constraints.maxWidth >= 1200 ? 5 : 4)
                : (constraints.maxWidth >= 520 ? 3 : 2);
            return GridView.builder(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
              itemCount: topics.length,
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: crossAxisCount,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                childAspectRatio: desktop ? 2.2 : 1.55,
              ),
              itemBuilder: (BuildContext context, int index) {
                final GameTopic topic = topics[index];
                return Card(
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () => actions.openTopic(topic.topicKey),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: <Widget>[
                          Icon(
                            Icons.collections_bookmark_outlined,
                            size: desktop ? 20 : 24,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            topic.topicName,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(
                              context,
                            ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${topic.articleCount} ${labels.articles}',
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: Theme.of(context).colorScheme.outline,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            );
          },
        );
      },
    );
  }
}
