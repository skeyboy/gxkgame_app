import 'package:gxk_contracts/gxk_contracts.dart';
import 'package:gxk_core/gxk_core.dart';
import './admin_mapper.dart';
import './admin_remote_source.dart';
import 'package:gxk_network/gxk_network.dart';
import 'package:injectable/injectable.dart';

/// [AdminRepository] backed by `AdminApi`, `ActivityApi`, `PayApi`,
/// `InteractionApi` and `GameApi` via [AdminRemoteSource].
///
/// Every call goes through `guardGxkApi` and maps non-zero response codes to
/// canonical [AppFailure] values (401 -> unauthorized, 403 -> permission
/// denied). Read endpoints degrade to empty results on failure so desktop
/// tables stay responsive; write endpoints surface normalized failures.
@Singleton(as: AdminRepository)
class AdminRepositoryImpl implements AdminRepository {
  AdminRepositoryImpl(this._source);

  final AdminRemoteSource _source;

  @override
  Future<GameListResult> fetchGames(GameListQuery query) async {
    final GameListQuery q = query.normalized();
    try {
      final GameListEnvelopeDto dto = await guardGxkApi(
        () => _source.fetchGameList(
          page: q.page,
          pageSize: q.pageSize,
          keyword: adminText(q.keyword),
          cateId: adminText(q.categoryId),
          type: q.type,
        ),
      );
      if (dto.code != 0) throw mapAdminFailure(dto.code, dto.message, '获取游戏列表失败');
      return mapAdminGameList(dto, page: q.page, pageSize: q.pageSize);
    } on AppFailure {
      return GameListResult(page: q.page, pageSize: q.pageSize);
    }
  }

  @override
  Future<GameListResult> fetchDrafts(GameListQuery query) async {
    final GameListQuery q = query.normalized();
    try {
      final GameListEnvelopeDto dto = await guardGxkApi(
        () => _source.fetchDraftList(
          page: q.page,
          pageSize: q.pageSize,
          keyword: adminText(q.keyword),
          cateId: adminText(q.categoryId),
          type: q.type,
        ),
      );
      if (dto.code != 0) throw mapAdminFailure(dto.code, dto.message, '获取预发布列表失败');
      return mapAdminGameList(dto, page: q.page, pageSize: q.pageSize);
    } on AppFailure {
      return GameListResult(page: q.page, pageSize: q.pageSize);
    }
  }

  @override
  Future<GameListResult> fetchRecycleBin(GameListQuery query) async {
    final GameListQuery q = query.normalized();
    try {
      final GameListEnvelopeDto dto = await guardGxkApi(
        () => _source.fetchDeletedList(
          page: q.page,
          pageSize: q.pageSize,
          keyword: adminText(q.keyword),
          cateId: adminText(q.categoryId),
        ),
      );
      if (dto.code != 0) throw mapAdminFailure(dto.code, dto.message, '获取回收站失败');
      return mapAdminGameList(dto, page: q.page, pageSize: q.pageSize);
    } on AppFailure {
      return GameListResult(page: q.page, pageSize: q.pageSize);
    }
  }

  @override
  Future<void> publishDraft(String articleId) async {
    final String id = articleId.trim();
    if (id.isEmpty) throw AppFailure.business(-1, '文章 ID 不能为空');
    final AdminPatchEnvelopeDto dto = await guardGxkApi(
      () => _source.saveDeleted(<String, dynamic>{'articleId': id, 'type': 'draft'}),
    );
    if (dto.code != 0) throw mapAdminFailure(dto.code, dto.message, '发布失败');
  }

  @override
  Future<void> publishAllDrafts() async {
    final List<String> ids = <String>[];
    for (int page = 1; page <= 10; page++) {
      final GameListResult result = await fetchDrafts(
        GameListQuery(page: page, pageSize: GameListQuery.maxPageSize),
      );
      ids.addAll(result.items.map((GameSummary e) => e.articleId));
      if (!result.hasMore) break;
    }
    if (ids.isEmpty) return;
    int success = 0;
    AppFailure? lastFailure;
    for (final String id in ids) {
      try {
        await publishDraft(id);
        success++;
      } on AppFailure catch (e) {
        lastFailure = e;
        if (e.isUnauthorized || e.code == 403) rethrow;
      }
    }
    if (success == 0 && lastFailure != null) throw lastFailure;
  }

  @override
  Future<void> restoreDeleted(String articleId) async {
    final String id = articleId.trim();
    if (id.isEmpty) throw AppFailure.business(-1, '文章 ID 不能为空');
    final AdminPatchEnvelopeDto dto = await guardGxkApi(
      () => _source.saveDeleted(<String, dynamic>{'articleId': id, 'type': 'deleted'}),
    );
    if (dto.code != 0) throw mapAdminFailure(dto.code, dto.message, '恢复失败');
  }

  @override
  Future<void> permanentlyDelete(String articleId) async {
    final String id = articleId.trim();
    if (id.isEmpty) throw AppFailure.business(-1, '文章 ID 不能为空');
    final ApiAckDto dto = await guardGxkApi(
      () => _source.deleteDeleted(<String, dynamic>{'articleId': id}),
    );
    if (dto.code != 0) throw mapAdminFailure(dto.code, dto.message, '彻底删除失败');
  }

  @override
  Future<void> saveGame(Map<String, dynamic> payload) async {
    final ApiAckDto dto = await guardGxkApi(() => _source.saveGame(payload));
    if (dto.code != 0) throw mapAdminFailure(dto.code, dto.message, '保存文章失败');
  }

  @override
  Future<void> syncGame(String articleId) async {
    final String id = articleId.trim();
    if (id.isEmpty) throw AppFailure.business(-1, '文章 ID 不能为空');
    final ApiAckDto dto = await guardGxkApi(
      () => _source.syncToNew(<String, dynamic>{'articleId': id}),
    );
    if (dto.code != 0) throw mapAdminFailure(dto.code, dto.message, '同步失败');
  }

  @override
  Future<AdminStatistics> fetchStatistics({int days = 7}) async {
    final int safeDays = days < 1 ? 7 : days;
    try {
      final ActivityStatisticsEnvelopeDto dto = await guardGxkApi(
        () => _source.fetchStatistics(days: safeDays),
      );
      if (dto.code != 0) throw mapAdminFailure(dto.code, dto.message, '获取统计失败');
      return mapAdminStatistics(dto.data);
    } on AppFailure {
      return const AdminStatistics();
    }
  }

  @override
  Future<List<AdminUser>> fetchUsers({String? keyword}) async {
    try {
      final ActivityUsersEnvelopeDto dto = await guardGxkApi(
        () => _source.fetchUsers(keyword: adminText(keyword)),
      );
      if (dto.code != 0) throw mapAdminFailure(dto.code, dto.message, '获取用户列表失败');
      return dto.data.map(mapAdminUser).toList(growable: false);
    } on AppFailure {
      return const <AdminUser>[];
    }
  }

  @override
  Future<List<AdminDevice>> fetchDevices() async {
    try {
      final AdminPatchEnvelopeDto dto = await guardGxkApi(
        () => _source.adminAction('devices', 'list', <String, dynamic>{}),
      );
      if (dto.code != 0) throw mapAdminFailure(dto.code, dto.message, '获取设备列表失败');
      return adminParseDtoList<AdminDeviceDto>(
        dto.data?.data,
        AdminDeviceDto.fromJson,
      ).map(mapAdminDevice).toList(growable: false);
    } on AppFailure {
      return const <AdminDevice>[];
    }
  }

  @override
  Future<List<AdminOrder>> fetchOrders({String? type}) async {
    try {
      final PaidListEnvelopeDto dto = await guardGxkApi(
        () => _source.fetchPaidList(orderType: adminText(type)),
      );
      if (dto.code != 0) throw mapAdminFailure(dto.code, dto.message, '获取订单列表失败');
      return dto.data.map(mapAdminOrder).toList(growable: false);
    } on AppFailure {
      return const <AdminOrder>[];
    }
  }

  @override
  Future<List<AdminActivationCode>> fetchActivationCodes({String? keyword}) async {
    try {
      final ActivationCodeEnvelopeDto dto = await guardGxkApi(
        () => _source.fetchActivationCodes(keyword: adminText(keyword)),
      );
      if (dto.code != 0) throw mapAdminFailure(dto.code, dto.message, '获取激活码失败');
      return dto.data.map(mapAdminActivationCode).toList(growable: false);
    } on AppFailure {
      return const <AdminActivationCode>[];
    }
  }

  @override
  Future<List<AdminActivationCode>> generateCodes({required int days, required int count}) async {
    if (days <= 0 || count < 1 || count > 10000) {
      throw AppFailure.business(-1, '生成参数无效：天数需大于 0，数量需为 1–10000');
    }
    final ActivationCodeEnvelopeDto dto = await guardGxkApi(
      () => _source.generateCodes(GenerateCodesRequestDto(days: days, count: count)),
    );
    if (dto.code != 0) throw mapAdminFailure(dto.code, dto.message, '生成激活码失败');
    return dto.data.map(mapAdminActivationCode).toList(growable: false);
  }

  @override
  Future<List<AdminNote>> fetchNotesForAudit({String? keyword}) async {
    try {
      final AdminNoteListEnvelopeDto dto = await guardGxkApi(
        () => _source.fetchNotesForAudit(keyword: adminText(keyword)),
      );
      if (dto.code != 0) throw mapAdminFailure(dto.code, dto.message, '获取待审核留言失败');
      return dto.data.map(mapAdminNote).toList(growable: false);
    } on AppFailure {
      return const <AdminNote>[];
    }
  }

  @override
  Future<void> setNoteVisible(String noteId, bool visible) async {
    final String id = noteId.trim();
    if (id.isEmpty) throw AppFailure.business(-1, '留言 ID 不能为空');
    final ApiAckDto dto = await guardGxkApi(
      () => _source.updateNote(UpdateNoteRequestDto(noteId: id, visible: visible)),
    );
    if (dto.code != 0) throw mapAdminFailure(dto.code, dto.message, '更新留言状态失败');
  }

  @override
  Future<List<GameTopic>> fetchTopics() async {
    try {
      final GameTopicListEnvelopeDto dto = await guardGxkApi(_source.fetchTopics);
      if (dto.code != 0) throw mapAdminFailure(dto.code, dto.message, '获取专题列表失败');
      return dto.data.map(mapAdminGameTopic).toList(growable: false);
    } on AppFailure {
      return const <GameTopic>[];
    }
  }

  @override
  Future<void> saveTopic({
    required String topicKey,
    required String topicName,
    required int sort,
  }) async {
    if (adminText(topicKey) == null || adminText(topicName) == null) {
      throw AppFailure.business(-1, '专题标识与名称不能为空');
    }
    final ApiAckDto dto = await guardGxkApi(
      () => _source.saveTopic(
        AdminTopicRequestDto(topicKey: topicKey.trim(), topicName: topicName.trim(), sort: sort),
      ),
    );
    if (dto.code != 0) throw mapAdminFailure(dto.code, dto.message, '保存专题失败');
  }

  @override
  Future<void> deleteTopic(String topicKey) async {
    if (adminText(topicKey) == null) throw AppFailure.business(-1, '专题标识不能为空');
    final ApiAckDto dto = await guardGxkApi(
      () => _source.deleteTopic(AdminTopicRequestDto(topicKey: topicKey.trim())),
    );
    if (dto.code != 0) throw mapAdminFailure(dto.code, dto.message, '删除专题失败');
  }

  @override
  Future<void> addTopicArticle(String topicKey, String articleId) async {
    if (adminText(topicKey) == null || adminText(articleId) == null) {
      throw AppFailure.business(-1, '专题标识与文章 ID 不能为空');
    }
    final ApiAckDto dto = await guardGxkApi(
      () => _source.addTopicArticle(
        AdminTopicRequestDto(topicKey: topicKey.trim(), articleId: articleId.trim()),
      ),
    );
    if (dto.code != 0) throw mapAdminFailure(dto.code, dto.message, '加入专题失败');
  }

  @override
  Future<void> removeTopicArticle(String topicKey, String articleId) async {
    if (adminText(topicKey) == null || adminText(articleId) == null) {
      throw AppFailure.business(-1, '专题标识与文章 ID 不能为空');
    }
    final ApiAckDto dto = await guardGxkApi(
      () => _source.removeTopicArticle(
        AdminTopicRequestDto(topicKey: topicKey.trim(), articleId: articleId.trim()),
      ),
    );
    if (dto.code != 0) throw mapAdminFailure(dto.code, dto.message, '移出专题失败');
  }

  @override
  Future<PatchResult> runPatch(String source) async {
    final String key = adminText(source) ?? '';
    if (key.isEmpty) throw AppFailure.business(-1, '请选择数据源');
    final AdminPatchEnvelopeDto dto = await guardGxkApi(
      () => switch (key) {
        'xdgame-port' => _source.updateSwitchData(<String, dynamic>{'source': key}),
        'xdgame' || 'shark' => _source.updateData(<String, dynamic>{'source': key}),
        _ => _source.adminAction('patch', key, <String, dynamic>{}),
      },
    );
    if (dto.code != 0) throw mapAdminFailure(dto.code, dto.message, '数据源采集失败');
    return mapAdminPatch(dto, fallback: '采集完成');
  }

  @override
  Future<void> clearPatchCache() async {
    final AdminPatchEnvelopeDto dto = await guardGxkApi(
      () => _source.adminAction('patch', 'clear-cache', <String, dynamic>{}),
    );
    if (dto.code != 0) throw mapAdminFailure(dto.code, dto.message, '清除缓存失败');
  }
}
