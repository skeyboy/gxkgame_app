import 'package:gxk_contracts/gxk_contracts.dart';
import 'package:gxk_core/gxk_core.dart';
import 'package:gxk_network/gxk_network.dart';

/// Normalises empty strings to `null` for optional query parameters.
String? adminText(String? value) {
  final String? trimmed = value?.trim();
  return (trimmed == null || trimmed.isEmpty) ? null : trimmed;
}

/// Maps an API envelope code / transport error to a canonical [AppFailure].
///
/// HTTP 401 and business code 401 map to [AppFailure.unauthorized]; 403 maps
/// to a business failure with an explicit permission-denied message.
AppFailure mapAdminFailure(int code, String message, String fallback) {
  final String detail = adminText(message) ?? fallback;
  if (code == 401) {
    return AppFailure.unauthorized(adminText(message) ?? '登录已过期，请重新登录');
  }
  if (code == 403) {
    return AppFailure.business(403, adminText(message) ?? '无管理员权限');
  }
  return AppFailure.business(code == 0 ? -1 : code, detail);
}

/// Tolerant list extraction for admin endpoints whose `data` may be a bare
/// list or a paged object (`list` / `items` / `data` / `records`).
List<T> adminParseDtoList<T>(Object? value, T Function(Map<String, dynamic> json) fromJson) {
  final Object? raw = switch (value) {
    final List<dynamic> list => list,
    final Map<String, dynamic> map => map['list'] ?? map['items'] ?? map['data'] ?? map['records'],
    _ => null,
  };
  if (raw is! List) return <T>[];
  return raw.whereType<Map<String, dynamic>>().map(fromJson).toList(growable: false);
}

/// Extracts the first JSON object from a generic `Object?` payload.
Map<String, dynamic>? adminAsMap(Object? value) => switch (value) {
  final Map<String, dynamic> map => map,
  _ => null,
};

/// Converts a `GameListEnvelopeDto` (game list / drafts / recycle bin) into a
/// domain [GameListResult], falling back to the requested pagination.
GameListResult mapAdminGameList(
  GameListEnvelopeDto dto, {
  required int page,
  required int pageSize,
}) {
  final GameListPageDto? data = dto.data;
  if (dto.code != 0 || data == null) return GameListResult(page: page, pageSize: pageSize);
  return GameListResult(
    items: data.list.map(mapAdminGameSummary).toList(growable: false),
    page: data.currentPage < 1 ? page : data.currentPage,
    pageSize: data.pageSize < 1 ? pageSize : data.pageSize,
    totalCount: data.totalCount,
    totalPages: data.totalPages,
  );
}

GameSummary mapAdminGameSummary(GameSummaryDto dto) => GameSummary(
  articleId: dto.articleId,
  title: dto.title,
  categoryName: dto.categoryName ?? '',
  imageUrl: adminText(dto.imglink),
  publishDate: parseGxkDate(dto.publishDate),
  code: adminText(dto.code),
  downLink: adminText(dto.downLink),
  downLinkKQ: adminText(dto.downLinkKQ),
  isAdult: dto.isAdult,
  isTop: dto.isTop,
  articleType: dto.articleType,
);

/// Best-effort bool conversion for fields arriving as bool, int or string.
bool adminParseBool(Object? value) => switch (value) {
  true => true,
  1 => true,
  '1' => true,
  'true' || 'True' || 'TRUE' => true,
  _ => false,
};

/// Best-effort int conversion for numeric fields that may arrive as strings.
int adminParseInt(Object? value) => switch (value) {
  final int n => n,
  final double d => d.toInt(),
  final String s => int.tryParse(s.trim()) ?? 0,
  _ => 0,
};

AdminUser mapAdminUser(ActivityUserDto dto) {
  final DateTime? expire = parseGxkDate(dto.vipExpireDate ?? dto.expTime);
  final bool permanent = adminParseBool(dto.isPermanent);
  final bool vip =
      permanent || adminParseBool(dto.isVip) || (expire != null && expire.isAfter(DateTime.now()));
  return AdminUser(
    id: dto.resolvedId,
    name: adminText(dto.name) ?? '',
    email: adminText(dto.email) ?? '',
    isVip: vip,
    isPermanent: permanent,
    isAdmin: adminParseBool(dto.isAdmin),
    vipExpireDate: expire,
  );
}

AdminDevice mapAdminDevice(AdminDeviceDto dto) => AdminDevice(
  deviceId: dto.deviceId,
  clientVersion: dto.clientVersion,
  online: dto.isOnline,
  lastHeartbeat: parseGxkDate(dto.lastHeartbeat),
);

AdminOrder mapAdminOrder(PaymentOrderDto dto) => AdminOrder(
  orderId: dto.resolvedOrderId,
  type: adminText(dto.type ?? dto.orderType) ?? '',
  articleTitle: adminText(dto.articleTitle) ?? '',
  amount: dto.resolvedAmount,
  status: adminText(dto.status) ?? '',
  paidAt: parseGxkDate(dto.paidAt ?? dto.createdAt),
);

AdminActivationCode mapAdminActivationCode(ActivationCodeDto dto) => AdminActivationCode(
  code: dto.code,
  days: dto.days,
  used: dto.isUsed,
  usedBy: adminText(dto.usedBy),
  usedAt: parseGxkDate(dto.usedAt),
);

AdminStatistics mapAdminStatistics(ActivityStatisticsDto? dto) => AdminStatistics(
  checkinUsers: adminParseInt(dto?.checkinUsers),
  lotteryCount: adminParseInt(dto?.lotteryCount),
  registerUsers: adminParseInt(dto?.registerUsers),
  downloadCount: adminParseInt(dto?.downloadCount),
  dailyCheckins: dto?.dailyCheckins ?? const <int>[],
  dailyDownloads: dto?.dailyDownloads ?? const <int>[],
);

AdminNote mapAdminNote(AdminNoteDto dto) => AdminNote(
  noteId: dto.noteId,
  content: dto.content,
  visible: dto.isVisible,
  type: dto.type,
  createTime: parseGxkDate(dto.createTime),
);

GameTopic mapAdminGameTopic(GameTopicDto dto) => GameTopic(
  topicKey: dto.topicKey,
  topicName: dto.topicName,
  sort: dto.sort,
  articleCount: dto.articleCount,
);

GameTopic mapAdminTopicDto(AdminTopicDto dto) => GameTopic(
  topicKey: dto.topicKey,
  topicName: dto.topicName,
  sort: dto.sort,
  articleCount: dto.articleCount,
);

PatchResult mapAdminPatch(AdminPatchEnvelopeDto dto, {String fallback = '操作完成'}) => PatchResult(
  success: dto.resolvedSuccess,
  failed: dto.resolvedFailed,
  message: adminText(dto.resolvedMessage) ?? fallback,
);
