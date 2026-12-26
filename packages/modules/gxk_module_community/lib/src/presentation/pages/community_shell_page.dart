import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gxk_module_community/src/presentation/l10n/community_labels.dart';
import 'package:gxk_module_community/src/presentation/pages/about_page.dart';
import 'package:gxk_module_community/src/presentation/pages/faq_page.dart';
import 'package:gxk_module_community/src/presentation/pages/notes_page.dart';
import 'package:gxk_module_community/src/presentation/state/community_providers.dart';

/// `/community` segmented entry: desktop left-hand directory + right-hand list,
/// mobile top segmented chips. Sections are embedded directly so switching
/// sections never pushes an extra route onto the app stack.
@RoutePage()
class CommunityShellPage extends ConsumerWidget {
  const CommunityShellPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final CommunityLabels labels = CommunityLabels.of(context);
    final int selected = ref.watch(communityShellTabProvider);
    final void Function(int) onSelect = ref.read(communityShellTabProvider.notifier).select;
    final List<String> titles = <String>[labels.notes, labels.faq, labels.about];

    return Scaffold(
      appBar: AppBar(title: Text(labels.title)),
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
    0 => CommunityNotesView(desktop: desktop),
    1 => CommunityFaqView(desktop: desktop),
    _ => CommunityAboutView(desktop: desktop),
  };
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
              CommunityLabels.of(context).subtitle,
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
                  icon: const Icon(Icons.chat_bubble_outline),
                  selectedIcon: const Icon(Icons.chat_bubble_rounded),
                  label: Text(titles[0]),
                ),
                NavigationRailDestination(
                  icon: const Icon(Icons.help_outline),
                  selectedIcon: const Icon(Icons.help_rounded),
                  label: Text(titles[1]),
                ),
                NavigationRailDestination(
                  icon: const Icon(Icons.info_outline),
                  selectedIcon: const Icon(Icons.info_rounded),
                  label: Text(titles[2]),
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
