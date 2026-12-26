import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gxk_contracts/gxk_contracts.dart';
import 'package:gxk_core/gxk_core.dart';
import 'package:gxk_l10n/gxk_l10n.dart';
import 'package:gxk_module_discovery/src/data/discovery_static_data.dart';
import 'package:gxk_module_discovery/src/presentation/l10n/discovery_labels.dart';
import 'package:gxk_module_discovery/src/presentation/state/discovery_providers.dart';
import 'package:gxk_module_discovery/src/presentation/utils/external_link.dart';
import 'package:gxk_ui/gxk_ui.dart';

/// `/discover/music` — 9-category grid of external music resource links.
@RoutePage()
class DiscoverMusicPage extends ConsumerWidget {
  const DiscoverMusicPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final DiscoveryLabels labels = DiscoveryLabels.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(labels.music),
        actions: <Widget>[
          IconButton(
            tooltip: context.t.common.retry,
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () => ref.invalidate(discoveryMusicSitesProvider),
          ),
        ],
      ),
      body: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) =>
            DiscoverMusicView(desktop: constraints.maxWidth >= 900),
      ),
    );
  }
}

/// Grouped music-link content shared by route and `/discover` shell.
class DiscoverMusicView extends ConsumerWidget {
  const DiscoverMusicView({super.key, required this.desktop});

  final bool desktop;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final Strings t = context.t;
    final DiscoveryLabels labels = DiscoveryLabels.of(context);
    final AsyncValue<List<MusicSite>> asyncSites = ref.watch(discoveryMusicSitesProvider);

    return asyncSites.when(
      loading: () => GxkLoadingView(message: t.common.loading),
      error: (Object error, StackTrace stackTrace) => GxkErrorView(
        message: error is AppFailure ? error.message : t.common.error,
        retryLabel: t.common.retry,
        onRetry: () => ref.invalidate(discoveryMusicSitesProvider),
      ),
      data: (List<MusicSite> sites) {
        if (sites.isEmpty) {
          return GxkEmptyView(message: labels.emptyMusic, icon: Icons.music_note_outlined);
        }
        final Map<String, List<MusicSite>> grouped = <String, List<MusicSite>>{
          for (final String category in DiscoveryStaticData.musicCategories)
            category: <MusicSite>[],
        };
        for (final MusicSite site in sites) {
          grouped.putIfAbsent(site.category, () => <MusicSite>[]).add(site);
        }

        return LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final int columns = desktop
                ? (constraints.maxWidth >= 1200 ? 4 : 3)
                : (constraints.maxWidth >= 560 ? 2 : 1);
            return ListView(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 28),
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    labels.musicHint,
                    style: Theme.of(
                      context,
                    ).textTheme.bodySmall?.copyWith(color: Theme.of(context).colorScheme.outline),
                  ),
                ),
                for (final String category in DiscoveryStaticData.musicCategories)
                  if ((grouped[category]?.isNotEmpty ?? false)) ...<Widget>[
                    GxkSectionHeader(title: category, padding: const EdgeInsets.only(top: 12)),
                    _buildSiteGrid(
                      sites: grouped[category]!,
                      columns: columns,
                      labels: labels,
                      context: context,
                    ),
                  ],
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildSiteGrid({
    required List<MusicSite> sites,
    required int columns,
    required DiscoveryLabels labels,
    required BuildContext context,
  }) {
    final double aspect = switch (columns) {
      1 => 2.9,
      2 => 2.4,
      _ => 2.1,
    };
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: sites.length,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: columns,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
        childAspectRatio: aspect,
      ),
      itemBuilder: (BuildContext context, int index) =>
          _SiteCard(site: sites[index], labels: labels),
    );
  }
}

class _SiteCard extends StatelessWidget {
  const _SiteCard({required this.site, required this.labels});

  final MusicSite site;
  final DiscoveryLabels labels;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Row(
        children: <Widget>[
          Expanded(
            child: InkWell(
              onTap: () => _openSite(context),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Icon(Icons.music_note_outlined, size: 18, color: theme.colorScheme.primary),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            site.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      site.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.outline),
                    ),
                  ],
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: labels.openLink,
            icon: const Icon(Icons.open_in_new_rounded, size: 18),
            onPressed: () => _openSite(context),
          ),
          IconButton(
            tooltip: labels.copyLink,
            icon: const Icon(Icons.copy_all_outlined, size: 18),
            onPressed: () => _copySite(context),
          ),
        ],
      ),
    );
  }

  Future<void> _openSite(BuildContext context) async {
    final bool opened = await openMusicSiteLink(site.url);
    if (!context.mounted || opened) return;
    await copyMusicSiteLink(site.url);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(labels.linkUnavailable)));
  }

  Future<void> _copySite(BuildContext context) async {
    if (!await copyMusicSiteLink(site.url) || !context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(labels.linkCopied)));
  }
}
