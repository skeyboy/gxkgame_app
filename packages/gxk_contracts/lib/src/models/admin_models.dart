import 'package:freezed_annotation/freezed_annotation.dart';

part 'admin_models.freezed.dart';

/// User row in the admin console.
@freezed
abstract class AdminUser with _$AdminUser {
  const factory AdminUser({
    required String id,
    @Default('') String name,
    @Default('') String email,
    @Default(false) bool isVip,
    @Default(false) bool isPermanent,
    @Default(false) bool isAdmin,
    DateTime? vipExpireDate,
  }) = _AdminUser;
}

/// Connected game-box / client device row.
@freezed
abstract class AdminDevice with _$AdminDevice {
  const factory AdminDevice({
    required String deviceId,
    @Default('') String clientVersion,
    @Default(false) bool online,
    DateTime? lastHeartbeat,
  }) = _AdminDevice;
}

/// Payment order row shown in the admin console.
@freezed
abstract class AdminOrder with _$AdminOrder {
  const factory AdminOrder({
    required String orderId,
    @Default('') String type,
    @Default('') String articleTitle,
    @Default(0.0) double amount,
    @Default('') String status,
    DateTime? paidAt,
  }) = _AdminOrder;
}

/// Membership activation code (generated or redeemed).
@freezed
abstract class AdminActivationCode with _$AdminActivationCode {
  const factory AdminActivationCode({
    required String code,
    @Default(0) int days,
    @Default(false) bool used,
    String? usedBy,
    DateTime? usedAt,
  }) = _AdminActivationCode;
}

/// Admin dashboard counters and daily series.
@freezed
abstract class AdminStatistics with _$AdminStatistics {
  const factory AdminStatistics({
    @Default(0) int checkinUsers,
    @Default(0) int lotteryCount,
    @Default(0) int registerUsers,
    @Default(0) int downloadCount,
    @Default(<int>[]) List<int> dailyCheckins,
    @Default(<int>[]) List<int> dailyDownloads,
  }) = _AdminStatistics;
}

/// Result of a batch publish / patch operation.
@freezed
abstract class PatchResult with _$PatchResult {
  const factory PatchResult({
    @Default(0) int success,
    @Default(0) int failed,
    @Default('') String message,
  }) = _PatchResult;
}

/// Community note row awaiting moderation.
@freezed
abstract class AdminNote with _$AdminNote {
  const factory AdminNote({
    required String noteId,
    @Default('') String content,
    @Default(false) bool visible,
    @Default(1) int type,
    DateTime? createTime,
  }) = _AdminNote;
}
