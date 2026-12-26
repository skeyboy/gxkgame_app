import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gxk_module_community/src/data/community_static_data.dart';
import 'package:gxk_module_community/src/presentation/l10n/community_labels.dart';
import 'package:gxk_ui/gxk_ui.dart';

/// `/community/about` — static about page with brand marks, donation QR
/// placeholder, official account and mini program notes.
@RoutePage()
class CommunityAboutPage extends ConsumerWidget {
  const CommunityAboutPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final CommunityLabels labels = CommunityLabels.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(labels.about)),
      body: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) =>
            CommunityAboutView(desktop: constraints.maxWidth >= 900),
      ),
    );
  }
}

/// About content shared by the standalone route and the `/community` shell.
class CommunityAboutView extends ConsumerWidget {
  const CommunityAboutView({super.key, required this.desktop});

  final bool desktop;

  @override
  Widget build(BuildContext context, WidgetRef _) {
    final CommunityLabels labels = CommunityLabels.of(context);
    final ThemeData theme = Theme.of(context);
    final List<Widget> cards = <Widget>[
      _AboutCard(
        title: labels.about,
        icon: Icons.info_outline_rounded,
        body: CommunityStaticData.aboutIntro,
        child: Padding(
          padding: const EdgeInsets.only(top: 16),
          child: Assets.images.brandLogo.image(
            width: 96,
            height: 96,
            fit: BoxFit.contain,
            errorBuilder: (BuildContext context, Object error, StackTrace? stackTrace) =>
                Icon(Icons.sports_esports_outlined, size: 56, color: theme.colorScheme.primary),
          ),
        ),
      ),
      _AboutCard(
        title: labels.aboutDonate,
        icon: Icons.volunteer_activism_outlined,
        body: CommunityStaticData.aboutDonate,
        child: _QrPlaceholder(label: labels.aboutDonate),
      ),
      _AboutCard(
        title: labels.aboutAccount,
        icon: Icons.qr_code_2_outlined,
        body: CommunityStaticData.aboutOfficialAccount,
        child: _QrPlaceholder(label: labels.aboutAccount),
      ),
      _AboutCard(
        title: labels.aboutMiniProgram,
        icon: Icons.phone_iphone_outlined,
        body: CommunityStaticData.aboutMiniProgram,
        child: _QrPlaceholder(label: labels.aboutMiniProgram),
      ),
      _AboutCard(
        title: labels.aboutDisclaimer,
        icon: Icons.gavel_outlined,
        body:
            '本站为非官方资源整理站，不托管任何游戏文件；'
            '所有资源均来自公开网络，仅供个人学习与研究，请在下载后 24 小时内删除。',
      ),
    ];

    if (desktop) {
      return SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1080),
            child: Wrap(
              spacing: 16,
              runSpacing: 16,
              children: <Widget>[
                for (final Widget card in cards) SizedBox(width: 480, child: card),
              ],
            ),
          ),
        ),
      );
    }
    return SingleChildScrollView(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          for (final Widget card in cards) ...<Widget>[card, const SizedBox(height: 12)],
        ],
      ),
    );
  }
}

class _AboutCard extends StatelessWidget {
  const _AboutCard({required this.title, required this.icon, required this.body, this.child});

  final String title;
  final IconData icon;
  final String body;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            GxkSectionHeader(title: title, icon: icon, padding: EdgeInsets.zero),
            const SizedBox(height: 10),
            Text(body, style: theme.textTheme.bodyMedium),
            if (child != null) child!,
          ],
        ),
      ),
    );
  }
}

/// Text-only placeholder for images that are not bundled in `gxk_ui`.
class _QrPlaceholder extends StatelessWidget {
  const _QrPlaceholder({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 18),
      decoration: BoxDecoration(
        border: Border.all(color: theme.colorScheme.outlineVariant),
        borderRadius: BorderRadius.circular(10),
        color: theme.colorScheme.surfaceContainerLow,
      ),
      child: Row(
        children: <Widget>[
          Icon(Icons.qr_code_outlined, size: 32, color: theme.colorScheme.outline),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              '$label · 二维码图片待接入',
              style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.outline),
            ),
          ),
        ],
      ),
    );
  }
}
