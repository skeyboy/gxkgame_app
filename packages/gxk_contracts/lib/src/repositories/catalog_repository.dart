import '../models/catalog_models.dart';
import '../models/game_models.dart';

/// Catalog / category / recommendation contract.
abstract interface class CatalogRepository {
  /// `GET /game/game-types`.
  Future<List<GameCategory>> fetchCategories();

  /// `GET /Game/recommend` — filter by game types and mood.
  Future<GameListResult> fetchRecommend(
    RecommendQuery query, {
    int page = 1,
    int pageSize = 20,
  });

  /// `GET /Game/topicArticleList`.
  Future<List<GameSummary>> fetchTopicArticles(
    String topicKey, {
    int page = 1,
    int pageSize = 20,
  });
}
