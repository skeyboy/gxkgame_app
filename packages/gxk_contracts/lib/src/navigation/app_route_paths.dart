/// Canonical route paths shared across modules and deep links.
///
/// Modules register their pages with these paths; other modules navigate by
/// injecting the corresponding navigator contract instead of importing pages.
abstract final class AppRoutePaths {
  static const String home = '/';
  static const String gameList = '/games';
  static const String gameDetail = '/games/:articleId';
  static const String hotRank = '/games/hot';
  static const String login = '/login';

  static String gameDetailOf(String articleId) => '/games/$articleId';
}
