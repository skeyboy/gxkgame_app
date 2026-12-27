/// Normalizes the link shapes accepted from OS deep links / external sources
/// into the app-relative path expected by [RouteUrlRegistry.resolve].
///
/// Supported inputs:
/// - relative app paths: `/games/42?from=search`
/// - custom scheme: `gxk://games/42` → `/games/42`
/// - site links: `https://gxkgame.com/games/42` → `/games/42`
///
/// Anything else returns `null` so the caller can report `noMatch`.
abstract final class RouteLinkNormalizer {
  static const String scheme = 'gxk';

  static const Set<String> webHosts = <String>{'gxkgame.com', 'www.gxkgame.com'};

  static String? toRoutePath(String rawUrl) {
    final String input = rawUrl.trim();
    if (input.isEmpty) return null;

    if (input.startsWith('/')) {
      final Uri? uri = Uri.tryParse(input);
      if (uri == null || uri.hasScheme || uri.hasAuthority) return null;
      return _withQuery(_encodedPath(uri), uri);
    }

    final Uri? uri = Uri.tryParse(input);
    if (uri == null || !uri.hasScheme) return null;
    final String scheme = uri.scheme.toLowerCase();

    if (scheme == RouteLinkNormalizer.scheme) {
      final String host = uri.host;
      final String path = _encodedPath(uri);
      final String combined = host.isEmpty ? path : '/$host${path == '/' ? '' : path}';
      return _withQuery(combined, uri);
    }

    if ((scheme == 'http' || scheme == 'https') && webHosts.contains(uri.host.toLowerCase())) {
      return _withQuery(_encodedPath(uri), uri);
    }

    return null;
  }

  static String _encodedPath(Uri uri) {
    if (uri.pathSegments.isEmpty) return '/';
    return '/${uri.pathSegments.map(Uri.encodeComponent).join('/')}';
  }

  static String _withQuery(String path, Uri uri) {
    final String query = uri.query;
    return query.isEmpty ? path : '$path?$query';
  }
}
