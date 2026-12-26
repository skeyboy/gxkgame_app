import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gxk_contracts/gxk_contracts.dart';
import 'package:gxk_core/gxk_core.dart';
import 'package:gxk_l10n/gxk_l10n.dart';
import 'package:gxk_module_membership/src/presentation/l10n/membership_labels.dart';
import 'package:gxk_module_membership/src/presentation/state/membership_providers.dart';
import 'package:gxk_module_membership/src/presentation/widgets/membership_widgets.dart';
import 'package:gxk_ui/gxk_ui.dart';

/// `/me/favorites` — favorited games with local cache fallback.
@RoutePage()
class FavoritesPage extends ConsumerWidget {
  const FavoritesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final MembershipLabels labels = MembershipLabels.of(context);
    final Strings t = context.t;
    final AsyncValue<List<FavoriteItem>> favorites = ref.watch(membershipFavoritesProvider);
    final String? error = ref.watch(_favoritesErrorProvider);

    return MembershipScaffold(
      title: labels.favorites,
      actions: <Widget>[
        IconButton(
          tooltip: t.common.retry,
          icon: const Icon(Icons.refresh_rounded),
          onPressed: () => ref.invalidate(membershipFavoritesProvider),
        ),
      ],
      child: MembershipLoginGate(
        child: LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final bool desktop = constraints.maxWidth >= 900;
            if (favorites.isLoading) return GxkLoadingView(message: t.common.loading);
            if (favorites.hasError) {
              return GxkErrorView(
                message: t.common.error,
                retryLabel: t.common.retry,
                onRetry: () => ref.invalidate(membershipFavoritesProvider),
              );
            }
            final List<FavoriteItem> items = favorites.value ?? const <FavoriteItem>[];
            if (items.isEmpty) {
              return GxkEmptyView(message: labels.noFavorites, icon: Icons.favorite_border_rounded);
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                if (error != null) MembershipMessageBanner(message: error),
                desktop
                    ? GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 3,
                          mainAxisExtent: 92,
                          crossAxisSpacing: 10,
                          mainAxisSpacing: 10,
                        ),
                        itemCount: items.length,
                        itemBuilder: (BuildContext context, int index) =>
                            _FavoriteTile(item: items[index]),
                      )
                    : ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: items.length,
                        separatorBuilder: (BuildContext context, int index) =>
                            const SizedBox(height: 8),
                        itemBuilder: (BuildContext context, int index) =>
                            _FavoriteTile(item: items[index]),
                      ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _FavoriteTile extends ConsumerWidget {
  const _FavoriteTile({required this.item});

  final FavoriteItem item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ThemeData theme = Theme.of(context);
    final MembershipLabels labels = MembershipLabels.of(context);
    final MembershipNavigationActions actions = ref.watch(membershipNavigationActionsProvider);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        onTap: () => actions.openGameDetail(item.articleId),
        leading: const Icon(Icons.favorite_rounded),
        title: Text(
          item.title.isEmpty ? item.articleId : item.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Text(
          <String>[
            if (item.categoryName.isNotEmpty) item.categoryName,
            if (item.addedAt != null) _formatDate(item.addedAt!),
          ].join(' · '),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.outline),
        ),
        trailing: IconButton(
          tooltip: labels.remove,
          icon: const Icon(Icons.delete_outline_rounded, size: 20),
          onPressed: () => _remove(context, ref),
        ),
      ),
    );
  }

  Future<void> _remove(BuildContext context, WidgetRef ref) async {
    final FavoriteRepository? repository = ref.read(membershipFavoriteRepositoryProvider);
    if (repository == null) return;
    try {
      await repository.toggleFavorite(item.articleId, false);
      if (context.mounted) {
        ref.read(_favoritesErrorProvider.notifier).clear();
        ref.invalidate(membershipFavoritesProvider);
      }
    } on AppFailure catch (error) {
      if (context.mounted) {
        ref.read(_favoritesErrorProvider.notifier).set(error.message);
      }
    }
  }
}

final _favoritesErrorProvider = NotifierProvider<_StringNotifier, String?>(_StringNotifier.new);

class _StringNotifier extends Notifier<String?> {
  @override
  String? build() => null;

  void set(String message) => state = message;

  void clear() => state = null;
}

String _formatDate(DateTime date) =>
    '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
