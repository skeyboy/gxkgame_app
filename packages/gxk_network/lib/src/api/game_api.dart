import 'package:dio/dio.dart';
import 'package:gxk_network/src/dto/game_detail_dto.dart';
import 'package:gxk_network/src/dto/game_list_dto.dart';
import 'package:gxk_network/src/dto/game_note_dto.dart';
import 'package:gxk_network/src/dto/game_stats_dto.dart';
import 'package:gxk_network/src/dto/game_topic_dto.dart';
import 'package:gxk_network/src/dto/today_count_dto.dart';
import 'package:retrofit/retrofit.dart';

part 'game_api.g.dart';

/// Read-only game endpoints of gxkgame.com.
///
/// Responses are field-encrypted on the wire; `FieldDecryptInterceptor` turns
/// them into plaintext before Retrofit deserialises the DTOs.
@RestApi()
abstract class GameApi {
  factory GameApi(Dio dio, {String? baseUrl}) = _GameApi;

  /// `GET /game/list` — server clamps `pageSize` to 20.
  @GET('/game/list')
  Future<GameListEnvelopeDto> fetchGameList({
    @Query('page') required int page,
    @Query('pageSize') required int pageSize,
    @Query('keyword') String? keyword,
    @Query('cateId') String? cateId,
    @Query('type') int? type,
  });

  /// `GET /game/{articleId}?userId=&type=` — field-encrypted detail route.
  @GET('/game/{articleId}')
  Future<GameDetailEnvelopeDto> fetchGameDetail(
    @Path('articleId') String articleId, {
    @Query('userId') required String userId,
    @Query('type') required int type,
  });

  /// `GET /game/getDetailById?id=` — plaintext detail route.
  @GET('/game/getDetailById')
  Future<GameDetailEnvelopeDto> fetchGameDetailPlain({@Query('id') required String id});

  /// `GET /game/sta` — today / yesterday / last-month download ranks.
  @GET('/game/sta')
  Future<GameStatsEnvelopeDto> fetchStats();

  /// `GET /game/todayCount` — today's counters.
  @GET('/game/todayCount')
  Future<TodayCountEnvelopeDto> fetchTodayCount();

  /// `GET /game/noteList` — guest notes.
  @GET('/game/noteList')
  Future<GameNoteEnvelopeDto> fetchNotes({
    @Query('page') required int page,
    @Query('pageSize') required int pageSize,
    @Query('type') int? type,
    @Query('visible') String? visible,
  });

  /// `GET /Game/topicList` — curated topics (plaintext).
  @GET('/Game/topicList')
  Future<GameTopicListEnvelopeDto> fetchTopics();
}
