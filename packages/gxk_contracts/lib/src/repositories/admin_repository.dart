import '../models/admin_models.dart';
import '../models/catalog_models.dart';
import '../models/game_models.dart';

/// Desktop-only administration contract.
abstract interface class AdminRepository {
  Future<GameListResult> fetchGames(GameListQuery query);

  Future<GameListResult> fetchDrafts(GameListQuery query);

  Future<GameListResult> fetchRecycleBin(GameListQuery query);

  Future<void> publishDraft(String articleId);

  Future<void> publishAllDrafts();

  Future<void> restoreDeleted(String articleId);

  Future<void> permanentlyDelete(String articleId);

  Future<void> saveGame(Map<String, dynamic> payload);

  Future<void> syncGame(String articleId);

  Future<AdminStatistics> fetchStatistics({int days = 7});

  Future<List<AdminUser>> fetchUsers({String? keyword});

  Future<List<AdminDevice>> fetchDevices();

  Future<List<AdminOrder>> fetchOrders({String? type});

  Future<List<AdminActivationCode>> fetchActivationCodes({String? keyword});

  Future<List<AdminActivationCode>> generateCodes({
    required int days,
    required int count,
  });

  Future<List<AdminNote>> fetchNotesForAudit({String? keyword});

  Future<void> setNoteVisible(String noteId, bool visible);

  Future<List<GameTopic>> fetchTopics();

  Future<void> saveTopic({
    required String topicKey,
    required String topicName,
    required int sort,
  });

  Future<void> deleteTopic(String topicKey);

  Future<void> addTopicArticle(String topicKey, String articleId);

  Future<void> removeTopicArticle(String topicKey, String articleId);

  Future<PatchResult> runPatch(String source);

  Future<void> clearPatchCache();
}
