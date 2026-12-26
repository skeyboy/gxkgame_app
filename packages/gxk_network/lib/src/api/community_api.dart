import 'package:dio/dio.dart';
import 'package:gxk_network/src/dto/auth_dto.dart';
import 'package:gxk_network/src/dto/community_dto.dart';
import 'package:gxk_network/src/dto/game_note_dto.dart';
import 'package:gxk_network/src/dto/interaction_dto.dart';
import 'package:retrofit/retrofit.dart';

part 'community_api.g.dart';

/// Community feedback ("弹幕意见") and note endpoints.
///
/// NOTE: the feedback barrage paths have NOT been captured yet — `/game/feedback`
/// and `/game/feedback/list` are reasonable placeholders inferred from the Web
/// client strings and must be verified against a live `gxk_api.js` capture
/// (see `docs/03-web-feature-analysis.md` §4 and `docs/04` §5.1).
@RestApi()
abstract class CommunityApi {
  factory CommunityApi(Dio dio, {String? baseUrl}) = _CommunityApi;

  /// Placeholder: submit a feedback / suggestion barrage item.
  @POST('/game/feedback')
  Future<ApiAckDto> submitFeedback(@Body() FeedbackRequestDto body);

  /// Placeholder: fetch feedback / suggestion barrage items.
  @GET('/game/feedback/list')
  Future<FeedbackListEnvelopeDto> fetchFeedbacks({
    @Query('page') int? page,
    @Query('pageSize') int? pageSize,
  });

  /// `GET /game/noteList` — community notes.
  @GET('/game/noteList')
  Future<GameNoteEnvelopeDto> fetchNotes({
    @Query('page') int? page,
    @Query('pageSize') int? pageSize,
    @Query('type') int? type,
    @Query('visible') String? visible,
  });

  /// `POST /game/saveNote` — publish a community note.
  @POST('/game/saveNote')
  Future<ApiAckDto> saveNote(@Body() SaveNoteRequestDto body);
}
