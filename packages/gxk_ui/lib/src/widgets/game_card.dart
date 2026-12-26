import 'package:flutter/material.dart';
import 'package:gxk_ui/src/theme/gxk_theme.dart';

/// Compact layout of [GxkGameCard].
///
/// [GxkGameCardLayout.horizontal] matches the desktop dense grid/list row;
/// [GxkGameCardLayout.vertical] matches the mobile single-column cover card.
enum GxkGameCardLayout { horizontal, vertical }

/// Shared compact game card for desktop and mobile surfaces.
///
/// Accepts primitive fields instead of domain models so every feature module
/// (home, game, discovery, admin) can reuse it without coupling to each other.
class GxkGameCard extends StatelessWidget {
  const GxkGameCard({
    super.key,
    required this.title,
    required this.onTap,
    this.categoryName = '',
    this.imageUrl,
    this.publishDate,
    this.layout = GxkGameCardLayout.horizontal,
    this.rank,
    this.isTop = false,
  });

  final String title;
  final VoidCallback onTap;
  final String categoryName;
  final String? imageUrl;
  final DateTime? publishDate;
  final GxkGameCardLayout layout;
  final int? rank;
  final bool isTop;

  @override
  Widget build(BuildContext context) {
    return switch (layout) {
      GxkGameCardLayout.horizontal => _buildHorizontal(context),
      GxkGameCardLayout.vertical => _buildVertical(context),
    };
  }

  Widget _buildHorizontal(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: <Widget>[
              if (rank != null) _RankBadge(rank: rank!),
              _Cover(url: imageUrl, width: 92, height: 58),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: <Widget>[
                        if (isTop) ...<Widget>[
                          _Tag(
                            label: 'TOP',
                            color: GxkColors.brand.withValues(alpha: 0.12),
                          ),
                          const SizedBox(width: 6),
                        ],
                        if (categoryName.isNotEmpty)
                          _Tag(
                            label: categoryName,
                            color: theme.colorScheme.surfaceContainerHighest,
                          ),
                        const Spacer(),
                        if (publishDate != null)
                          Text(
                            _formatDate(publishDate!),
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: theme.colorScheme.outline,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildVertical(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            SizedBox(
              width: double.infinity,
              child: _Cover(url: imageUrl, width: null, height: 124),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: <Widget>[
                      if (isTop) ...<Widget>[
                        _Tag(
                          label: 'TOP',
                          color: GxkColors.brand.withValues(alpha: 0.12),
                        ),
                        const SizedBox(width: 6),
                      ],
                      if (categoryName.isNotEmpty)
                        _Tag(
                          label: categoryName,
                          color: theme.colorScheme.surfaceContainerHighest,
                        ),
                      const Spacer(),
                      if (publishDate != null)
                        Text(
                          _formatDate(publishDate!),
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: theme.colorScheme.outline,
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  static String _formatDate(DateTime date) =>
      '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
}

class _Cover extends StatelessWidget {
  const _Cover({required this.url, required this.width, required this.height});

  final String? url;
  final double? width;
  final double height;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Widget placeholder = SizedBox(
      width: width,
      height: height,
      child: ColoredBox(
        color: theme.colorScheme.surfaceContainerHighest,
        child: Center(
          child: Icon(
            Icons.videogame_asset_rounded,
            color: theme.colorScheme.outline,
            size: height * 0.36,
          ),
        ),
      ),
    );
    if (url == null || url!.trim().isEmpty) return placeholder;
    return ClipRRect(
      borderRadius: const BorderRadius.all(Radius.circular(10)),
      child: Image.network(
        url!,
        width: width,
        height: height,
        fit: BoxFit.cover,
        errorBuilder:
            (BuildContext context, Object error, StackTrace? stackTrace) =>
                placeholder,
      ),
    );
  }
}

class _RankBadge extends StatelessWidget {
  const _RankBadge({required this.rank});

  final int rank;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Color color = switch (rank) {
      1 => const Color(0xFFD4A017),
      2 => const Color(0xFF8C9BA5),
      3 => const Color(0xFFB87333),
      _ => theme.colorScheme.outline,
    };
    return SizedBox(
      width: 26,
      child: Text(
        '$rank',
        textAlign: TextAlign.center,
        style: theme.textTheme.titleMedium?.copyWith(
          color: color,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: Theme.of(
          context,
        ).textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w600),
      ),
    );
  }
}
