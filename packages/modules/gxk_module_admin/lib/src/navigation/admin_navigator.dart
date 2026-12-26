/// Administration navigator contract implemented by `gxk_module_admin`.
///
/// Kept module-local because the shared `gxk_contracts` package does not yet
/// declare an `AdminNavigator`; if it is promoted to a shared contract later,
/// this interface can be replaced without touching any page.
abstract interface class AdminNavigator {
  Future<void> openAdminHome();

  Future<void> openGames();

  Future<void> openDrafts();

  Future<void> openRecycle();

  Future<void> openArticleEdit({String? articleId});

  Future<void> openPatch();

  Future<void> openStatistics({int days = 7});

  Future<void> openTopics();

  Future<void> openNoteAudit();

  Future<void> openActivationGenerate();

  Future<void> openActivationList();

  Future<void> openOrders();

  Future<void> openUsers();

  Future<void> openDevices();

  Future<void> openFavorites();

  Future<void> openDownloads();

  Future<void> openPerson();
}
