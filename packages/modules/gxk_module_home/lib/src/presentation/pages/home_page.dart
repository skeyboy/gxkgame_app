import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gxk_contracts/gxk_contracts.dart';
import 'package:gxk_core/gxk_core.dart';
import 'package:gxk_l10n/gxk_l10n.dart';
import 'package:gxk_module_home/src/presentation/state/home_providers.dart';
import 'package:gxk_ui/gxk_ui.dart';

/// Landing page: brand header, auth status, quick actions, today's hot list and
/// recently cached games. Navigation goes through the injected navigator
/// contracts — this module never imports the game or auth module.
@RoutePage()
class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  Future<void> _refresh(WidgetRef ref) async {
    ref.invalidate(homeStatsProvider);
    ref.invalidate(homeRecentProvider);
    await ref.read(homeRecentProvider.future);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final Strings t = context.t;
    final ThemeData theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(t.appTitle),
        actions: <Widget>[
          IconButton(
            tooltip: t.common.retry,
            onPressed: () => _refresh(ref),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 980),
          child: RefreshIndicator(
            onRefresh: () => _refresh(ref),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 32),
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Assets.images.brandLogo.image(width: 60, height: 60),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            t.appTitle,
                            style: theme.textTheme.headlineMedium?.copyWith(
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
                ),
                const SizedBox(height: 18),
                _AuthCard(t: t),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 12,
                  runSpacing: 10,
                  children: <Widget>[
                    FilledButton.icon(
                      onPressed: () => ref.read(gameNavigatorProvider).openGameList(),
                      icon: const Icon(Icons.sports_esports_rounded),
                      label: Text(t.home.openGames),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => ref.read(gameNavigatorProvider).openHotRank(),
                      icon: const Icon(Icons.leaderboard_rounded),
                      label: Text(t.home.openHot),
                    ),
                  ],
                ),
                const SizedBox(height: 22),
                _Section(
                  title: t.home.todayHot,
                  child: _HotList(),
                ),
                const SizedBox(height: 18),
                _Section(
                  title: t.home.recentTitle,
                  child: _RecentList(),
                ),
              ],
            ),
          ),
        ),
      ),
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
        padding: const EdgeInsets.all(16),
        child: session.when(
          loading: () => const SizedBox(height: 48, child: GxkLoadingView()),
          error: (Object error, StackTrace stackTrace) => Text(t.home.guest),
          data: (AuthSession? s) {
            final String displayName = s?.user.name ?? s?.user.surname ?? s?.user.email ?? '';
            return Row(
              children: <Widget>[
                CircleAvatar(
                  radius: 22,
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
                    onPressed: () => ref.read(authNavigatorProvider).openLogin(),
                    child: Text(t.nav.login),
                  )
                else
                  OutlinedButton(
                    onPressed: () => ref.read(authRepositoryProvider).logout(),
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

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text(title, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
        ),
        Card(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
            child: SizedBox(width: double.infinity, child: child),
          ),
        ),
      ],
    );
  }
}

class _HotList extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final Strings t = context.t;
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
                onTap: () => ref.read(gameNavigatorProvider).openGameDetail(top[i].articleId),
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
                        style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.outline),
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

class _RecentList extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final Strings t = context.t;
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
                onTap: () => ref.read(gameNavigatorProvider).openGameDetail(game.articleId),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 4),
                  child: Row(
                    children: <Widget>[
                      Icon(Icons.videogame_asset_rounded, size: 18, color: theme.colorScheme.primary),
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
