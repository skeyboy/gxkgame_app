import 'package:freezed_annotation/freezed_annotation.dart';

part 'membership_models.freezed.dart';

/// Points, check-in streak and membership status for the current account.
@freezed
abstract class PointsInfo with _$PointsInfo {
  const factory PointsInfo({
    @Default(0) int points,
    @Default(0) int continuousDays,
    @Default(false) bool checkedInToday,
    @Default(false) bool isVip,
    @Default(false) bool isPermanentVip,
    DateTime? vipExpireDate,
    @Default('') String userName,
    @Default('') String email,
  }) = _PointsInfo;
}

/// Outcome of `POST /UserActivity/checkin`.
@freezed
abstract class CheckinResult with _$CheckinResult {
  const factory CheckinResult({
    @Default(0) int points,
    @Default(0) int continuousDays,
    @Default(0) int pointsAwarded,
    @Default('') String message,
  }) = _CheckinResult;
}

/// Outcome of a normal or limited-time lottery draw.
@freezed
abstract class LotteryResult with _$LotteryResult {
  const factory LotteryResult({
    @Default('') String prizeName,
    @Default(0) int days,
    @Default(0) int points,
    @Default('') String message,
  }) = _LotteryResult;
}

/// Outcome of `POST /UserActivity/redeem-code`.
@freezed
abstract class RedeemResult with _$RedeemResult {
  const factory RedeemResult({
    @Default(0) int days,
    @Default('') String message,
  }) = _RedeemResult;
}

/// WeChat pay order (created or queried).
@freezed
abstract class PaymentOrder with _$PaymentOrder {
  const factory PaymentOrder({
    required String orderId,
    @Default('') String type,
    @Default(0.0) double amount,
    @Default('') String status,
    @Default('') String payUrl,
    @Default('') String qrCode,
    String? articleId,
    DateTime? createdAt,
  }) = _PaymentOrder;
}

/// A favorited game entry.
@freezed
abstract class FavoriteItem with _$FavoriteItem {
  const factory FavoriteItem({
    required String articleId,
    required String title,
    @Default('') String categoryName,
    DateTime? addedAt,
  }) = _FavoriteItem;
}

/// Download / interaction log entry.
@freezed
abstract class DownloadRecord with _$DownloadRecord {
  const factory DownloadRecord({
    required String articleId,
    required String title,
    @Default('') String action,
    @Default('') String downloadType,
    DateTime? createdAt,
  }) = _DownloadRecord;
}

/// Editable user profile.
@freezed
abstract class UserProfile with _$UserProfile {
  const factory UserProfile({
    required String id,
    @Default('') String name,
    @Default('') String email,
    @Default(0) int points,
    @Default(false) bool isPermanent,
    @Default(false) bool isAdmin,
    DateTime? vipExpireDate,
  }) = _UserProfile;
}
