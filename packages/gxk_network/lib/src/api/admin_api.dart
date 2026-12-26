import 'package:dio/dio.dart';
import 'package:gxk_network/src/dto/admin_dto.dart';
import 'package:gxk_network/src/dto/auth_dto.dart';
import 'package:gxk_network/src/dto/game_list_dto.dart';
import 'package:retrofit/retrofit.dart';

part 'admin_api.g.dart';

/// Administration endpoints (desktop-only). Write endpoints may require
/// AES-encrypted password fields via `FieldCipher.encrypt` — see
/// `docs/03-web-feature-analysis.md` §4.
@RestApi()
abstract class AdminApi {
  factory AdminApi(Dio dio, {String? baseUrl}) = _AdminApi;

  /// `POST /game/save` — create or update a game article.
  @POST('/game/save')
  Future<ApiAckDto> saveGame(@Body() Map<String, dynamic> body);

  /// `POST /game/updateData` — batch data source import / patch.
  @POST('/game/updateData')
  Future<AdminPatchEnvelopeDto> updateData(@Body() Map<String, dynamic> body);

  /// `POST /game/updateSwitchData` — batch switch update.
  @POST('/game/updateSwitchData')
  Future<AdminPatchEnvelopeDto> updateSwitchData(
    @Body() Map<String, dynamic> body,
  );

  /// `POST /game/sync-to-new` — sync a game to the new data source.
  @POST('/game/sync-to-new')
  Future<ApiAckDto> syncToNew(@Body() Map<String, dynamic> body);

  /// `GET /game/draft-list` — pre-release drafts.
  @GET('/game/draft-list')
  Future<GameListEnvelopeDto> fetchDraftList({
    @Query('page') int? page,
    @Query('pageSize') int? pageSize,
    @Query('keyword') String? keyword,
    @Query('cateId') String? cateId,
    @Query('type') int? type,
  });

  /// `GET /game/deletedList` — recycle bin.
  @GET('/game/deletedList')
  Future<GameListEnvelopeDto> fetchDeletedList({
    @Query('page') int? page,
    @Query('pageSize') int? pageSize,
    @Query('keyword') String? keyword,
    @Query('cateId') String? cateId,
  });

  /// `POST /game/saveDeleted` — publish a draft or restore a deleted article.
  @POST('/game/saveDeleted')
  Future<AdminPatchEnvelopeDto> saveDeleted(@Body() Map<String, dynamic> body);

  /// `POST /game/deleteDeleted` — permanently delete an article.
  @POST('/game/deleteDeleted')
  Future<ApiAckDto> deleteDeleted(@Body() Map<String, dynamic> body);

  /// `POST /Game/saveTopic`.
  @POST('/Game/saveTopic')
  Future<ApiAckDto> saveTopic(@Body() AdminTopicRequestDto body);

  /// `POST /Game/deleteTopic`.
  @POST('/Game/deleteTopic')
  Future<ApiAckDto> deleteTopic(@Body() AdminTopicRequestDto body);

  /// `POST /Game/addTopicArticle`.
  @POST('/Game/addTopicArticle')
  Future<ApiAckDto> addTopicArticle(@Body() AdminTopicRequestDto body);

  /// `POST /Game/removeTopicArticle`.
  @POST('/Game/removeTopicArticle')
  Future<ApiAckDto> removeTopicArticle(@Body() AdminTopicRequestDto body);

  /// `POST /admin/{id}/{type}` — generic admin action dispatcher.
  @POST('/admin/{id}/{type}')
  Future<AdminPatchEnvelopeDto> adminAction(
    @Path('id') String id,
    @Path('type') String type,
    @Body() Map<String, dynamic> body,
  );
}
