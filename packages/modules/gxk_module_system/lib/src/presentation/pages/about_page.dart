import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gxk_module_system/src/data/system_static_data.dart';
import 'package:gxk_module_system/src/presentation/l10n/system_labels.dart';
import 'package:gxk_module_system/src/presentation/state/system_providers.dart';
import 'package:gxk_module_system/src/presentation/widgets/system_widgets.dart';
import 'package:gxk_ui/gxk_ui.dart';

/// `/system/about` — about us, donation QR, official account, mini program
/// and disclaimer.
@RoutePage()
class SystemAboutPage extends ConsumerWidget {
  const SystemAboutPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final SystemLabels labels = SystemLabels.of(context);
    final ThemeData theme = Theme.of(context);
    final SystemNavigationActions actions = ref.watch(systemNavigationActionsProvider);

    final List<Widget> cards = <Widget>[
      SystemSectionCard(
        title: labels.about,
        icon: Icons.info_outline_rounded,
        body: SystemStaticData.aboutIntro,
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
      SystemSectionCard(
        title: labels.aboutDonate,
        icon: Icons.volunteer_activism_outlined,
        body: SystemStaticData.aboutDonate,
        child: SystemQrPlaceholder(label: '${labels.aboutDonate} · ${labels.qrPlaceholder}'),
      ),
      SystemSectionCard(
        title: labels.aboutAccount,
        icon: Icons.qr_code_2_outlined,
        body: SystemStaticData.aboutOfficialAccount,
        child: SystemQrPlaceholder(label: '${labels.aboutAccount} · ${labels.qrPlaceholder}'),
      ),
      SystemSectionCard(
        title: labels.aboutMiniProgram,
        icon: Icons.phone_iphone_outlined,
        body: SystemStaticData.aboutMiniProgram,
        child: SystemQrPlaceholder(label: '${labels.aboutMiniProgram} · ${labels.qrPlaceholder}'),
      ),
      SystemSectionCard(
        title: labels.aboutDisclaimer,
        icon: Icons.gavel_outlined,
        body: SystemStaticData.aboutDisclaimer,
      ),
    ];

    return Scaffold(
      appBar: AppBar(title: Text(labels.about)),
      body: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final bool desktop = constraints.maxWidth >= 900;
          final Widget content = Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              if (desktop)
                Wrap(
                  spacing: 16,
                  runSpacing: 16,
                  children: <Widget>[
                    for (final Widget card in cards) SizedBox(width: 480, child: card),
                  ],
                )
              else
                for (final Widget card in cards) ...<Widget>[card, const SizedBox(height: 12)],
              const SizedBox(height: 8),
              FilledButton.tonal(onPressed: actions.openSupport, child: Text(labels.openSupport)),
            ],
          );
          return SingleChildScrollView(
            padding: EdgeInsets.all(desktop ? 20 : 12),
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
