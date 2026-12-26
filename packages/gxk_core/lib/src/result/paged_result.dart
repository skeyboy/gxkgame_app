/// Minimal page container used across repository contracts.
class PagedResult<T> {
  const PagedResult({
    required this.items,
    required this.page,
    required this.pageSize,
    required this.totalCount,
    required this.totalPages,
    this.fromCache = false,
  });

  const PagedResult.empty({this.page = 1, this.pageSize = 20})
      : items = const [],
        totalCount = 0,
        totalPages = 0,
        fromCache = false;

  final List<T> items;
  final int page;
  final int pageSize;
  final int totalCount;
  final int totalPages;

  /// True when the payload was served from the local drift cache.
  final bool fromCache;

  bool get hasMore => page < totalPages;
}
