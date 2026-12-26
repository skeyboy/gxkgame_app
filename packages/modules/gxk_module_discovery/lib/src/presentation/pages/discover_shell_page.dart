import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gxk_module_discovery/src/presentation/l10n/discovery_labels.dart';
import 'package:gxk_module_discovery/src/presentation/pages/music_page.dart';
import 'package:gxk_module_discovery/src/presentation/pages/rank_page.dart';
import 'package:gxk_module_discovery/src/presentation/pages/recommend_page.dart';
import 'package:gxk_module_discovery/src/presentation/pages/topics_page.dart';
import 'package:gxk_module_discovery/src/presentation/state/discovery_providers.dart';

/// `/discover` segmented entry: desktop left-hand secondary tabs, mobile top
/// segmented chips. The four sections are embedded directly so switching
/// sections never pushes an extra route onto the app stack.
@RoutePage()
class DiscoverShellPage extends ConsumerWidget {
  const DiscoverShellPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final DiscoveryLabels labels = DiscoveryLabels.of(context);
    final int selected = ref.watch(discoverShellTabProvider);
    final void Function(int) onSelect = ref.read(discoverShellTabProvider.notifier).select;
    final List<String> titles = <String>[
      labels.rank,
      labels.recommend,
      labels.topics,
      labels.music,
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(labels.title),
        actions: <Widget>[
          IconButton(
            tooltip: labels.subtitle,
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () => _refresh(ref, selected),
          ),
        ],
      ),
      body: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final bool desktop = constraints.maxWidth >= 900;
          final Widget content = _sectionView(selected, desktop);
          if (desktop) {
            return Row(
              children: <Widget>[
                SizedBox(
                  width: 210,
                  child: _DesktopRail(titles: titles, selected: selected, onSelect: onSelect),
                ),
                const VerticalDivider(width: 1),
                Expanded(child: content),
              ],
            );
          }
          return Column(
            children: <Widget>[
              _MobileSegments(titles: titles, selected: selected, onSelect: onSelect),
              const Divider(height: 1),
              Expanded(child: content),
            ],
          );
        },
      ),
    );
  }

  Widget _sectionView(int index, bool desktop) => switch (index) {
    0 => DiscoverRankView(desktop: desktop),
    1 => DiscoverRecommendView(desktop: desktop),
    2 => DiscoverTopicsView(desktop: desktop),
    _ => DiscoverMusicView(desktop: desktop),
  };

  Future<void> _refresh(WidgetRef ref, int selected) async {
    ref.invalidate(discoveryStatsProvider);
    ref.invalidate(discoveryTopicsProvider);
    ref.invalidate(discoveryMusicSitesProvider);
    if (selected == 1) {
      ref.read(recommendFilterProvider.notifier).nextBatch();
    }
    await Future<void>.value();
  }
}

class _DesktopRail extends StatelessWidget {
  const _DesktopRail({required this.titles, required this.selected, required this.onSelect});

  final List<String> titles;
  final int selected;
  final void Function(int) onSelect;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return ColoredBox(
      color: theme.colorScheme.surfaceContainerLow,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 18, 12, 8),
            child: Text(
              DiscoveryLabels.of(context).subtitle,
              style: theme.textTheme.labelMedium?.copyWith(color: theme.colorScheme.outline),
            ),
          ),
          Expanded(
            child: NavigationRail(
              backgroundColor: Colors.transparent,
              selectedIndex: selected,
              labelType: NavigationRailLabelType.all,
              minWidth: 72,
              extended: false,
              onDestinationSelected: onSelect,
              destinations: <NavigationRailDestination>[
                NavigationRailDestination(
                  icon: const Icon(Icons.leaderboard_outlined),
                  selectedIcon: const Icon(Icons.leaderboard_rounded),
                  label: Text(titles[0]),
                ),
                NavigationRailDestination(
                  icon: const Icon(Icons.auto_awesome_outlined),
                  selectedIcon: const Icon(Icons.auto_awesome_rounded),
                  label: Text(titles[1]),
                ),
                NavigationRailDestination(
                  icon: const Icon(Icons.collections_bookmark_outlined),
                  selectedIcon: const Icon(Icons.collections_bookmark_rounded),
                  label: Text(titles[2]),
                ),
                NavigationRailDestination(
                  icon: const Icon(Icons.music_note_outlined),
                  selectedIcon: const Icon(Icons.music_note_rounded),
                  label: Text(titles[3]),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MobileSegments extends StatelessWidget {
  const _MobileSegments({required this.titles, required this.selected, required this.onSelect});

  final List<String> titles;
  final int selected;
  final void Function(int) onSelect;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 52,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        itemCount: titles.length,
        separatorBuilder: (BuildContext context, int index) => const SizedBox(width: 6),
        itemBuilder: (BuildContext context, int index) => FilterChip(
          visualDensity: VisualDensity.compact,
          label: Text(titles[index]),
          selected: selected == index,
          showCheckmark: false,
          onSelected: (_) => onSelect(index),
        ),
      ),
    );
  }
}
