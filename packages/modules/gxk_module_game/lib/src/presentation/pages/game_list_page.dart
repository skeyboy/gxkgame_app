import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gxk_contracts/gxk_contracts.dart';
import 'package:gxk_core/gxk_core.dart';
import 'package:gxk_l10n/gxk_l10n.dart';
import 'package:gxk_module_game/src/presentation/state/game_providers.dart';
import 'package:gxk_module_game/src/presentation/widgets/game_card.dart';
import 'package:gxk_module_game/src/router/game_module_router.dart';
import 'package:gxk_ui/gxk_ui.dart';

/// Paged, searchable and category-filterable game library.
///
/// Desktop (>= 700px) shows a left category sidebar with a result grid;
/// mobile shows horizontal category chips above a single-column card list.
@RoutePage()
class GameListPage extends ConsumerStatefulWidget {
  const GameListPage({super.key, this.keyword, this.categoryId});

  /// Optional initial keyword (e.g. from home's quick search).
  final String? keyword;

  /// Optional initial category id (`cateId` on `/game/list`).
  final String? categoryId;

  @override
  ConsumerState<GameListPage> createState() => _GameListPageState();
}

class _GameListPageState extends ConsumerState<GameListPage> {
  static const int _pageSize = 20;
  static const double _wideBreakpoint = 700;

  late final TextEditingController _searchController;
  int _page = 1;
  String _keyword = '';
  String? _categoryId;

  @override
  void initState() {
    super.initState();
    _keyword = widget.keyword?.trim() ?? '';
    _categoryId = _cleanId(widget.categoryId);
    _searchController = TextEditingController(text: _keyword);
  }

  @override
  void didUpdateWidget(GameListPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.keyword != widget.keyword || oldWidget.categoryId != widget.categoryId) {
      _keyword = widget.keyword?.trim() ?? '';
      _categoryId = _cleanId(widget.categoryId);
      _searchController.text = _keyword;
      _page = 1;
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  static String? _cleanId(String? value) {
    final String? trimmed = value?.trim();
    return (trimmed == null || trimmed.isEmpty) ? null : trimmed;
  }

  void _submitSearch() {
    FocusScope.of(context).unfocus();
    setState(() {
      _keyword = _searchController.text.trim();
      _page = 1;
    });
  }

  void _selectCategory(String? categoryId) {
    setState(() {
      _categoryId = categoryId;
      _page = 1;
    });
  }

  @override
  Widget build(BuildContext context) {
    final Strings t = context.t;
    final AsyncValue<List<GameCategory>> asyncCategories = ref.watch(gameCategoriesProvider);
    final List<GameCategory> categories = asyncCategories.value ?? const <GameCategory>[];
    final GameListQuery query = GameListQuery(
      page: _page,
      pageSize: _pageSize,
      keyword: _keyword.isEmpty ? null : _keyword,
      categoryId: _categoryId,
    );
    final AsyncValue<GameListResult> asyncResult = ref.watch(gameListProvider(query));

    return Scaffold(
      appBar: AppBar(title: Text(t.games.title)),
      body: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final bool wide = constraints.maxWidth >= _wideBreakpoint;
          if (wide) {
            return Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                SizedBox(
                  width: 220,
                  child: _CategorySidebar(
                    categories: categories,
                    selectedId: _categoryId,
                    onSelect: _selectCategory,
                  ),
                ),
                const VerticalDivider(width: 1),
                Expanded(
                  child: Column(
                    children: <Widget>[
                      _buildSearchBar(t),
                      Expanded(child: _buildResult(asyncResult, query, t, wide: true)),
                    ],
                  ),
                ),
              ],
            );
          }
          return Column(
            children: <Widget>[
              _buildSearchBar(t),
              _CategoryChips(
                categories: categories,
                selectedId: _categoryId,
                onSelect: _selectCategory,
              ),
              Expanded(child: _buildResult(asyncResult, query, t, wide: false)),
            ],
          );
        },
      ),
    );
  }

  Widget _buildSearchBar(Strings t) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Row(
        children: <Widget>[
          Expanded(
            child: TextField(
              controller: _searchController,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _submitSearch(),
              decoration: InputDecoration(
                hintText: t.games.searchHint,
                prefixIcon: const Icon(Icons.search_rounded),
                isDense: true,
              ),
            ),
          ),
          const SizedBox(width: 8),
          FilledButton(onPressed: _submitSearch, child: Text(t.games.search)),
        ],
      ),
    );
  }

  Widget _buildResult(
    AsyncValue<GameListResult> asyncResult,
    GameListQuery query,
    Strings t, {
    required bool wide,
  }) {
    return asyncResult.when(
      loading: () => GxkLoadingView(message: t.common.loading),
      error: (Object error, StackTrace stackTrace) => GxkErrorView(
        message: error is AppFailure ? error.message : t.common.error,
        retryLabel: t.common.retry,
        onRetry: () => ref.invalidate(gameListProvider(query)),
      ),
      data: (GameListResult result) => _buildData(context, result, t, wide: wide),
    );
  }

  Widget _buildData(BuildContext context, GameListResult result, Strings t, {required bool wide}) {
    if (result.items.isEmpty) {
      return GxkEmptyView(message: t.games.empty, icon: Icons.search_off_rounded);
    }
    return Column(
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          child: Row(
            children: <Widget>[
              Text(
                t.games.total(count: result.totalCount),
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(width: 8),
              if (result.fromCache)
                Chip(
                  visualDensity: VisualDensity.compact,
                  avatar: const Icon(Icons.offline_pin_rounded, size: 16),
                  label: Text(t.games.fromCache),
                ),
            ],
          ),
        ),
        Expanded(
          child: wide
              ? GridView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                  itemCount: result.items.length,
                  gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 380,
                    mainAxisExtent: 152,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                  ),
                  itemBuilder: (BuildContext context, int index) => _buildCard(result.items[index]),
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                  itemCount: result.items.length,
                  separatorBuilder: (BuildContext context, int index) => const SizedBox(height: 10),
                  itemBuilder: (BuildContext context, int index) => _buildCard(result.items[index]),
                ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                OutlinedButton.icon(
                  onPressed: result.page > 1 ? () => setState(() => _page = result.page - 1) : null,
                  icon: const Icon(Icons.chevron_left_rounded),
                  label: Text(t.games.previous),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: Text(t.games.page(page: result.page, total: result.totalPages)),
                ),
                OutlinedButton.icon(
                  onPressed: result.hasMore ? () => setState(() => _page = result.page + 1) : null,
                  icon: const Icon(Icons.chevron_right_rounded),
                  iconAlignment: IconAlignment.end,
                  label: Text(t.games.next),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCard(GameSummary game) {
    return GameCard(
      game: game,
      onTap: () => context.router.push(GameDetailRoute(articleId: game.articleId)),
    );
  }
}

class _CategorySidebar extends StatelessWidget {
  const _CategorySidebar({
    required this.categories,
    required this.selectedId,
    required this.onSelect,
  });

  final List<GameCategory> categories;
  final String? selectedId;
  final ValueChanged<String?> onSelect;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(8, 12, 8, 12),
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
            child: Text(
              '分类筛选',
              style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
          ListTile(
            dense: true,
            selected: selectedId == null,
            shape: _sidebarShape,
            title: const Text('全部'),
            onTap: () => onSelect(null),
          ),
          for (final GameCategory c in categories)
            ListTile(
              dense: true,
              selected: selectedId == c.categoryId,
              shape: _sidebarShape,
              title: Text(c.name, maxLines: 1, overflow: TextOverflow.ellipsis),
              trailing: c.count > 0
                  ? Text(
                      '${c.count}',
                      style: theme.textTheme.labelSmall?.copyWith(color: theme.colorScheme.outline),
                    )
                  : null,
              onTap: () => onSelect(c.categoryId),
            ),
        ],
      ),
    );
  }
}

const RoundedRectangleBorder _sidebarShape = RoundedRectangleBorder(
  borderRadius: BorderRadius.all(Radius.circular(8)),
);

class _CategoryChips extends StatelessWidget {
  const _CategoryChips({
    required this.categories,
    required this.selectedId,
    required this.onSelect,
  });

  final List<GameCategory> categories;
  final String? selectedId;
  final ValueChanged<String?> onSelect;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: Row(
        children: <Widget>[
          ChoiceChip(
            label: const Text('全部'),
            selected: selectedId == null,
            visualDensity: VisualDensity.compact,
            onSelected: (_) => onSelect(null),
          ),
          for (final GameCategory c in categories) ...<Widget>[
            const SizedBox(width: 8),
            ChoiceChip(
              label: Text(c.count > 0 ? '${c.name} (${c.count})' : c.name),
              selected: selectedId == c.categoryId,
              visualDensity: VisualDensity.compact,
              onSelected: (_) => onSelect(c.categoryId),
            ),
          ],
        ],
      ),
    );
  }
}
