/// Cross-module navigation contracts.
///
/// Each feature module implements the navigator it owns (game → [GameNavigator],
/// auth → [AuthNavigator]) using its generated auto_route route classes. Other
/// modules depend on these interfaces only, so there is no compile-time
/// coupling between feature modules.
abstract interface class GameNavigator {
  Future<void> openGameList({String? keyword});

  Future<void> openGameDetail(String articleId);

  Future<void> openHotRank();
}

abstract interface class AuthNavigator {
  Future<void> openLogin();
}
