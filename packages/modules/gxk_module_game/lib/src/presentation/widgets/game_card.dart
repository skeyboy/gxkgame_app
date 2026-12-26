import 'package:flutter/material.dart';
import 'package:gxk_contracts/gxk_contracts.dart';
import 'package:gxk_module_game/src/presentation/utils/html_text.dart';

/// List row for a game summary. Used by the library list and home "recently
/// viewed" section.
class GameCard extends StatelessWidget {
  const GameCard({super.key, required this.game, required this.onTap, this.rank});

  final GameSummary game;
  final VoidCallback onTap;
  final int? rank;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final List<String> categories = game.categoryName
        .split(',')
        .map((String e) => e.trim())
        .where((String e) => e.isNotEmpty)
        .take(3)
        .toList(growable: false);

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              if (rank != null) _RankBadge(rank: rank!),
              if (game.imageUrl != null) ...<Widget>[
                _Cover(url: game.imageUrl!),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      game.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: <Widget>[
                        if (game.isTop)
                          _Tag(label: '#TOP', color: theme.colorScheme.tertiaryContainer),
                        if (game.articleType == 1)
                          _Tag(label: 'NEW', color: theme.colorScheme.primaryContainer)
                        else if (game.articleType == 2)
                          _Tag(label: 'UPDATE', color: theme.colorScheme.secondaryContainer),
                        for (final String c in categories)
                          _Tag(label: c, color: theme.colorScheme.surfaceContainerHighest),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: <Widget>[
                        Icon(Icons.event_rounded, size: 14, color: theme.colorScheme.outline),
                        const SizedBox(width: 4),
                        Text(
                          formatGxkDate(game.publishDate),
                          style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.outline),
                        ),
                        const Spacer(),
                        if (game.downLink != null || game.downLinkKQ != null)
                          Icon(Icons.link_rounded, size: 16, color: theme.colorScheme.primary),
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
}

class _Cover extends StatelessWidget {
  const _Cover({required this.url});

  final String url;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: Image.network(
        url,
        width: 104,
        height: 62,
        fit: BoxFit.cover,
        errorBuilder: (BuildContext context, Object error, StackTrace? stackTrace) => Container(
          width: 104,
          height: 62,
          color: theme.colorScheme.surfaceContainerHighest,
          child: Icon(Icons.videogame_asset_rounded, color: theme.colorScheme.outline),
        ),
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
      width: 30,
      child: Text(
        '$rank',
        textAlign: TextAlign.center,
        style: theme.textTheme.titleLarge?.copyWith(color: color, fontWeight: FontWeight.w800),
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
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(6)),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w600),
      ),
    );
  }
}
