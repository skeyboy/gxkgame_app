import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gxk_contracts/gxk_contracts.dart';
import 'package:gxk_core/gxk_core.dart';
import 'package:gxk_module_community/src/data/community_static_data.dart';
import 'package:gxk_module_community/src/presentation/l10n/community_labels.dart';
import 'package:gxk_module_community/src/presentation/state/community_providers.dart';
import 'package:gxk_ui/gxk_ui.dart';

/// `/community/faq` — accordion of the six FAQ entries plus a floating
/// 「库服小助手」 help overlay.
@RoutePage()
class CommunityFaqPage extends ConsumerWidget {
  const CommunityFaqPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final CommunityLabels labels = CommunityLabels.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(labels.faq)),
      body: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) =>
            CommunityFaqView(desktop: constraints.maxWidth >= 900),
      ),
    );
  }
}

/// FAQ content shared by the standalone route and the `/community` shell.
class CommunityFaqView extends ConsumerWidget {
  const CommunityFaqView({super.key, required this.desktop});

  final bool desktop;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final CommunityLabels labels = CommunityLabels.of(context);
    final AsyncValue<List<FaqItem>> asyncFaqs = ref.watch(communityFaqsProvider);

    return Stack(
      children: <Widget>[
        asyncFaqs.when(
          loading: () => GxkLoadingView(message: labels.faqHint),
          error: (Object error, StackTrace stackTrace) => GxkErrorView(
            message: error is AppFailure ? error.message : labels.faq,
            retryLabel: 'Retry',
            onRetry: () => ref.invalidate(communityFaqsProvider),
          ),
          data: (List<FaqItem> faqs) {
            if (faqs.isEmpty) {
              return GxkEmptyView(message: labels.faqHint, icon: Icons.help_outline);
            }
            final Widget accordion = _FaqAccordion(faqs: faqs);
            if (!desktop) {
              return SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 96),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    _FaqHint(labels: labels),
                    accordion,
                  ],
                ),
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                SizedBox(
                  width: 230,
                  child: ColoredBox(
                    color: Theme.of(context).colorScheme.surfaceContainerLow,
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(12, 14, 12, 96),
                      children: <Widget>[
                        Text(
                          labels.faq,
                          style: Theme.of(context).textTheme.labelMedium?.copyWith(
                            color: Theme.of(context).colorScheme.outline,
                          ),
                        ),
                        const SizedBox(height: 8),
                        for (int i = 0; i < faqs.length; i++)
                          _FaqDirectoryItem(
                            index: i,
                            label: faqs[i].category.isEmpty ? '${i + 1}' : faqs[i].category,
                            selected: ref.watch(selectedFaqIndexProvider) == i,
                          ),
                      ],
                    ),
                  ),
                ),
                const VerticalDivider(width: 1),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        _FaqHint(labels: labels),
                        accordion,
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
        Positioned(
          right: 16,
          bottom: 16,
          child: FloatingActionButton.extended(
            heroTag: 'community-faq-assistant',
            onPressed: () => _showAssistant(context, ref),
            icon: const Icon(Icons.smart_toy_outlined),
            label: Text(labels.assistant),
          ),
        ),
      ],
    );
  }

  Future<void> _showAssistant(BuildContext context, WidgetRef ref) async {
    final CommunityLabels labels = CommunityLabels.of(context);
    final ThemeData theme = Theme.of(context);
    final CommunityNavigationActions actions = ref.read(communityNavigationActionsProvider);
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (BuildContext sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              GxkSectionHeader(
                title: labels.assistant,
                subtitle: labels.assistantHint,
                padding: EdgeInsets.zero,
              ),
              const SizedBox(height: 12),
              for (final FaqItem tip in CommunityStaticData.assistantTips) ...<Widget>[
                ExpansionTile(
                  title: Text(tip.question, style: theme.textTheme.titleSmall),
                  children: <Widget>[
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                      child: Text(tip.answer, style: theme.textTheme.bodySmall),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 12),
              Row(
                children: <Widget>[
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        Navigator.of(sheetContext).pop();
                        actions.openNotes();
                      },
                      child: Text(labels.notes),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        Navigator.of(sheetContext).pop();
                        actions.openAbout();
                      },
                      child: Text(labels.about),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FaqHint extends StatelessWidget {
  const _FaqHint({required this.labels});

  final CommunityLabels labels;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(
        labels.faqHint,
        style: Theme.of(
          context,
        ).textTheme.bodySmall?.copyWith(color: Theme.of(context).colorScheme.outline),
      ),
    );
  }
}

class _FaqDirectoryItem extends ConsumerWidget {
  const _FaqDirectoryItem({required this.index, required this.label, required this.selected});

  final int index;
  final String label;
  final bool selected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ThemeData theme = Theme.of(context);
    return ListTile(
      dense: true,
      selected: selected,
      selectedTileColor: theme.colorScheme.primaryContainer.withValues(alpha: 0.4),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      title: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
      onTap: () => ref.read(selectedFaqIndexProvider.notifier).select(index),
    );
  }
}

class _FaqAccordion extends ConsumerStatefulWidget {
  const _FaqAccordion({required this.faqs});

  final List<FaqItem> faqs;

  @override
  ConsumerState<_FaqAccordion> createState() => _FaqAccordionState();
}

class _FaqAccordionState extends ConsumerState<_FaqAccordion> {
  late final List<ExpansionTileController> _controllers = List<ExpansionTileController>.generate(
    widget.faqs.length,
    (_) => ExpansionTileController(),
  );
  @override
  Widget build(BuildContext context) {
    ref.listen<int>(selectedFaqIndexProvider, (int? previous, int selected) {
      if (selected >= 0 && selected < _controllers.length) {
        _controllers[selected].expand();
      }
    });
    return Column(
      children: <Widget>[
        for (int i = 0; i < widget.faqs.length; i++)
          Card(
            clipBehavior: Clip.antiAlias,
            margin: const EdgeInsets.only(bottom: 8),
            child: ExpansionTile(
              controller: _controllers[i],
              initiallyExpanded: i == 0,
              maintainState: true,
              expandedCrossAxisAlignment: CrossAxisAlignment.start,
              title: Text(
                widget.faqs[i].question,
                style: Theme.of(
                  context,
                ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
              ),
              subtitle: widget.faqs[i].category.isEmpty
                  ? null
                  : Text(
                      widget.faqs[i].category,
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: Theme.of(context).colorScheme.outline,
                      ),
                    ),
              onExpansionChanged: (bool isExpanded) {
                if (isExpanded) {
                  ref.read(selectedFaqIndexProvider.notifier).select(i);
                }
              },
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  child: Text(widget.faqs[i].answer, style: Theme.of(context).textTheme.bodyMedium),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
