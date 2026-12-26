import 'package:gxk_contracts/gxk_contracts.dart';
import 'package:gxk_network/gxk_network.dart';

import '../lib/src/data/admin_remote_source.dart';

/// Configurable [AdminRemoteSource] fake for repository mapping tests.
class FakeAdminRemoteSource implements AdminRemoteSource {
  GameListEnvelopeDto gameList = const GameListEnvelopeDto();
  GameListEnvelopeDto draftList = const GameListEnvelopeDto();
  GameListEnvelopeDto deletedList = const GameListEnvelopeDto();
  ActivityStatisticsEnvelopeDto statistics = const ActivityStatisticsEnvelopeDto();
  ActivityUsersEnvelopeDto users = const ActivityUsersEnvelopeDto();
  PaidListEnvelopeDto paidList = const PaidListEnvelopeDto();
  ActivationCodeEnvelopeDto activationCodes = const ActivationCodeEnvelopeDto();
  AdminNoteListEnvelopeDto notes = const AdminNoteListEnvelopeDto();
  GameTopicListEnvelopeDto topics = const GameTopicListEnvelopeDto();
  ApiAckDto ack = const ApiAckDto();
  AdminPatchEnvelopeDto patch = const AdminPatchEnvelopeDto();
  Object? deviceData;
  Object? downloadData;

  final List<String> calls = <String>[];
  Object? error;

  @override
  Future<GameListEnvelopeDto> fetchGameList({
    required int page,
    required int pageSize,
    String? keyword,
    String? cateId,
    int? type,
  }) async {
    calls.add('fetchGameList:$page:$keyword:$cateId:$type');
    if (error != null) throw error!;
    return gameList;
  }

  @override
  Future<GameListEnvelopeDto> fetchDraftList({
    int? page,
    int? pageSize,
    String? keyword,
    String? cateId,
    int? type,
  }) async {
    calls.add('fetchDraftList:$page:$keyword');
    if (error != null) throw error!;
    return draftList;
  }

  @override
  Future<GameListEnvelopeDto> fetchDeletedList({
    int? page,
    int? pageSize,
    String? keyword,
    String? cateId,
  }) async {
    calls.add('fetchDeletedList:$page:$keyword');
    if (error != null) throw error!;
    return deletedList;
  }

  @override
  Future<ApiAckDto> saveGame(Map<String, dynamic> body) async {
    calls.add('saveGame:${body['articleId'] ?? ''}');
    if (error != null) throw error!;
    return ack;
  }

  @override
  Future<ApiAckDto> syncToNew(Map<String, dynamic> body) async {
    calls.add('syncToNew:${body['articleId']}');
    if (error != null) throw error!;
    return ack;
  }

  @override
  Future<ApiAckDto> deleteDeleted(Map<String, dynamic> body) async {
    calls.add('deleteDeleted:${body['articleId']}');
    if (error != null) throw error!;
    return ack;
  }

  @override
  Future<AdminPatchEnvelopeDto> saveDeleted(Map<String, dynamic> body) async {
    calls.add('saveDeleted:${body['articleId']}:${body['type']}');
    if (error != null) throw error!;
    return patch;
  }

  @override
  Future<AdminPatchEnvelopeDto> updateData(Map<String, dynamic> body) async {
    calls.add('updateData:${body['source']}');
    if (error != null) throw error!;
    return patch;
  }

  @override
  Future<AdminPatchEnvelopeDto> updateSwitchData(Map<String, dynamic> body) async {
    calls.add('updateSwitchData:${body['source']}');
    if (error != null) throw error!;
    return patch;
  }

  @override
  Future<AdminPatchEnvelopeDto> adminAction(
    String id,
    String type,
    Map<String, dynamic> body,
  ) async {
    calls.add('adminAction:$id:$type');
    if (error != null) throw error!;
    return AdminPatchEnvelopeDto(
      code: patch.code,
      message: patch.message,
      data: AdminPatchResultDto(
        success: patch.resolvedSuccess,
        failed: patch.resolvedFailed,
        message: patch.resolvedMessage,
        data: id == 'devices'
            ? deviceData
            : id == 'downList'
            ? downloadData
            : null,
      ),
    );
  }

  @override
  Future<GameTopicListEnvelopeDto> fetchTopics() async {
    calls.add('fetchTopics');
    if (error != null) throw error!;
    return topics;
  }

  @override
  Future<ApiAckDto> saveTopic(AdminTopicRequestDto body) async {
    calls.add('saveTopic:${body.topicKey}:${body.sort}');
    if (error != null) throw error!;
    return ack;
  }

  @override
  Future<ApiAckDto> deleteTopic(AdminTopicRequestDto body) async {
    calls.add('deleteTopic:${body.topicKey}');
    if (error != null) throw error!;
    return ack;
  }

  @override
  Future<ApiAckDto> addTopicArticle(AdminTopicRequestDto body) async {
    calls.add('addTopicArticle:${body.topicKey}:${body.articleId}');
    if (error != null) throw error!;
    return ack;
  }

  @override
  Future<ApiAckDto> removeTopicArticle(AdminTopicRequestDto body) async {
    calls.add('removeTopicArticle:${body.topicKey}:${body.articleId}');
    if (error != null) throw error!;
    return ack;
  }

  @override
  Future<ActivityStatisticsEnvelopeDto> fetchStatistics({int? days}) async {
    calls.add('fetchStatistics:$days');
    if (error != null) throw error!;
    return statistics;
  }

  @override
  Future<ActivityUsersEnvelopeDto> fetchUsers({String? keyword, int? page, int? pageSize}) async {
    calls.add('fetchUsers:$keyword');
    if (error != null) throw error!;
    return users;
  }

  @override
  Future<ActivationCodeEnvelopeDto> fetchActivationCodes({String? keyword}) async {
    calls.add('fetchActivationCodes:$keyword');
    if (error != null) throw error!;
    return activationCodes;
  }

  @override
  Future<ActivationCodeEnvelopeDto> generateCodes(GenerateCodesRequestDto body) async {
    calls.add('generateCodes:${body.days}:${body.count}');
    if (error != null) throw error!;
    return activationCodes;
  }

  @override
  Future<PaidListEnvelopeDto> fetchPaidList({String? orderType, int? page}) async {
    calls.add('fetchPaidList:$orderType');
    if (error != null) throw error!;
    return paidList;
  }

  @override
  Future<AdminNoteListEnvelopeDto> fetchNotesForAudit({String? keyword}) async {
    calls.add('fetchNotesForAudit:$keyword');
    if (error != null) throw error!;
    return notes;
  }

  @override
  Future<ApiAckDto> updateNote(UpdateNoteRequestDto body) async {
    calls.add('updateNote:${body.noteId}:${body.visible}');
    if (error != null) throw error!;
    return ack;
  }

  @override
  Future<FavoriteListEnvelopeDto> fetchFavList({int? page, int? pageSize}) async =>
      const FavoriteListEnvelopeDto();

  @override
  Future<FetchLinkEnvelopeDto> fetchPanLink({required String url, String? articleId}) async =>
      FetchLinkEnvelopeDto(data: url);

  @override
  Future<GameDetailEnvelopeDto> fetchGameDetailPlain(String articleId) async =>
      const GameDetailEnvelopeDto();
}

/// Configurable [AdminRepository] fake for page and provider tests.
class FakeAdminRepository implements AdminRepository {
  GameListResult games = const GameListResult();
  GameListResult drafts = const GameListResult();
  GameListResult recycle = const GameListResult();
  AdminStatistics statistics = const AdminStatistics();
  List<AdminUser> users = const <AdminUser>[];
  List<AdminDevice> devices = const <AdminDevice>[];
  List<AdminOrder> orders = const <AdminOrder>[];
  List<AdminActivationCode> codes = const <AdminActivationCode>[];
  List<AdminNote> notes = const <AdminNote>[];
  List<GameTopic> topics = const <GameTopic>[];
  PatchResult patch = const PatchResult();

  final List<String> calls = <String>[];

  @override
  Future<GameListResult> fetchGames(GameListQuery query) async {
    calls.add('fetchGames:${query.keyword}');
    return games;
  }

  @override
  Future<GameListResult> fetchDrafts(GameListQuery query) async {
    calls.add('fetchDrafts');
    return drafts;
  }

  @override
  Future<GameListResult> fetchRecycleBin(GameListQuery query) async {
    calls.add('fetchRecycleBin');
    return recycle;
  }

  @override
  Future<void> publishDraft(String articleId) async {
    calls.add('publishDraft:$articleId');
  }

  @override
  Future<void> publishAllDrafts() async {
    calls.add('publishAllDrafts');
  }

  @override
  Future<void> restoreDeleted(String articleId) async {
    calls.add('restoreDeleted:$articleId');
  }

  @override
  Future<void> permanentlyDelete(String articleId) async {
    calls.add('permanentlyDelete:$articleId');
  }

  @override
  Future<void> saveGame(Map<String, dynamic> payload) async {
    calls.add('saveGame:${payload['title']}');
  }

  @override
  Future<void> syncGame(String articleId) async {
    calls.add('syncGame:$articleId');
  }

  @override
  Future<AdminStatistics> fetchStatistics({int days = 7}) async {
    calls.add('fetchStatistics:$days');
    return statistics;
  }

  @override
  Future<List<AdminUser>> fetchUsers({String? keyword}) async => users;

  @override
  Future<List<AdminDevice>> fetchDevices() async => devices;

  @override
  Future<List<AdminOrder>> fetchOrders({String? type}) async => orders;

  @override
  Future<List<AdminActivationCode>> fetchActivationCodes({String? keyword}) async => codes;

  @override
  Future<List<AdminActivationCode>> generateCodes({required int days, required int count}) async {
    calls.add('generateCodes:$days:$count');
    return codes;
  }

  @override
  Future<List<AdminNote>> fetchNotesForAudit({String? keyword}) async => notes;

  @override
  Future<void> setNoteVisible(String noteId, bool visible) async {
    calls.add('setNoteVisible:$noteId:$visible');
  }

  @override
  Future<List<GameTopic>> fetchTopics() async => topics;

  @override
  Future<void> saveTopic({
    required String topicKey,
    required String topicName,
    required int sort,
  }) async {
    calls.add('saveTopic:$topicKey');
  }

  @override
  Future<void> deleteTopic(String topicKey) async {
    calls.add('deleteTopic:$topicKey');
  }

  @override
  Future<void> addTopicArticle(String topicKey, String articleId) async {
    calls.add('addTopicArticle:$topicKey:$articleId');
  }

  @override
  Future<void> removeTopicArticle(String topicKey, String articleId) async {
    calls.add('removeTopicArticle:$topicKey:$articleId');
  }

  @override
  Future<PatchResult> runPatch(String source) async {
    calls.add('runPatch:$source');
    return patch;
  }

  @override
  Future<void> clearPatchCache() async {
    calls.add('clearPatchCache');
  }
}

/// Minimal [AuthRepository] fake with configurable session.
class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository(this.session);

  AuthSession? session;

  @override
  AuthSession? get currentSession => session;

  @override
  Stream<AuthSession?> watchSession() => Stream<AuthSession?>.value(session);

  @override
  Future<AuthSession> login({required String email, required String password}) =>
      throw UnimplementedError();

  @override
  Future<AuthSession> register({
    required String email,
    required String name,
    required String code,
    required String password,
  }) => throw UnimplementedError();

  @override
  Future<void> sendRegisterCode(String email) => throw UnimplementedError();

  @override
  Future<void> sendResetCode(String email) => throw UnimplementedError();

  @override
  Future<void> resetPassword({
    required String email,
    required String code,
    required String newPassword,
  }) => throw UnimplementedError();

  @override
  Future<void> logout() => throw UnimplementedError();
}

/// Minimal [ProfileRepository] fake with configurable profile or failure.
class FakeProfileRepository implements ProfileRepository {
  FakeProfileRepository({this.profile, this.error});

  final UserProfile? profile;
  final Object? error;

  @override
  Future<UserProfile> fetchProfile() async {
    if (error != null) throw error!;
    return profile ?? const UserProfile(id: '');
  }

  @override
  Future<void> saveProfile({required String name, String? email}) => throw UnimplementedError();

  @override
  Future<void> changePassword({required String oldPassword, required String newPassword}) =>
      throw UnimplementedError();
}

AuthSession sessionOf({required bool isAdmin, String name = 'tester'}) => AuthSession(
  token: 'token',
  user: AuthUser(userId: 'u1', name: name, isAdmin: isAdmin),
);
