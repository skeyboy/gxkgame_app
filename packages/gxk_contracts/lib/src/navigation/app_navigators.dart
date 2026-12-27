/// Cross-module navigation contracts.
///
/// Each feature module implements the navigator it owns using its generated
/// auto_route route classes. Other modules depend on these interfaces only, so
/// there is no compile-time coupling between feature modules.
abstract interface class GameNavigator {
  Future<void> openGameList({String? keyword, String? categoryId});

  Future<void> openGameDetail(String articleId);

  Future<void> openHotRank();

  Future<void> openSearch({String? keyword});
}

abstract interface class AuthNavigator {
  Future<void> openLogin();

  Future<void> openRegister();

  Future<void> openForgotPassword();

  Future<void> openProfile();
}

abstract interface class HomeNavigator {
  Future<void> toHome();

  Future<void> toSearch({String? keyword});

  Future<void> toDetail(String articleId);

  Future<void> toGameBox();

  Future<void> toSupport();
}

abstract interface class DiscoveryNavigator {
  Future<void> openDiscover();

  Future<void> openRank();

  Future<void> openRecommend();

  Future<void> openTopics();

  Future<void> openTopic(String topicKey);

  Future<void> openMusic();

  Future<void> openGame(String articleId);
}

abstract interface class CommunityNavigator {
  Future<void> openCommunity();

  Future<void> openNotes();

  Future<void> openFaq();

  Future<void> openAbout();
}

abstract interface class MembershipNavigator {
  Future<void> openMe();

  Future<void> openCheckin();

  Future<void> openLottery();

  Future<void> openLimitedLottery();

  Future<void> openActivate();

  Future<void> openSupport();

  Future<void> openFavorites();

  Future<void> openDownloads();

  Future<void> openOrders();
}

abstract interface class SystemNavigator {
  Future<void> openGameBox();

  Future<void> openAbout();

  Future<void> openSupport();

  Future<void> openSettings();
}
