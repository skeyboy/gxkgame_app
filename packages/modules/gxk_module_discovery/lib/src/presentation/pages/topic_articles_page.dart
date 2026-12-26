import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gxk_contracts/gxk_contracts.dart';
import 'package:gxk_l10n/gxk_l10n.dart';
import 'package:gxk_module_discovery/src/presentation/l10n/discovery_labels.dart';
import 'package:gxk_module_discovery/src/presentation/state/discovery_providers.dart';
import 'package:gxk_ui/gxk_ui.dart';

/// `/discover/topics/:topicKey` — paginated article list of a curated topic.
@RoutePage()
class DiscoverTopicArticlesPage extends ConsumerWidget {
  const DiscoverTopicArticlesPage({super.key, required this.topicKey});

  final String topicKey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final DiscoveryLabels labels = DiscoveryLabels.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(labels.topics)),
      body: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) =>
            _TopicArticlesView(topicKey: topicKey, desktop: constraints.maxWidth >= 900),
      ),
    );
  }
}

class _TopicArticlesView extends ConsumerStatefulWidget {
  const _TopicArticlesView({required this.topicKey, required this.desktop});

  final String topicKey;
  final bool desktop;

  @override
  ConsumerState<_TopicArticlesView> createState() => _TopicArticlesViewState();
}

class _TopicArticlesViewState extends ConsumerState<_TopicArticlesView> {
  static const int pageSize = 20;

  final List<GameSummary> _items = <GameSummary>[];
  int _page = 0;
  bool _loading = false;
  bool _hasMore = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadNext();
  }

  @override
  void didUpdateWidget(covariant _TopicArticlesView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.topicKey != widget.topicKey) {
      _items.clear();
      _page = 0;
      _hasMore = true;
      _error = null;
      _loadNext();
    }
  }

  Future<void> _loadNext() async {
    if (_loading || !_hasMore || widget.topicKey.trim().isEmpty) return;
    setState(() => _loading = true);
    try {
      final List<GameSummary> batch = await ref.read(
        discoveryTopicArticlesProvider((topicKey: widget.topicKey, page: _page + 1)).future,
      );
      if (!mounted) return;
      setState(() {
        _items.addAll(batch);
        _page += 1;
        _hasMore = batch.length >= pageSize;
        _loading = false;
        _error = null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = error.toString();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final DiscoveryLabels labels = DiscoveryLabels.of(context);
    final Widget list = _buildList(labels);
    if (widget.desktop) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          SizedBox(
            width: 240,
            child: _TopicInfoCard(topicKey: widget.topicKey, labels: labels),
          ),
          const VerticalDivider(width: 1),
          Expanded(child: list),
        ],
      );
    }
    return Column(
      children: <Widget>[
        _TopicInfoCard(topicKey: widget.topicKey, labels: labels, compact: true),
        const Divider(height: 1),
        Expanded(child: list),
      ],
    );
  }

  Widget _buildList(DiscoveryLabels labels) {
    final Strings t = context.t;
    if (_page == 0 && _loading) {
      return GxkLoadingView(message: t.common.loading);
    }
    if (_error != null && _items.isEmpty) {
      return GxkErrorView(message: _error!, retryLabel: t.common.retry, onRetry: _loadNext);
    }
    if (_items.isEmpty) {
      return GxkEmptyView(message: labels.emptyArticles, icon: Icons.article_outlined);
    }
    final DiscoveryNavigationActions actions = ref.watch(discoveryNavigationActionsProvider);
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
      itemCount: _items.length + 1,
      separatorBuilder: (BuildContext context, int index) => const SizedBox(height: 8),
      itemBuilder: (BuildContext context, int index) {
        if (index == _items.length) return _buildFooter(labels, t);
        final GameSummary game = _items[index];
        return GxkGameCard(
          title: game.title,
          categoryName: game.categoryName,
          imageUrl: game.imageUrl,
          publishDate: game.publishDate,
          isTop: game.isTop,
          layout: widget.desktop ? GxkGameCardLayout.horizontal : GxkGameCardLayout.vertical,
          onTap: () => actions.openGame(game.articleId),
        );
      },
    );
  }

  Widget _buildFooter(DiscoveryLabels labels, Strings t) {
    if (_loading) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: GxkLoadingView(message: t.common.loading),
      );
    }
    if (_error != null) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: GxkErrorView(message: _error!, retryLabel: t.common.retry, onRetry: _loadNext),
      );
    }
    if (!_hasMore) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Center(
          child: Text(
            labels.noMore,
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: Theme.of(context).colorScheme.outline),
          ),
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: OutlinedButton(onPressed: _loadNext, child: Text(labels.loadMore)),
    );
  }
}

class _TopicInfoCard extends ConsumerWidget {
  const _TopicInfoCard({required this.topicKey, required this.labels, this.compact = false});

  final String topicKey;
  final DiscoveryLabels labels;
  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ThemeData theme = Theme.of(context);
    final List<GameTopic> topics = ref.watch(discoveryTopicsProvider).value ?? const <GameTopic>[];
    String? name;
    int? articleCount;
    for (final GameTopic topic in topics) {
      if (topic.topicKey == topicKey) {
        name = topic.topicName;
        articleCount = topic.articleCount;
        break;
      }
    }
    final Widget content = Row(
      children: <Widget>[
        Icon(
          Icons.collections_bookmark_outlined,
          color: theme.colorScheme.primary,
          size: compact ? 20 : 28,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                name ?? topicKey,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
              Text(
                articleCount == null
                    ? '${labels.topics} · $topicKey'
                    : '$articleCount ${labels.articles}',
                style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.outline),
              ),
            ],
          ),
        ),
      ],
    );
    if (compact) {
      return Padding(padding: const EdgeInsets.fromLTRB(14, 10, 14, 10), child: content);
    }
    return Padding(padding: const EdgeInsets.all(16), child: content);
  }
}
