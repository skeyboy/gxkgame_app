import './admin_mapper.dart';
import 'package:gxk_network/gxk_network.dart';
import 'package:injectable/injectable.dart';

/// Thin, testable façade over the Retrofit APIs used by the admin console.
///
/// Keeping all network calls behind one interface lets [AdminRepositoryImpl]
/// focus on `guardGxkApi`, [AppFailure] mapping and DTO -> domain conversion.
abstract interface class AdminRemoteSource {
  Future<GameListEnvelopeDto> fetchGameList({
    required int page,
    required int pageSize,
    String? keyword,
    String? cateId,
    int? type,
  });

  Future<GameListEnvelopeDto> fetchDraftList({
    int? page,
    int? pageSize,
    String? keyword,
    String? cateId,
    int? type,
  });

  Future<GameListEnvelopeDto> fetchDeletedList({
    int? page,
    int? pageSize,
    String? keyword,
    String? cateId,
  });

  Future<ApiAckDto> saveGame(Map<String, dynamic> body);

  Future<ApiAckDto> syncToNew(Map<String, dynamic> body);

  Future<ApiAckDto> deleteDeleted(Map<String, dynamic> body);

  Future<AdminPatchEnvelopeDto> saveDeleted(Map<String, dynamic> body);

  Future<AdminPatchEnvelopeDto> updateData(Map<String, dynamic> body);

  Future<AdminPatchEnvelopeDto> updateSwitchData(Map<String, dynamic> body);

  Future<AdminPatchEnvelopeDto> adminAction(String id, String type, Map<String, dynamic> body);

  Future<GameTopicListEnvelopeDto> fetchTopics();

  Future<ApiAckDto> saveTopic(AdminTopicRequestDto body);

  Future<ApiAckDto> deleteTopic(AdminTopicRequestDto body);

  Future<ApiAckDto> addTopicArticle(AdminTopicRequestDto body);

  Future<ApiAckDto> removeTopicArticle(AdminTopicRequestDto body);

  Future<ActivityStatisticsEnvelopeDto> fetchStatistics({int? days});

  Future<ActivityUsersEnvelopeDto> fetchUsers({String? keyword, int? page, int? pageSize});

  Future<ActivationCodeEnvelopeDto> fetchActivationCodes({String? keyword});

  Future<ActivationCodeEnvelopeDto> generateCodes(GenerateCodesRequestDto body);

  Future<PaidListEnvelopeDto> fetchPaidList({String? orderType, int? page});

  Future<AdminNoteListEnvelopeDto> fetchNotesForAudit({String? keyword});

  Future<ApiAckDto> updateNote(UpdateNoteRequestDto body);

  Future<FavoriteListEnvelopeDto> fetchFavList({int? page, int? pageSize});

  Future<FetchLinkEnvelopeDto> fetchPanLink({required String url, String? articleId});

  Future<GameDetailEnvelopeDto> fetchGameDetailPlain(String articleId);
}

/// Retrofit-backed [AdminRemoteSource].
@Singleton(as: AdminRemoteSource)
class AdminRemoteSourceImpl implements AdminRemoteSource {
  AdminRemoteSourceImpl(
    this._adminApi,
    this._activityApi,
    this._payApi,
    this._interactionApi,
    this._gameApi,
  );

  final AdminApi _adminApi;
  final ActivityApi _activityApi;
  final PayApi _payApi;
  final InteractionApi _interactionApi;
  final GameApi _gameApi;

  @override
  Future<GameListEnvelopeDto> fetchGameList({
    required int page,
    required int pageSize,
    String? keyword,
    String? cateId,
    int? type,
  }) => _gameApi.fetchGameList(
    page: page,
    pageSize: pageSize,
    keyword: keyword,
    cateId: cateId,
    type: type,
  );

  @override
  Future<GameListEnvelopeDto> fetchDraftList({
    int? page,
    int? pageSize,
    String? keyword,
    String? cateId,
    int? type,
  }) => _adminApi.fetchDraftList(
    page: page,
    pageSize: pageSize,
    keyword: keyword,
    cateId: cateId,
    type: type,
  );

  @override
  Future<GameListEnvelopeDto> fetchDeletedList({
    int? page,
    int? pageSize,
    String? keyword,
    String? cateId,
  }) =>
      _adminApi.fetchDeletedList(page: page, pageSize: pageSize, keyword: keyword, cateId: cateId);

  @override
  Future<ApiAckDto> saveGame(Map<String, dynamic> body) => _adminApi.saveGame(body);

  @override
  Future<ApiAckDto> syncToNew(Map<String, dynamic> body) => _adminApi.syncToNew(body);

  @override
  Future<ApiAckDto> deleteDeleted(Map<String, dynamic> body) => _adminApi.deleteDeleted(body);

  @override
  Future<AdminPatchEnvelopeDto> saveDeleted(Map<String, dynamic> body) =>
      _adminApi.saveDeleted(body);

  @override
  Future<AdminPatchEnvelopeDto> updateData(Map<String, dynamic> body) => _adminApi.updateData(body);

  @override
  Future<AdminPatchEnvelopeDto> updateSwitchData(Map<String, dynamic> body) =>
      _adminApi.updateSwitchData(body);

  @override
  Future<AdminPatchEnvelopeDto> adminAction(String id, String type, Map<String, dynamic> body) =>
      _adminApi.adminAction(id, type, body);

  @override
  Future<GameTopicListEnvelopeDto> fetchTopics() => _gameApi.fetchTopics();

  @override
  Future<ApiAckDto> saveTopic(AdminTopicRequestDto body) => _adminApi.saveTopic(body);

  @override
  Future<ApiAckDto> deleteTopic(AdminTopicRequestDto body) => _adminApi.deleteTopic(body);

  @override
  Future<ApiAckDto> addTopicArticle(AdminTopicRequestDto body) => _adminApi.addTopicArticle(body);

  @override
  Future<ApiAckDto> removeTopicArticle(AdminTopicRequestDto body) =>
      _adminApi.removeTopicArticle(body);

  @override
  Future<ActivityStatisticsEnvelopeDto> fetchStatistics({int? days}) =>
      _activityApi.fetchStatistics(days: days);

  @override
  Future<ActivityUsersEnvelopeDto> fetchUsers({String? keyword, int? page, int? pageSize}) =>
      _activityApi.fetchUsers(keyword: keyword, page: page, pageSize: pageSize);

  @override
  Future<ActivationCodeEnvelopeDto> fetchActivationCodes({String? keyword}) =>
      _activityApi.fetchActivationCodes(keyword: keyword);

  @override
  Future<ActivationCodeEnvelopeDto> generateCodes(GenerateCodesRequestDto body) =>
      _activityApi.generateCodes(body);

  @override
  Future<PaidListEnvelopeDto> fetchPaidList({String? orderType, int? page}) =>
      _payApi.fetchPaidList(orderType: orderType, page: page);

  @override
  Future<AdminNoteListEnvelopeDto> fetchNotesForAudit({String? keyword}) async {
    final AdminPatchEnvelopeDto envelope = await _adminApi.adminAction(
      'notes',
      'audit-list',
      <String, dynamic>{
        if (keyword != null && keyword.trim().isNotEmpty) 'keyword': keyword.trim(),
      },
    );
    final Object? raw = envelope.data?.data;
    final List<AdminNoteDto> notes = adminParseDtoList<AdminNoteDto>(raw, AdminNoteDto.fromJson);
    return AdminNoteListEnvelopeDto(code: envelope.code, message: envelope.message, data: notes);
  }

  @override
  Future<ApiAckDto> updateNote(UpdateNoteRequestDto body) => _interactionApi.updateNote(body);

  @override
  Future<FavoriteListEnvelopeDto> fetchFavList({int? page, int? pageSize}) =>
      _interactionApi.fetchFavList(page: page, pageSize: pageSize);

  @override
  Future<FetchLinkEnvelopeDto> fetchPanLink({required String url, String? articleId}) =>
      _interactionApi.fetchPanLink(url: url, articleId: articleId);

  @override
  Future<GameDetailEnvelopeDto> fetchGameDetailPlain(String articleId) =>
      _gameApi.fetchGameDetailPlain(id: articleId);
}
