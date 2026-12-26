import '../models/catalog_models.dart';
import '../models/game_models.dart';

/// Discovery domain contract — topics, recommendations, music links and FAQs.
abstract interface class DiscoveryRepository {
  /// `GET /Game/topicList`.
  Future<List<GameTopic>> fetchTopics();

  /// `GET /Game/topicArticleList`.
  Future<List<GameSummary>> fetchTopicArticles(
    String topicKey, {
    int page = 1,
    int pageSize = 20,
  });

  /// `GET /Game/recommend`.
  Future<GameListResult> fetchRecommend(
    RecommendQuery query, {
    int page = 1,
    int pageSize = 20,
  });

  /// Music navigation sites (static/remote asset).
  Future<List<MusicSite>> fetchMusicSites();

  /// Frequently asked questions.
  Future<List<FaqItem>> fetchFaqs();

  /// Home / discovery banners.
  Future<List<BannerItem>> fetchBanners();
}
