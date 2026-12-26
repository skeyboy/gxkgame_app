/// Canonical route paths shared across modules and deep links.
///
/// Modules register their pages with these paths; other modules navigate by
/// injecting the corresponding navigator contract instead of importing pages.
abstract final class AppRoutePaths {
  // --- Legacy aliases kept for existing module routes & tests ---
  static const String home = '/';
  static const String gameList = '/games';
  static const String gameDetail = '/games/:articleId';
  static const String hotRank = '/games/hot';
  static const String login = '/login';

  // --- Home & catalog ---
  static const String homeAlias = '/home';
  static const String games = gameList;
  static const String search = '/search';

  // --- Discovery ---
  static const String discover = '/discover';
  static const String discoverRank = '/discover/rank';
  static const String discoverRecommend = '/discover/recommend';
  static const String discoverTopics = '/discover/topics';
  static const String discoverTopic = '/discover/topics/:topicKey';
  static const String discoverMusic = '/discover/music';

  // --- Community ---
  static const String community = '/community';
  static const String communityNotes = '/community/notes';
  static const String communityFaq = '/community/faq';
  static const String communityAbout = '/community/about';

  // --- System ---
  static const String systemAbout = '/system/about';
  static const String systemSupport = '/system/support';
  static const String systemGameBox = '/system/game-box';
  static const String settings = '/settings';

  // --- Auth & account ---
  static const String register = '/register';
  static const String forgotPassword = '/forgot-password';
  static const String me = '/me';
  static const String meProfile = '/me/profile';
  static const String meFavorites = '/me/favorites';
  static const String meDownloads = '/me/downloads';
  static const String meOrders = '/me/orders';

  // --- Membership ---
  static const String membershipCheckin = '/membership/checkin';
  static const String membershipLottery = '/membership/lottery';
  static const String membershipLimitedLottery = '/membership/limited-lottery';
  static const String membershipActivate = '/membership/activate';
  static const String membershipSupport = '/membership/support';

  // --- Administration (desktop only) ---
  static const String admin = '/admin';
  static const String adminGames = '/admin/games';
  static const String adminDrafts = '/admin/drafts';
  static const String adminRecycle = '/admin/recycle';
  static const String adminEdit = '/admin/edit';
  static const String adminStatistics = '/admin/statistics';
  static const String adminUsers = '/admin/users';
  static const String adminDevices = '/admin/devices';
  static const String adminOrders = '/admin/orders';
  static const String adminActivation = '/admin/activation';
  static const String adminNoteAudit = '/admin/note-audit';
  static const String adminTopics = '/admin/topics';
  static const String adminPatch = '/admin/patch';

  static String gameDetailOf(String articleId) => '/games/$articleId';

  static String discoverTopicOf(String key) => '/discover/topics/$key';

  static String searchOf(String keyword) => '/search?keyword=${Uri.encodeComponent(keyword)}';

  static String gamesOf({String? keyword, String? categoryId}) {
    final Map<String, String> params = <String, String>{};
    if (keyword != null && keyword.isNotEmpty) params['keyword'] = keyword;
    if (categoryId != null && categoryId.isNotEmpty) params['cateId'] = categoryId;
    if (params.isEmpty) return games;
    final String query = params.entries
        .map((MapEntry<String, String> e) => '${e.key}=${Uri.encodeComponent(e.value)}')
        .join('&');
    return '$games?$query';
  }

  static String adminEditOf(String articleId) => '$adminEdit/$articleId';
}
