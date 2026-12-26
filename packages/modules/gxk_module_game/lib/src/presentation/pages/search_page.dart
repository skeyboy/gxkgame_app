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

/// Keyword search page (`/search`) backed by `GameRepository.fetchGames`.
@RoutePage()
class SearchPage extends ConsumerStatefulWidget {
  const SearchPage({super.key, this.keyword});

  /// Optional initial keyword passed by `GameNavigator.openSearch`.
  final String? keyword;

  @override
  ConsumerState<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends ConsumerState<SearchPage> {
  static const int _pageSize = 20;

  late final TextEditingController _controller;
  int _page = 1;
  String _keyword = '';

  @override
  void initState() {
    super.initState();
    _keyword = widget.keyword?.trim() ?? '';
    _controller = TextEditingController(text: _keyword);
  }

  @override
  void didUpdateWidget(SearchPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.keyword != widget.keyword) {
      _keyword = widget.keyword?.trim() ?? '';
      _controller.text = _keyword;
      _page = 1;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    setState(() {
      _keyword = _controller.text.trim();
      _page = 1;
    });
  }

  @override
  Widget build(BuildContext context) {
    final Strings t = context.t;
    final GameListQuery query = GameListQuery(
      page: _page,
      pageSize: _pageSize,
      keyword: _keyword.isEmpty ? null : _keyword,
    );
    final AsyncValue<GameListResult> asyncResult = ref.watch(gameSearchProvider(query));

    return Scaffold(
      appBar: AppBar(title: Text(t.games.search)),
      body: Column(
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: TextField(
                    controller: _controller,
                    autofocus: _keyword.isEmpty,
                    textInputAction: TextInputAction.search,
                    onSubmitted: (_) => _submit(),
                    decoration: InputDecoration(
                      hintText: t.games.searchHint,
                      prefixIcon: const Icon(Icons.search_rounded),
                      isDense: true,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton(onPressed: _submit, child: Text(t.games.search)),
              ],
            ),
          ),
          Expanded(
            child: asyncResult.when(
              loading: () => GxkLoadingView(message: t.common.loading),
              error: (Object error, StackTrace stackTrace) => GxkErrorView(
                message: error is AppFailure ? error.message : t.common.error,
                retryLabel: t.common.retry,
                onRetry: () => ref.invalidate(gameSearchProvider(query)),
              ),
              data: (GameListResult result) => _buildData(context, result, t),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildData(BuildContext context, GameListResult result, Strings t) {
    if (result.items.isEmpty) {
      return GxkEmptyView(message: t.games.empty, icon: Icons.search_off_rounded);
    }
    return Column(
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          child: Text(
            t.games.total(count: result.totalCount),
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ),
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            itemCount: result.items.length,
            separatorBuilder: (BuildContext context, int index) => const SizedBox(height: 10),
            itemBuilder: (BuildContext context, int index) {
              final GameSummary game = result.items[index];
              return GameCard(
                game: game,
                onTap: () => context.router.push(GameDetailRoute(articleId: game.articleId)),
              );
            },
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
}
