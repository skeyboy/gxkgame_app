import 'package:dio/dio.dart';
import 'package:gxk_network/src/dto/auth_dto.dart';
import 'package:gxk_network/src/dto/interaction_dto.dart';
import 'package:retrofit/retrofit.dart';

part 'interaction_api.g.dart';

/// User interaction endpoints: notes, favorites, download logs, link fetching
/// and profile management. Field-encrypted responses are decrypted by
/// `FieldDecryptInterceptor` before deserialisation.
@RestApi()
abstract class InteractionApi {
  factory InteractionApi(Dio dio, {String? baseUrl}) = _InteractionApi;

  /// `POST /game/saveNote`.
  @POST('/game/saveNote')
  Future<ApiAckDto> saveNote(@Body() SaveNoteRequestDto body);

  /// `POST /game/updateNote`.
  @POST('/game/updateNote')
  Future<ApiAckDto> updateNote(@Body() UpdateNoteRequestDto body);

  /// `POST /game/userfav`.
  @POST('/game/userfav')
  Future<ApiAckDto> userFav(@Body() UserFavRequestDto body);

  /// `GET /game/favList`.
  @GET('/game/favList')
  Future<FavoriteListEnvelopeDto> fetchFavList({
    @Query('page') int? page,
    @Query('pageSize') int? pageSize,
  });

  /// `POST /game/saveDownloadLog`.
  @POST('/game/saveDownloadLog')
  Future<ApiAckDto> saveDownloadLog(@Body() SaveDownloadLogRequestDto body);

  /// `GET /game/fetchUrl` — authenticated direct-link exchange.
  @GET('/game/fetchUrl')
  Future<FetchLinkEnvelopeDto> fetchUrl({
    @Query('url') required String url,
    @Query('articleId') String? articleId,
    @Query('type') int? type,
  });

  /// `GET /Game/fetchPanLink` — authenticated pan-link resolution.
  @GET('/Game/fetchPanLink')
  Future<FetchLinkEnvelopeDto> fetchPanLink({
    @Query('url') required String url,
    @Query('articleId') String? articleId,
  });

  /// `GET /Game/game-purchased`.
  @GET('/Game/game-purchased')
  Future<GamePurchasedEnvelopeDto> isGamePurchased({
    @Query('articleId') required String articleId,
  });

  /// `GET /auth/userInfo` — `id` is required by the server.
  @GET('/auth/userInfo')
  Future<UserInfoEnvelopeDto> fetchUserInfo(@Query('id') String id);

  /// `POST /auth/saveUser` — profile / password updates.
  @POST('/auth/saveUser')
  Future<ApiAckDto> saveUser(@Body() SaveUserRequestDto body);
}
