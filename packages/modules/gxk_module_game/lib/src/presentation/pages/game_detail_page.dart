import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_html/flutter_html.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gxk_contracts/gxk_contracts.dart';
import 'package:gxk_core/gxk_core.dart';
import 'package:gxk_l10n/gxk_l10n.dart';
import 'package:gxk_module_game/src/presentation/state/game_providers.dart';
import 'package:gxk_module_game/src/presentation/utils/html_text.dart';
import 'package:gxk_ui/gxk_ui.dart';

/// Encrypted-route game detail: title, extract code, download links and the
/// HTML description rendered as rich text (images / headings / tables).
@RoutePage()
class GameDetailPage extends ConsumerStatefulWidget {
  const GameDetailPage({super.key, required this.articleId});

  final String articleId;

  @override
  ConsumerState<GameDetailPage> createState() => _GameDetailPageState();
}

class _GameDetailPageState extends ConsumerState<GameDetailPage> {
  bool _expanded = false;

  Future<void> _copy(String text) async {
    final Strings t = context.t;
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(t.detail.copied), duration: const Duration(seconds: 1)));
  }

  @override
  Widget build(BuildContext context) {
    final Strings t = context.t;
    final AsyncValue<GameDetail> asyncDetail = ref.watch(gameDetailProvider(widget.articleId));

    return Scaffold(
      appBar: AppBar(title: Text(t.detail.title)),
      body: asyncDetail.when(
        loading: () => GxkLoadingView(message: t.common.loading),
        error: (Object error, StackTrace stackTrace) => GxkErrorView(
          message: error is AppFailure ? error.message : t.common.error,
          retryLabel: t.common.retry,
          onRetry: () => ref.invalidate(gameDetailProvider(widget.articleId)),
        ),
        data: (GameDetail detail) => RefreshIndicator(
          onRefresh: () => ref.refresh(gameDetailProvider(widget.articleId).future),
          child: _buildContent(context, detail, t),
        ),
      ),
    );
  }

  Widget _buildContent(BuildContext context, GameDetail detail, Strings t) {
    final ThemeData theme = Theme.of(context);
    final List<String> categories = detail.categoryName
        .split(',')
        .map((String e) => e.trim())
        .where((String e) => e.isNotEmpty)
        .toList(growable: false);
    final String description = stripHtmlToText(detail.contentsHtml);
    final List<(String, String)> links = <(String, String)>[
      if (detail.downLink != null) (t.detail.baidu, detail.downLink!),
      if (detail.downLinkKQ != null) (t.detail.quark, detail.downLinkKQ!),
      if (detail.downLinkXL != null) (t.detail.xunlei, detail.downLinkXL!),
    ];

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
      children: <Widget>[
        Text(detail.title, style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: <Widget>[
            if (detail.fromCache)
              Chip(
                visualDensity: VisualDensity.compact,
                avatar: const Icon(Icons.offline_pin_rounded, size: 16),
                label: Text(t.games.fromCache),
              ),
            for (final String c in categories)
              Chip(visualDensity: VisualDensity.compact, label: Text(c)),
            if (detail.author != null)
              Text('${t.detail.author}: ${detail.author}', style: theme.textTheme.bodySmall),
            Text('${t.detail.publishDate}: ${formatGxkDate(detail.publishDate)}', style: theme.textTheme.bodySmall),
            if (detail.readTimes != null)
              Text('${t.detail.readTimes}: ${detail.readTimes}', style: theme.textTheme.bodySmall),
          ],
        ),
        const SizedBox(height: 18),
        _SectionCard(
          title: t.detail.codeTitle,
          icon: Icons.key_rounded,
          child: detail.code == null
              ? Text(t.detail.noCode, style: theme.textTheme.bodyMedium)
              : Row(
                  children: <Widget>[
                    Expanded(
                      child: SelectableText(
                        detail.code!,
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.2,
                          fontFamily: 'monospace',
                        ),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () => _copy(detail.code!),
                      icon: const Icon(Icons.copy_rounded, size: 18),
                      label: Text(t.detail.copyCode),
                    ),
                  ],
                ),
        ),
        const SizedBox(height: 12),
        _SectionCard(
          title: t.detail.linksTitle,
          icon: Icons.cloud_download_rounded,
          child: links.isEmpty
              ? Text(t.detail.noLinks, style: theme.textTheme.bodyMedium)
              : Column(
                  children: <Widget>[
                    for (final (String, String) link in links)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          children: <Widget>[
                            SizedBox(
                              width: 92,
                              child: Text(link.$1, style: theme.textTheme.labelLarge),
                            ),
                            Expanded(
                              child: SelectableText(link.$2, style: theme.textTheme.bodySmall),
                            ),
                            IconButton(
                              tooltip: t.detail.copyCode,
                              onPressed: () => _copy(link.$2),
                              icon: const Icon(Icons.copy_rounded, size: 18),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
        ),
        if (description.isNotEmpty) ...<Widget>[
          const SizedBox(height: 12),
          _SectionCard(
            title: t.detail.contentTitle,
            icon: Icons.article_rounded,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                if (_expanded)
                  Html(
                    data: detail.contentsHtml,
                    style: <String, Style>{
                      'body': Style(
                        margin: Margins.zero,
                        padding: HtmlPaddings.zero,
                        lineHeight: LineHeight(1.6),
                        fontSize: FontSize(theme.textTheme.bodyMedium?.fontSize ?? 14),
                      ),
                      'img': Style(
                        width: Width(100, Unit.percent),
                        height: Height.auto(),
                      ),
                      'h2': Style(fontWeight: FontWeight.w700),
                    },
                  )
                else
                  Text(
                    description,
                    maxLines: 10,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium?.copyWith(height: 1.6),
                  ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton(
                    onPressed: () => setState(() => _expanded = !_expanded),
                    child: Text(_expanded ? t.detail.collapse : t.detail.expand),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.title, required this.icon, required this.child});

  final String title;
  final IconData icon;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 12, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Icon(icon, size: 18, color: theme.colorScheme.primary),
                const SizedBox(width: 6),
                Text(
                  title,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: theme.colorScheme.primary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            child,
          ],
        ),
      ),
    );
  }
}
