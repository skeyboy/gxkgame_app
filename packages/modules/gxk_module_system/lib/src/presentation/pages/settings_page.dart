import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gxk_module_system/src/presentation/l10n/system_labels.dart';
import 'package:gxk_module_system/src/presentation/state/system_providers.dart';
import 'package:gxk_module_system/src/presentation/widgets/system_widgets.dart';

/// `/settings` — theme, language, cache clearing and about entry.
@RoutePage()
class SystemSettingsPage extends ConsumerWidget {
  const SystemSettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final SystemLabels labels = SystemLabels.of(context);
    final ThemeMode themeMode = ref.watch(systemThemeModeProvider);
    final String language = ref.watch(systemLanguageProvider);
    final SystemCacheClearState cacheState = ref.watch(systemCacheClearControllerProvider);
    final SystemNavigationActions actions = ref.watch(systemNavigationActionsProvider);

    return Scaffold(
      appBar: AppBar(title: Text(labels.settings)),
      body: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final bool desktop = constraints.maxWidth >= 900;
          final Widget content = Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              SystemSectionCard(
                title: labels.theme,
                icon: Icons.palette_outlined,
                child: Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: SegmentedButton<ThemeMode>(
                    segments: <ButtonSegment<ThemeMode>>[
                      ButtonSegment<ThemeMode>(
                        value: ThemeMode.system,
                        label: Text(labels.themeSystem),
                        icon: const Icon(Icons.settings_brightness_outlined),
                      ),
                      ButtonSegment<ThemeMode>(
                        value: ThemeMode.light,
                        label: Text(labels.themeLight),
                        icon: const Icon(Icons.light_mode_outlined),
                      ),
                      ButtonSegment<ThemeMode>(
                        value: ThemeMode.dark,
                        label: Text(labels.themeDark),
                        icon: const Icon(Icons.dark_mode_outlined),
                      ),
                    ],
                    selected: <ThemeMode>{themeMode},
                    onSelectionChanged: (Set<ThemeMode> values) {
                      if (values.isNotEmpty) {
                        ref.read(systemThemeModeProvider.notifier).select(values.first);
                      }
                    },
                  ),
                ),
              ),
              const SizedBox(height: 12),
              SystemSectionCard(
                title: labels.language,
                icon: Icons.language_outlined,
                body: labels.languageHint,
                child: Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Wrap(
                    spacing: 10,
                    children: <Widget>[
                      ChoiceChip(
                        label: const Text('zh-CN'),
                        selected: language == 'zh-CN',
                        onSelected: (_) =>
                            ref.read(systemLanguageProvider.notifier).select('zh-CN'),
                      ),
                      ChoiceChip(
                        label: const Text('en'),
                        selected: language == 'en',
                        onSelected: (_) => ref.read(systemLanguageProvider.notifier).select('en'),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              SystemSectionCard(
                title: labels.clearCache,
                icon: Icons.cleaning_services_outlined,
                body: labels.clearCacheHint,
                child: Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Row(
                    children: <Widget>[
                      FilledButton.tonal(
                        onPressed: cacheState.busy
                            ? null
                            : () => ref.read(systemCacheClearControllerProvider.notifier).clear(),
                        child: Text(cacheState.busy ? labels.clearing : labels.clearCache),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          _cacheStatusMessage(cacheState.status, labels),
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: cacheState.succeeded
                                ? Theme.of(context).colorScheme.primary
                                : Theme.of(context).colorScheme.outline,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Card(
                child: Column(
                  children: <Widget>[
                    ListTile(
                      leading: const Icon(Icons.info_outline_rounded),
                      title: Text(labels.aboutEntry),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: actions.openAbout,
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.desktop_windows_outlined),
                      title: Text(labels.gameBox),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: actions.openGameBox,
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.volunteer_activism_outlined),
                      title: Text(labels.support),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: actions.openSupport,
                    ),
                  ],
                ),
              ),
            ],
          );
          return SingleChildScrollView(
            padding: EdgeInsets.all(desktop ? 24 : 12),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: content,
              ),
            ),
          );
        },
      ),
    );
  }

  String _cacheStatusMessage(SystemCacheClearStatus? status, SystemLabels labels) =>
      switch (status) {
        SystemCacheClearStatus.cleared => labels.cacheCleared,
        SystemCacheClearStatus.unavailable => labels.cacheServiceUnavailable,
        SystemCacheClearStatus.failed => labels.cacheClearFailed,
        null => '',
      };
}
