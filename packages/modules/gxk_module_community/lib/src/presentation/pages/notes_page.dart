import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gxk_contracts/gxk_contracts.dart';
import 'package:gxk_module_community/src/presentation/l10n/community_labels.dart';
import 'package:gxk_module_community/src/presentation/state/community_providers.dart';
import 'package:gxk_ui/gxk_ui.dart';

/// `/community/notes` — guest-readable resource request notes with a login-gated
/// composer, audit notice, webmaster replies, pinned markers and pagination.
@RoutePage()
class CommunityNotesPage extends ConsumerWidget {
  const CommunityNotesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final CommunityLabels labels = CommunityLabels.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(labels.notes)),
      body: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) =>
            CommunityNotesView(desktop: constraints.maxWidth >= 900),
      ),
    );
  }
}

/// Notes content shared by the standalone route and the `/community` shell.
class CommunityNotesView extends ConsumerWidget {
  const CommunityNotesView({super.key, required this.desktop});

  final bool desktop;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (desktop) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          SizedBox(
            width: 340,
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: const <Widget>[_NoteComposer(), SizedBox(height: 16), _FeedbackCard()],
              ),
            ),
          ),
          const VerticalDivider(width: 1),
          const Expanded(child: _NotesList()),
        ],
      );
    }
    return SingleChildScrollView(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: const <Widget>[
          _NoteComposer(),
          SizedBox(height: 12),
          _FeedbackCard(),
          SizedBox(height: 12),
          _NotesList(shrinkWrap: true),
        ],
      ),
    );
  }
}

class _NoteComposer extends ConsumerStatefulWidget {
  const _NoteComposer();

  @override
  ConsumerState<_NoteComposer> createState() => _NoteComposerState();
}

class _NoteComposerState extends ConsumerState<_NoteComposer> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final bool ok = await ref
        .read(communityNotePostControllerProvider.notifier)
        .submit(_controller.text);
    if (!ok || !mounted) return;
    _controller.clear();
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(CommunityLabels.of(context).posted)));
  }

  @override
  Widget build(BuildContext context) {
    final CommunityLabels labels = CommunityLabels.of(context);
    final ThemeData theme = Theme.of(context);
    final CommunityNotePostState state = ref.watch(communityNotePostControllerProvider);
    final AsyncValue<AuthSession?> session = ref.watch(communitySessionProvider);
    final bool signedIn = session.value != null;
    final CommunityNavigationActions actions = ref.watch(communityNavigationActionsProvider);

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            GxkSectionHeader(title: labels.notes, padding: EdgeInsets.zero),
            const SizedBox(height: 8),
            Text(
              labels.notesHint,
              style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.outline),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _controller,
              maxLines: 4,
              maxLength: 500,
              decoration: InputDecoration(
                hintText: labels.writePlaceholder,
                border: const OutlineInputBorder(),
                isDense: true,
              ),
            ),
            const SizedBox(height: 10),
            if (state.needsLogin || !signedIn) ...<Widget>[
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: theme.colorScheme.tertiaryContainer,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        labels.loginRequired,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onTertiaryContainer,
                        ),
                      ),
                    ),
                    TextButton(onPressed: actions.openLogin, child: Text(labels.loginToPost)),
                  ],
                ),
              ),
              const SizedBox(height: 8),
            ],
            if (state.errorMessage != null && !state.needsLogin) ...<Widget>[
              Text(
                state.errorMessage!,
                style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.error),
              ),
              const SizedBox(height: 8),
            ],
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    labels.auditHint,
                    style: theme.textTheme.labelSmall?.copyWith(color: theme.colorScheme.outline),
                  ),
                ),
                FilledButton(
                  onPressed: state.submitting ? null : _submit,
                  child: state.submitting
                      ? const SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(labels.publish),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _FeedbackCard extends ConsumerStatefulWidget {
  const _FeedbackCard();

  @override
  ConsumerState<_FeedbackCard> createState() => _FeedbackCardState();
}

class _FeedbackCardState extends ConsumerState<_FeedbackCard> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final bool ok = await ref
        .read(communityFeedbackControllerProvider.notifier)
        .submit(_controller.text);
    if (!ok || !mounted) return;
    _controller.clear();
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(CommunityLabels.of(context).feedbackSent)));
  }

  @override
  Widget build(BuildContext context) {
    final CommunityLabels labels = CommunityLabels.of(context);
    final ThemeData theme = Theme.of(context);
    final AsyncValue<List<FeedbackItem>> feedbacks = ref.watch(communityFeedbacksProvider);
    final CommunityFeedbackState state = ref.watch(communityFeedbackControllerProvider);
    final List<FeedbackItem> items = feedbacks.value ?? const <FeedbackItem>[];

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            GxkSectionHeader(title: labels.feedback, padding: EdgeInsets.zero),
            const SizedBox(height: 6),
            Text(
              labels.feedbackHint,
              style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.outline),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _controller,
              maxLines: 2,
              decoration: InputDecoration(
                hintText: labels.feedbackPlaceholder,
                border: const OutlineInputBorder(),
                isDense: true,
              ),
            ),
            if (state.errorMessage != null) ...<Widget>[
              const SizedBox(height: 6),
              Text(
                state.errorMessage!,
                style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.error),
              ),
            ],
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton.tonal(
                onPressed: state.submitting ? null : _submit,
                child: Text(labels.sendFeedback),
              ),
            ),
            const SizedBox(height: 10),
            if (items.isEmpty)
              Text(
                labels.noFeedback,
                style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.outline),
              )
            else
              SizedBox(
                height: 40,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: items.length,
                  separatorBuilder: (BuildContext context, int index) => const SizedBox(width: 6),
                  itemBuilder: (BuildContext context, int index) => Chip(
                    visualDensity: VisualDensity.compact,
                    label: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 220),
                      child: Text(
                        items[index].content,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _NotesList extends ConsumerWidget {
  const _NotesList({this.shrinkWrap = false});

  final bool shrinkWrap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final CommunityLabels labels = CommunityLabels.of(context);
    final ThemeData theme = Theme.of(context);
    final int page = ref.watch(communityNotesPageProvider);
    final AsyncValue<List<CommunityNote>> asyncNotes = ref.watch(communityNotesProvider(page));
    final List<CommunityNote> notes = asyncNotes.value ?? const <CommunityNote>[];

    if (asyncNotes.isLoading && notes.isEmpty) {
      return GxkLoadingView(message: labels.notesHint);
    }
    if (notes.isEmpty) {
      return GxkEmptyView(message: labels.noNotes, icon: Icons.chat_bubble_outline);
    }

    return ListView.separated(
      shrinkWrap: shrinkWrap,
      physics: shrinkWrap ? const NeverScrollableScrollPhysics() : null,
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 20),
      itemCount: notes.length + 1,
      separatorBuilder: (BuildContext context, int index) => const SizedBox(height: 8),
      itemBuilder: (BuildContext context, int index) {
        if (index == notes.length) {
          return _PaginationBar(labels: labels, page: page, theme: theme);
        }
        return _NoteCard(note: notes[index], labels: labels, theme: theme);
      },
    );
  }
}

class _NoteCard extends StatelessWidget {
  const _NoteCard({required this.note, required this.labels, required this.theme});

  final CommunityNote note;
  final CommunityLabels labels;
  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    final List<Widget> badges = <Widget>[
      if (note.isTop)
        Chip(
          visualDensity: VisualDensity.compact,
          label: Text(labels.pinned),
          backgroundColor: theme.colorScheme.primaryContainer,
        ),
      if (note.isMember) Chip(visualDensity: VisualDensity.compact, label: Text(labels.member)),
      if (note.isPermanent)
        Chip(visualDensity: VisualDensity.compact, label: Text(labels.permanent)),
    ];

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                for (final Widget badge in badges) ...<Widget>[badge, const SizedBox(width: 6)],
                const Spacer(),
                if (note.createTime != null)
                  Text(
                    _formatTime(note.createTime!),
                    style: theme.textTheme.labelSmall?.copyWith(color: theme.colorScheme.outline),
                  ),
              ],
            ),
            if (badges.isNotEmpty || note.createTime != null) const SizedBox(height: 8),
            Text(note.content, style: theme.textTheme.bodyMedium),
            if (note.reply != null && note.reply!.isNotEmpty) ...<Widget>[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Icon(Icons.reply_all_rounded, size: 16, color: theme.colorScheme.primary),
                        const SizedBox(width: 6),
                        Text(
                          labels.webmasterReply,
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: theme.colorScheme.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(note.reply!, style: theme.textTheme.bodySmall),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _formatTime(DateTime time) =>
      '${time.year.toString().padLeft(4, '0')}-${time.month.toString().padLeft(2, '0')}-'
      '${time.day.toString().padLeft(2, '0')} ${time.hour.toString().padLeft(2, '0')}:'
      '${time.minute.toString().padLeft(2, '0')}';
}

class _PaginationBar extends ConsumerWidget {
  const _PaginationBar({required this.labels, required this.page, required this.theme});

  final CommunityLabels labels;
  final int page;
  final ThemeData theme;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bool hasMore = ref.watch(communityNotesProvider(page + 1)).value?.isNotEmpty ?? false;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          OutlinedButton(
            onPressed: page <= 1
                ? null
                : () => ref.read(communityNotesPageProvider.notifier).previousPage(),
            child: Text(labels.prevPage),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Text(
              labels.pageOf(page),
              style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.outline),
            ),
          ),
          OutlinedButton(
            onPressed: hasMore
                ? () => ref.read(communityNotesPageProvider.notifier).nextPage()
                : null,
            child: Text(labels.nextPage),
          ),
        ],
      ),
    );
  }
}
