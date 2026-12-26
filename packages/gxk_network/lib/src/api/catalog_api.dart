import 'package:dio/dio.dart';
import 'package:gxk_network/src/dto/catalog_dto.dart';
import 'package:gxk_network/src/dto/game_topic_dto.dart';
import 'package:retrofit/retrofit.dart';

part 'catalog_api.g.dart';

/// Catalog endpoints: categories, recommendations and topic articles.
@RestApi()
abstract class CatalogApi {
  factory CatalogApi(Dio dio, {String? baseUrl}) = _CatalogApi;

  /// `GET /game/game-types`.
  @GET('/game/game-types')
  Future<CategoryListEnvelopeDto> fetchGameTypes();

  /// `GET /Game/recommend` — filter by selected types and mood.
  @GET('/Game/recommend')
  Future<CatalogListEnvelopeDto> fetchRecommend({
    @Query('types') String? types,
    @Query('mood') String? mood,
    @Query('page') int? page,
    @Query('pageSize') int? pageSize,
  });

  /// `GET /Game/topicArticleList`.
  @GET('/Game/topicArticleList')
  Future<CatalogListEnvelopeDto> fetchTopicArticles({
    @Query('topicKey') required String topicKey,
    @Query('page') int? page,
    @Query('pageSize') int? pageSize,
  });

  /// `GET /Game/articleTopics` — topics an article belongs to.
  @GET('/Game/articleTopics')
  Future<GameTopicListEnvelopeDto> fetchArticleTopics({
    @Query('articleId') required String articleId,
  });
}
