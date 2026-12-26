import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gxk_contracts/gxk_contracts.dart';
import 'package:gxk_core/gxk_core.dart';
import 'package:gxk_l10n/gxk_l10n.dart';
import 'package:gxk_module_home/src/presentation/l10n/home_labels.dart';
import 'package:gxk_module_home/src/presentation/state/home_providers.dart';
import 'package:gxk_ui/gxk_ui.dart';

/// Landing page: brand header, today's whole-site update counter, quick
/// entries, banner carousel, latest game stream, hot ranks and feedback
/// barrage. Navigation goes through the injected navigator contracts — this
/// module never imports the game, discovery, community or auth modules.
@RoutePage()
class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  Future<void> _refresh(WidgetRef ref) async {
    ref.invalidate(homeTodayCountProvider);
    ref.invalidate(homeStatsProvider);
    ref.invalidate(homeFeedProvider);
    ref.invalidate(homeRecentProvider);
    ref.invalidate(homeBannersProvider);
    ref.invalidate(homeFeedbacksProvider);
    await Future<void>.value();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final Strings t = context.t;
    final HomeLabels labels = HomeLabels.of(context);
    final HomeNavigationActions actions = ref.read(homeNavigationActionsProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(t.appTitle),
        actions: <Widget>[
          IconButton(
            tooltip: t.games.search,
            onPressed: () => actions.openSearch(),
            icon: const Icon(Icons.search_rounded),
          ),
          IconButton(
            tooltip: t.common.retry,
            onPressed: () => _refresh(ref),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final bool desktop = constraints.maxWidth >= 900;
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1440),
              child: RefreshIndicator(
                onRefresh: () => _refresh(ref),
                child: desktop
                    ? _buildDesktop(context, ref, t, labels, actions)
                    : _buildMobile(context, ref, t, labels, actions),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildDesktop(
    BuildContext context,
    WidgetRef ref,
    Strings t,
    HomeLabels labels,
    HomeNavigationActions actions,
  ) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 18, 24, 32),
      children: <Widget>[
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Expanded(
              flex: 26,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  _BrandHeader(t: t),
                  const SizedBox(height: 14),
                  _AuthCard(t: t),
                  const SizedBox(height: 14),
                  _TodayStatCard(labels: labels, actions: actions),
                  const SizedBox(height: 14),
                  _QuickEntries(labels: labels, actions: actions),
                  const SizedBox(height: 14),
                  _FeedbackBarrage(labels: labels),
                ],
              ),
            ),
            const SizedBox(width: 18),
            Expanded(
              flex: 38,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  _SearchBar(labels: labels, actions: actions),
                  const SizedBox(height: 16),
                  _Section(
                    title: labels.latestUpdates,
                    child: _FeedList(t: t, actions: actions),
                  ),
                  const SizedBox(height: 16),
                  _Section(
                    title: t.home.recentTitle,
                    child: _RecentList(t: t, actions: actions),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 18),
            Expanded(
              flex: 30,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  _BannerCarousel(labels: labels, actions: actions),
                  const SizedBox(height: 16),
                  _Section(
                    title: t.home.todayHot,
                    child: _HotList(t: t, actions: actions),
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildMobile(
    BuildContext context,
    WidgetRef ref,
    Strings t,
    HomeLabels labels,
    HomeNavigationActions actions,
  ) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
      children: <Widget>[
        _BrandHeader(t: t),
        const SizedBox(height: 14),
        _SearchBar(labels: labels, actions: actions),
        const SizedBox(height: 14),
        _TodayStatCard(labels: labels, actions: actions),
        const SizedBox(height: 14),
        _QuickEntries(labels: labels, actions: actions),
        const SizedBox(height: 14),
        _BannerCarousel(labels: labels, actions: actions),
        const SizedBox(height: 14),
        _FeedbackBarrage(labels: labels),
        const SizedBox(height: 14),
        _AuthCard(t: t),
        const SizedBox(height: 14),
        _Section(
          title: labels.latestUpdates,
          child: _FeedList(t: t, actions: actions),
        ),
        const SizedBox(height: 14),
        _Section(
          title: t.home.recentTitle,
          child: _RecentList(t: t, actions: actions),
        ),
        const SizedBox(height: 14),
        _Section(
          title: t.home.todayHot,
          child: _HotList(t: t, actions: actions),
        ),
      ],
    );
  }
}

class _BrandHeader extends StatelessWidget {
  const _BrandHeader({required this.t});

  final Strings t;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Row(
      children: <Widget>[
        Assets.images.brandLogo.image(width: 56, height: 56),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                t.appTitle,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: theme.colorScheme.primary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                t.appTagline,
                style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.outline),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _AuthCard extends ConsumerWidget {
  const _AuthCard({required this.t});

  final Strings t;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ThemeData theme = Theme.of(context);
    final AsyncValue<AuthSession?> session = ref.watch(homeSessionProvider);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: session.when(
          loading: () => const SizedBox(height: 48, child: GxkLoadingView()),
          error: (Object error, StackTrace stackTrace) => Text(t.home.guest),
          data: (AuthSession? s) {
            final String displayName = s?.user.name ?? s?.user.surname ?? s?.user.email ?? '';
            return Row(
              children: <Widget>[
                CircleAvatar(
                  radius: 20,
                  backgroundColor: theme.colorScheme.primaryContainer,
                  child: Icon(
                    s != null ? Icons.person_rounded : Icons.person_outline_rounded,
                    color: theme.colorScheme.onPrimaryContainer,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        s != null ? t.home.greeting(name: displayName) : t.home.guest,
                        style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      if (s != null) ...<Widget>[
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: <Widget>[
                            if (s.user.isPremium)
                              Chip(
                                visualDensity: VisualDensity.compact,
                                label: Text(t.home.memberBadge),
                              ),
                            if (s.user.isAdmin)
                              Chip(
                                visualDensity: VisualDensity.compact,
                                label: Text(t.home.adminBadge),
                              ),
                            if (s.user.email != null)
                              Text(s.user.email!, style: theme.textTheme.bodySmall),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                if (s == null)
                  FilledButton(
                    onPressed: () => ref.read(authNavigatorProvider)?.openLogin(),
                    child: Text(t.nav.login),
                  )
                else
                  OutlinedButton(
                    onPressed: () => ref.read(authRepositoryProvider)?.logout(),
                    child: Text(t.nav.logout),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _TodayStatCard extends ConsumerWidget {
  const _TodayStatCard({required this.labels, required this.actions});

  final HomeLabels labels;
  final HomeNavigationActions actions;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<int> count = ref.watch(homeTodayCountProvider);
    final String value = count.when(
      data: (int c) => '+$c',
      loading: () => '…',
      error: (Object error, StackTrace stackTrace) => '0',
    );

    return GxkStatChip(
      label: labels.todayUpdateCount,
      value: value,
      icon: Icons.auto_awesome_rounded,
      accent: GxkColors.mint,
      onTap: () => actions.openQuickEntry(HomeQuickEntry.todayUpdates),
    );
  }
}

class _QuickEntries extends StatelessWidget {
  const _QuickEntries({required this.labels, required this.actions});

  final HomeLabels labels;
  final HomeNavigationActions actions;

  @override
  Widget build(BuildContext context) {
    final List<(HomeQuickEntry, String, IconData)> entries = <(HomeQuickEntry, String, IconData)>[
      (HomeQuickEntry.todayUpdates, labels.todayUpdates, Icons.today_rounded),
      (HomeQuickEntry.mobileGames, labels.mobileGames, Icons.smartphone_rounded),
      (HomeQuickEntry.softwareGames, labels.softwareGames, Icons.apps_rounded),
      (HomeQuickEntry.topics, labels.topics, Icons.collections_bookmark_rounded),
      (HomeQuickEntry.faq, labels.faq, Icons.help_outline_rounded),
      (HomeQuickEntry.gameBox, labels.gameBox, Icons.inventory_2_rounded),
      (HomeQuickEntry.support, labels.support, Icons.favorite_outline_rounded),
    ];

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            GxkSectionHeader(title: labels.quickEntries, padding: const EdgeInsets.only(top: 6)),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                for (final (HomeQuickEntry entry, String label, IconData icon) in entries)
                  ActionChip(
                    avatar: Icon(icon, size: 18),
                    label: Text(label),
                    onPressed: () => actions.openQuickEntry(entry),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SearchBar extends StatefulWidget {
  const _SearchBar({required this.labels, required this.actions});

  final HomeLabels labels;
  final HomeNavigationActions actions;

  @override
  State<_SearchBar> createState() => _SearchBarState();
}

class _SearchBarState extends State<_SearchBar> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final Strings t = context.t;
    return Row(
      children: <Widget>[
        Expanded(
          child: TextField(
            controller: _controller,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => _submit(),
            decoration: InputDecoration(
              hintText: widget.labels.searchHint,
              prefixIcon: const Icon(Icons.search_rounded),
              isDense: true,
            ),
          ),
        ),
        const SizedBox(width: 8),
        FilledButton(onPressed: _submit, child: Text(t.games.search)),
      ],
    );
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    widget.actions.openSearch(keyword: _controller.text.trim());
  }
}

class _BannerCarousel extends ConsumerStatefulWidget {
  const _BannerCarousel({required this.labels, required this.actions});

  final HomeLabels labels;
  final HomeNavigationActions actions;

  @override
  ConsumerState<_BannerCarousel> createState() => _BannerCarouselState();
}

class _BannerCarouselState extends ConsumerState<_BannerCarousel> {
  final PageController _controller = PageController();
  int _current = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AsyncValue<List<BannerItem>> asyncBanners = ref.watch(homeBannersProvider);
    final List<BannerItem> banners = asyncBanners.value ?? defaultHomeBanners;
    final ThemeData theme = Theme.of(context);

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          SizedBox(
            height: 168,
            child: PageView.builder(
              controller: _controller,
              onPageChanged: (int index) => setState(() => _current = index),
              itemCount: banners.length,
              itemBuilder: (BuildContext context, int index) {
                final BannerItem banner = banners[index];
                return InkWell(
                  onTap: () => _onBannerTap(banner),
                  child: Stack(
                    fit: StackFit.expand,
                    children: <Widget>[
                      const DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: <Color>[GxkColors.brand, Color(0xFF0E6B62)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                        ),
                      ),
                      if (banner.imageUrl.isNotEmpty)
                        Image.network(
                          banner.imageUrl,
                          fit: BoxFit.cover,
                          errorBuilder: (BuildContext context, Object error, StackTrace? trace) =>
                              const SizedBox.shrink(),
                        ),
                      Align(
                        alignment: Alignment.bottomLeft,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: <Widget>[
                              Assets.images.brandLogo.image(width: 42, height: 42),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  banner.title.isEmpty
                                      ? widget.labels.defaultBannerTitle(index)
                                      : banner.title,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          if (banners.length > 1)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  for (int i = 0; i < banners.length; i++)
                    Container(
                      width: i == _current ? 16 : 6,
                      height: 6,
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      decoration: BoxDecoration(
                        color: i == _current
                            ? GxkColors.mint
                            : theme.colorScheme.outline.withValues(alpha: 0.4),
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  void _onBannerTap(BannerItem banner) {
    if (banner.articleId != null && banner.articleId!.isNotEmpty) {
      widget.actions.openGameDetail(banner.articleId!);
      return;
    }
    widget.actions.openQuickEntry(HomeQuickEntry.todayUpdates);
  }
}

class _FeedbackBarrage extends ConsumerStatefulWidget {
  const _FeedbackBarrage({required this.labels});

  final HomeLabels labels;

  @override
  ConsumerState<_FeedbackBarrage> createState() => _FeedbackBarrageState();
}

class _FeedbackBarrageState extends ConsumerState<_FeedbackBarrage> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final AsyncValue<List<FeedbackItem>> feedbacks = ref.watch(homeFeedbacksProvider);
    final HomeFeedbackState form = ref.watch(homeFeedbackControllerProvider);
    final bool canSubmit = ref.watch(feedbackRepositoryProvider) != null;
    final List<FeedbackItem> items = feedbacks.value ?? const <FeedbackItem>[];

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Icon(Icons.chat_bubble_outline_rounded, size: 18, color: theme.colorScheme.primary),
                const SizedBox(width: 8),
                Text(
                  widget.labels.feedbackTitle,
                  style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                ),
              ],
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 34,
              child: items.isEmpty
                  ? Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        widget.labels.feedbackStatic,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.outline,
                        ),
                      ),
                    )
                  : ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: items.length,
                      separatorBuilder: (BuildContext context, int index) =>
                          const SizedBox(width: 8),
                      itemBuilder: (BuildContext context, int index) => Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 220),
                          child: Text(
                            items[index].content,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall,
                          ),
                        ),
                      ),
                    ),
            ),
            if (form.errorMessage != null) ...<Widget>[
              const SizedBox(height: 6),
              Text(
                form.errorMessage!,
                style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.error),
              ),
            ],
            if (canSubmit) ...<Widget>[
              const SizedBox(height: 8),
              Row(
                children: <Widget>[
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      enabled: !form.submitting,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _submit(),
                      decoration: InputDecoration(
                        hintText: widget.labels.feedbackHint,
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: form.submitting ? null : _submit,
                    child: Text(widget.labels.feedbackSubmit),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _submit() async {
    final bool ok = await ref
        .read(homeFeedbackControllerProvider.notifier)
        .submit(_controller.text);
    if (ok && mounted) _controller.clear();
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        GxkSectionHeader(title: title, padding: const EdgeInsets.only(bottom: 8, top: 2)),
        Card(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
            child: SizedBox(width: double.infinity, child: child),
          ),
        ),
      ],
    );
  }
}

class _HotList extends ConsumerWidget {
  const _HotList({required this.t, required this.actions});

  final Strings t;
  final HomeNavigationActions actions;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ThemeData theme = Theme.of(context);
    final AsyncValue<GameStats> stats = ref.watch(homeStatsProvider);

    return stats.when(
      loading: () => GxkLoadingView(message: t.common.loading),
      error: (Object error, StackTrace stackTrace) => Row(
        children: <Widget>[
          Expanded(
            child: Text(
              error is AppFailure ? error.message : t.common.error,
              style: theme.textTheme.bodyMedium,
            ),
          ),
          TextButton(
            onPressed: () => ref.invalidate(homeStatsProvider),
            child: Text(t.common.retry),
          ),
        ],
      ),
      data: (GameStats data) {
        final List<HotGame> top = data.today.take(5).toList(growable: false);
        if (top.isEmpty) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Text(t.home.emptyHot, style: theme.textTheme.bodyMedium),
          );
        }
        return Column(
          children: <Widget>[
            for (int i = 0; i < top.length; i++)
              InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: () => actions.openGameDetail(top[i].articleId),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 4),
                  child: Row(
                    children: <Widget>[
                      SizedBox(
                        width: 28,
                        child: Text(
                          '${i + 1}',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: i < 3 ? theme.colorScheme.primary : theme.colorScheme.outline,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          top[i].title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodyLarge,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        t.hot.downloads(count: top[i].downloadCount),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.outline,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _FeedList extends ConsumerWidget {
  const _FeedList({required this.t, required this.actions});

  final Strings t;
  final HomeNavigationActions actions;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<List<GameSummary>> feed = ref.watch(homeFeedProvider);

    return feed.when(
      loading: () => GxkLoadingView(message: t.common.loading),
      error: (Object error, StackTrace stackTrace) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Text(
          error is AppFailure ? error.message : t.common.error,
          style: Theme.of(context).textTheme.bodyMedium,
        ),
      ),
      data: (List<GameSummary> games) {
        if (games.isEmpty) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Text(t.games.empty, style: Theme.of(context).textTheme.bodyMedium),
          );
        }
        return Column(
          children: <Widget>[
            for (final GameSummary game in games)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: GxkGameCard(
                  title: game.title,
                  categoryName: game.categoryName,
                  imageUrl: game.imageUrl,
                  publishDate: game.publishDate,
                  isTop: game.isTop,
                  onTap: () => actions.openGameDetail(game.articleId),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _RecentList extends ConsumerWidget {
  const _RecentList({required this.t, required this.actions});

  final Strings t;
  final HomeNavigationActions actions;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ThemeData theme = Theme.of(context);
    final AsyncValue<List<GameSummary>> recent = ref.watch(homeRecentProvider);

    return recent.when(
      loading: () => GxkLoadingView(message: t.common.loading),
      error: (Object error, StackTrace stackTrace) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Text(t.home.emptyRecent, style: theme.textTheme.bodyMedium),
      ),
      data: (List<GameSummary> games) {
        if (games.isEmpty) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Text(t.home.emptyRecent, style: theme.textTheme.bodyMedium),
          );
        }
        return Column(
          children: <Widget>[
            for (final GameSummary game in games)
              InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: () => actions.openGameDetail(game.articleId),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 4),
                  child: Row(
                    children: <Widget>[
                      Icon(
                        Icons.videogame_asset_rounded,
                        size: 18,
                        color: theme.colorScheme.primary,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          game.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodyLarge,
                        ),
                      ),
                      Icon(Icons.chevron_right_rounded, color: theme.colorScheme.outline),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
