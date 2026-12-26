import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_html/flutter_html.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gxk_contracts/gxk_contracts.dart';
import 'package:gxk_core/gxk_core.dart';
import 'package:gxk_l10n/gxk_l10n.dart';
import 'package:gxk_module_game/src/presentation/state/game_providers.dart';
import 'package:gxk_module_game/src/presentation/utils/detail_html_parser.dart';
import 'package:gxk_module_game/src/presentation/utils/external_link.dart';
import 'package:gxk_module_game/src/presentation/utils/html_text.dart';
import 'package:gxk_ui/gxk_ui.dart';

/// Encrypted-route game detail: image gallery, rich description, system
/// requirements, extract code, multi-pan links, favorites, download logs and
/// single-game purchase hint.
@RoutePage()
class GameDetailPage extends ConsumerStatefulWidget {
  const GameDetailPage({super.key, required this.articleId});

  final String articleId;

  @override
  ConsumerState<GameDetailPage> createState() => _GameDetailPageState();
}

class _GameDetailPageState extends ConsumerState<GameDetailPage> {
  bool _expanded = false;
  bool _isFav = false;
  bool _detailInitialized = false;
  bool _purchaseChecked = false;
  bool _purchased = true;

  Future<void> _copy(String text) async {
    final Strings t = context.t;
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(t.detail.copied), duration: const Duration(seconds: 1)),
      );
  }

  /// Records the "view" download log and checks single-game purchase status.
  ///
  /// 最近浏览由 `gameDetailProvider` -> `GameRepositoryImpl.fetchGameDetail`
  /// 写入现有 `GameCacheDao`（`cached_games` + `download_logs`），不新增表。
  Future<void> _onDetailReady(GameDetail detail) async {
    final FavoriteRepository? favorites = optionalFavoriteRepository;
    if (favorites != null) {
      try {
        await favorites.saveDownloadLog(articleId: detail.articleId, action: 'view');
      } catch (_) {
        // Logging is best-effort; never block the detail page.
      }
    }
    if (!detail.ispan) return;
    final PaymentRepository? payment = optionalPaymentRepository;
    if (payment == null) return; // safe no-op when membership module is absent
    try {
      final bool purchased = await payment.isGamePurchased(detail.articleId);
      if (!mounted) return;
      setState(() {
        _purchased = purchased;
        _purchaseChecked = true;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _purchaseChecked = true);
    }
  }

  Future<void> _toggleFavorite(GameDetail detail) async {
    final FavoriteRepository? favorites = optionalFavoriteRepository;
    if (favorites == null) return; // safe no-op when not registered
    final bool next = !_isFav;
    try {
      await favorites.toggleFavorite(detail.articleId, next);
      if (!mounted) return;
      setState(() => _isFav = next);
    } catch (error) {
      if (!mounted) return;
      final Strings t = context.t;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error is AppFailure ? error.message : t.common.error)));
    }
  }

  Future<void> _openLink(GameDetail detail, String url, String? downloadType) async {
    final FavoriteRepository? favorites = optionalFavoriteRepository;
    if (favorites != null) {
      try {
        await favorites.saveDownloadLog(
          articleId: detail.articleId,
          action: 'download',
          downloadType: downloadType,
        );
      } catch (_) {
        // Logging is best-effort.
      }
    }
    final Uri? uri = Uri.tryParse(url);
    if (uri == null || !uri.hasScheme || !<String>['http', 'https'].contains(uri.scheme)) {
      await _copy(url);
      return;
    }
    try {
      await openExternalLink(url);
    } catch (_) {
      await _copy(url);
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('无法打开外链，已复制链接'), duration: Duration(seconds: 2)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final Strings t = context.t;
    final AsyncValue<GameDetail> asyncDetail = ref.watch(gameDetailProvider(widget.articleId));
    final GameDetail? ready = asyncDetail.value;
    if (ready != null && !_detailInitialized) {
      _detailInitialized = true;
      _isFav = ready.isFav;
      unawaited(_onDetailReady(ready));
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(t.detail.title),
        actions: <Widget>[
          IconButton(
            tooltip: _isFav ? '取消收藏' : '加入收藏',
            icon: Icon(_isFav ? Icons.favorite_rounded : Icons.favorite_border_rounded),
            onPressed: ready == null ? null : () => _toggleFavorite(ready),
          ),
        ],
      ),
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
    final String? code = detail.code ?? detail.realCode;
    final List<String> images = collectDetailImages(detail.contentsHtml, coverUrl: detail.imageUrl);
    final List<GameSpecSection> specSections = parseSystemRequirements(detail.contentsHtml);
    final List<(String, String, String)> links = <(String, String, String)>[
      if (detail.downLink != null) (t.detail.baidu, detail.downLink!, 'baidu'),
      if (detail.downLinkKQ != null) (t.detail.quark, detail.downLinkKQ!, 'quark'),
      if (detail.downLinkXL != null) (t.detail.xunlei, detail.downLinkXL!, 'xunlei'),
    ];

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
      children: <Widget>[
        if (images.isNotEmpty) ...<Widget>[
          _GalleryCarousel(images: images),
          const SizedBox(height: 16),
        ],
        Text(
          detail.title,
          style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
        ),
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
            Text(
              '${t.detail.publishDate}: ${formatGxkDate(detail.publishDate)}',
              style: theme.textTheme.bodySmall,
            ),
            if (detail.readTimes != null)
              Text('${t.detail.readTimes}: ${detail.readTimes}', style: theme.textTheme.bodySmall),
          ],
        ),
        const SizedBox(height: 12),
        Align(
          alignment: Alignment.centerLeft,
          child: OutlinedButton.icon(
            onPressed: () => _toggleFavorite(detail),
            icon: Icon(_isFav ? Icons.favorite_rounded : Icons.favorite_border_rounded),
            label: Text(_isFav ? '取消收藏' : '加入收藏'),
          ),
        ),
        if (_purchaseChecked && !_purchased && detail.ispan) ...<Widget>[
          const SizedBox(height: 12),
          _SectionCard(
            title: '单游戏付费解锁',
            icon: Icons.lock_outlined,
            child: Text('此资源需单游戏付费解锁（¥1.98），完成支付后即可使用全部下载地址。', style: theme.textTheme.bodyMedium),
          ),
        ],
        const SizedBox(height: 12),
        _SectionCard(
          title: t.detail.codeTitle,
          icon: Icons.key_rounded,
          child: code == null
              ? Text(t.detail.noCode, style: theme.textTheme.bodyMedium)
              : Row(
                  children: <Widget>[
                    Expanded(
                      child: SelectableText(
                        code,
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.2,
                          fontFamily: 'monospace',
                        ),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () => _copy(code),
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
                    for (final (String, String, String) link in links)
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
                              tooltip: '打开${link.$1}',
                              onPressed: () => _openLink(detail, link.$2, link.$3),
                              icon: const Icon(Icons.open_in_new_rounded, size: 18),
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
        if (specSections.isNotEmpty) ...<Widget>[
          const SizedBox(height: 12),
          _CollapsibleSectionCard(
            title: '系统配置',
            icon: Icons.memory_rounded,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                for (final GameSpecSection section in specSections) ...<Widget>[
                  if (specSections.length > 1 || section.title != '系统配置') ...<Widget>[
                    Text(
                      section.title,
                      style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 6),
                  ],
                  Table(
                    columnWidths: const <int, TableColumnWidth>{
                      0: FixedColumnWidth(108),
                      1: FlexColumnWidth(),
                    },
                    children: <TableRow>[
                      for (final MapEntry<String, String> row in section.rows)
                        TableRow(
                          children: <Widget>[
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 4),
                              child: Text(
                                row.key,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.outline,
                                ),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 4),
                              child: Text(row.value, style: theme.textTheme.bodySmall),
                            ),
                          ],
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                ],
              ],
            ),
          ),
        ],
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
                      'img': Style(width: Width(100, Unit.percent), height: Height.auto()),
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

class _GalleryCarousel extends StatefulWidget {
  const _GalleryCarousel({required this.images});

  final List<String> images;

  @override
  State<_GalleryCarousel> createState() => _GalleryCarouselState();
}

class _GalleryCarouselState extends State<_GalleryCarousel> {
  late final PageController _controller = PageController();
  int _index = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(
        height: 220,
        child: Stack(
          alignment: Alignment.bottomCenter,
          children: <Widget>[
            PageView.builder(
              controller: _controller,
              itemCount: widget.images.length,
              onPageChanged: (int index) => setState(() => _index = index),
              itemBuilder: (BuildContext context, int index) => Image.network(
                widget.images[index],
                fit: BoxFit.cover,
                errorBuilder: (BuildContext context, Object error, StackTrace? stackTrace) =>
                    Container(
                      color: theme.colorScheme.surfaceContainerHighest,
                      child: Icon(
                        Icons.image_not_supported_outlined,
                        color: theme.colorScheme.outline,
                      ),
                    ),
              ),
            ),
            if (widget.images.length > 1)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    for (int i = 0; i < widget.images.length; i++)
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        width: i == _index ? 16 : 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: i == _index
                              ? theme.colorScheme.primary
                              : theme.colorScheme.onSurface.withValues(alpha: 0.4),
                          borderRadius: BorderRadius.circular(3),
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

class _CollapsibleSectionCard extends StatelessWidget {
  const _CollapsibleSectionCard({required this.title, required this.icon, required this.child});

  final String title;
  final IconData icon;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Card(
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.fromLTRB(16, 6, 8, 6),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          leading: Icon(icon, size: 18, color: theme.colorScheme.primary),
          title: Text(
            title,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: theme.colorScheme.primary,
            ),
          ),
          children: <Widget>[child],
        ),
      ),
    );
  }
}
