import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gxk_module_system/src/data/system_static_data.dart';
import 'package:gxk_module_system/src/presentation/l10n/system_labels.dart';
import 'package:gxk_module_system/src/presentation/state/system_providers.dart';
import 'package:gxk_module_system/src/presentation/utils/system_link.dart';
import 'package:gxk_module_system/src/presentation/widgets/system_widgets.dart';
import 'package:gxk_ui/gxk_ui.dart';

/// `/system/game-box` — Windows「更新库盒子」landing page with feature
/// overview, version info and server-provided download links.
///
/// Below 700px width the download section is hidden and a PC-only notice is
/// shown instead.
@RoutePage()
class SystemGameBoxPage extends ConsumerWidget {
  const SystemGameBoxPage({super.key});

  static const double desktopBreakpoint = 700;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final SystemLabels labels = SystemLabels.of(context);
    final AsyncValue<List<String>> links = ref.watch(systemBoxDownloadLinksProvider);

    return Scaffold(
      appBar: AppBar(title: Text(labels.gameBox)),
      body: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final bool desktop = constraints.maxWidth >= desktopBreakpoint;
          final Widget content = Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              _HeroCard(labels: labels, desktop: desktop),
              const SizedBox(height: 16),
              if (!desktop) ...<Widget>[_PcOnlyCard(labels: labels), const SizedBox(height: 16)],
              _FeaturesCard(labels: labels, desktop: desktop),
              const SizedBox(height: 16),
              _VersionCard(labels: labels),
              if (desktop) ...<Widget>[
                const SizedBox(height: 16),
                _DownloadsCard(labels: labels, links: links),
              ],
            ],
          );
          return SingleChildScrollView(
            padding: EdgeInsets.all(desktop ? 24 : 12),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1080),
                child: content,
              ),
            ),
          );
        },
      ),
    );
  }
}

class _HeroCard extends StatelessWidget {
  const _HeroCard({required this.labels, required this.desktop});

  final SystemLabels labels;
  final bool desktop;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: <Widget>[
            Assets.images.brandLogo.image(
              width: desktop ? 84 : 56,
              height: desktop ? 84 : 56,
              fit: BoxFit.contain,
              errorBuilder: (BuildContext context, Object error, StackTrace? stackTrace) =>
                  Icon(Icons.desktop_windows_outlined, size: 52, color: theme.colorScheme.primary),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    SystemStaticData.boxName,
                    style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 6),
                  Text(SystemStaticData.boxPlatform, style: theme.textTheme.bodyMedium),
                  if (desktop) ...<Widget>[
                    const SizedBox(height: 4),
                    Text(
                      SystemStaticData.boxVersionHint,
                      style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.outline),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PcOnlyCard extends StatelessWidget {
  const _PcOnlyCard({required this.labels});

  final SystemLabels labels;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Card(
      color: theme.colorScheme.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: <Widget>[
            Icon(Icons.computer_outlined, size: 36, color: theme.colorScheme.onPrimaryContainer),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    labels.pcOnly,
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: theme.colorScheme.onPrimaryContainer,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    labels.pcOnlyHint,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onPrimaryContainer,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FeaturesCard extends StatelessWidget {
  const _FeaturesCard({required this.labels, required this.desktop});

  final SystemLabels labels;
  final bool desktop;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return SystemSectionCard(
      title: labels.features,
      icon: Icons.widgets_outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          for (final String feature in SystemStaticData.boxFeatures) ...<Widget>[
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Icon(
                    Icons.check_circle_outline_rounded,
                    size: 18,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      feature,
                      style: desktop ? theme.textTheme.bodyMedium : theme.textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _VersionCard extends StatelessWidget {
  const _VersionCard({required this.labels});

  final SystemLabels labels;

  @override
  Widget build(BuildContext context) {
    return SystemSectionCard(
      title: labels.version,
      icon: Icons.info_outline_rounded,
      child: Padding(
        padding: const EdgeInsets.only(top: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text('${labels.gameBox}: ${SystemStaticData.boxName}'),
            Text('${labels.platform}: ${SystemStaticData.boxPlatform}'),
            Text('${labels.version}: ${SystemStaticData.boxVersionHint}'),
          ],
        ),
      ),
    );
  }
}

class _DownloadsCard extends ConsumerWidget {
  const _DownloadsCard({required this.labels, required this.links});

  final SystemLabels labels;
  final AsyncValue<List<String>> links;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SystemSectionCard(
      title: labels.downloads,
      icon: Icons.download_outlined,
      body: labels.linksHint,
      child: switch (links) {
        AsyncLoading() => const Padding(
          padding: EdgeInsets.symmetric(vertical: 16),
          child: GxkLoadingView(),
        ),
        AsyncData(:final value) when value.isEmpty => Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: GxkEmptyView(message: labels.noLinks, icon: Icons.link_off_outlined),
        ),
        AsyncData(:final value) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            const SizedBox(height: 10),
            for (final String link in value) _DownloadTile(link: link, labels: labels),
          ],
        ),
        AsyncError() => Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: GxkEmptyView(message: labels.noLinks, icon: Icons.cloud_off_outlined),
        ),
      },
    );
  }
}

class _DownloadTile extends StatelessWidget {
  const _DownloadTile({required this.link, required this.labels});

  final String link;
  final SystemLabels labels;

  Future<void> _open(BuildContext context) async {
    final bool opened = await openSystemDownloadLink(link);
    if (!context.mounted) return;
    if (!opened) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(labels.linkOpenFailed)));
    }
  }

  Future<void> _copy(BuildContext context) async {
    final bool copied = await copySystemDownloadLink(link);
    if (!context.mounted || !copied) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(labels.linkCopied)));
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: const Icon(Icons.cloud_download_outlined),
        title: SelectableText(link, maxLines: 2, style: const TextStyle(fontFamily: 'monospace')),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            IconButton(
              tooltip: labels.openLink,
              icon: const Icon(Icons.open_in_new_rounded),
              onPressed: () => _open(context),
            ),
            IconButton(
              tooltip: labels.copyLink,
              icon: const Icon(Icons.copy_outlined),
              onPressed: () => _copy(context),
            ),
          ],
        ),
      ),
    );
  }
}
