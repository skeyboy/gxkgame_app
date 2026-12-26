import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:gxk_network/src/dto/dto_parsers.dart';

part 'activity_dto.freezed.dart';
part 'activity_dto.g.dart';

/// Envelope of `GET /UserActivity/points-info`.
@freezed
abstract class PointsInfoEnvelopeDto with _$PointsInfoEnvelopeDto {
  const factory PointsInfoEnvelopeDto({
    @Default(0) int code,
    @Default('') String message,
    PointsInfoDto? data,
  }) = _PointsInfoEnvelopeDto;

  factory PointsInfoEnvelopeDto.fromJson(Map<String, dynamic> json) =>
      _$PointsInfoEnvelopeDtoFromJson(json);
}

@freezed
abstract class PointsInfoDto with _$PointsInfoDto {
  const factory PointsInfoDto({
    Object? points,
    Object? continuousDays,
    bool? checkedInToday,
    bool? isChecked,
    bool? isVip,
    bool? isPermanent,
    String? vipExpireDate,
    String? userName,
    String? name,
    String? email,
  }) = _PointsInfoDto;

  const PointsInfoDto._();

  int get resolvedPoints => parseInt(points);

  int get resolvedContinuousDays => parseInt(continuousDays);

  bool get resolvedCheckedInToday => parseBool(checkedInToday ?? isChecked);

  bool get resolvedIsPermanentVip => parseBool(isPermanent);

  String get resolvedUserName => userName ?? name ?? '';

  factory PointsInfoDto.fromJson(Map<String, dynamic> json) =>
      _$PointsInfoDtoFromJson(json);
}

/// Common envelope for check-in / lottery / limited lottery / redeem code.
@freezed
abstract class ActivityResultEnvelopeDto with _$ActivityResultEnvelopeDto {
  const factory ActivityResultEnvelopeDto({
    @Default(0) int code,
    @Default('') String message,
    ActivityResultDto? data,
  }) = _ActivityResultEnvelopeDto;

  factory ActivityResultEnvelopeDto.fromJson(Map<String, dynamic> json) =>
      _$ActivityResultEnvelopeDtoFromJson(json);
}

@freezed
abstract class ActivityResultDto with _$ActivityResultDto {
  const factory ActivityResultDto({
    Object? points,
    Object? pointsAwarded,
    Object? continuousDays,
    Object? days,
    String? prizeName,
    String? message,
    String? code,
  }) = _ActivityResultDto;

  const ActivityResultDto._();

  int get resolvedPoints => parseInt(points);

  int get resolvedPointsAwarded => parseInt(pointsAwarded ?? points);

  int get resolvedContinuousDays => parseInt(continuousDays);

  int get resolvedDays => parseInt(days);

  factory ActivityResultDto.fromJson(Map<String, dynamic> json) =>
      _$ActivityResultDtoFromJson(json);
}

/// Envelope of `GET /UserActivity/activation-codes` and `generate-codes`.
@freezed
abstract class ActivationCodeEnvelopeDto with _$ActivationCodeEnvelopeDto {
  const factory ActivationCodeEnvelopeDto({
    @Default(0) int code,
    @Default('') String message,
    @JsonKey(fromJson: activationCodeListFromJson)
    @Default(<ActivationCodeDto>[])
    List<ActivationCodeDto> data,
  }) = _ActivationCodeEnvelopeDto;

  factory ActivationCodeEnvelopeDto.fromJson(Map<String, dynamic> json) =>
      _$ActivationCodeEnvelopeDtoFromJson(json);
}

List<ActivationCodeDto> activationCodeListFromJson(Object? value) =>
    parseDtoList<ActivationCodeDto>(value, ActivationCodeDto.fromJson);

@freezed
abstract class ActivationCodeDto with _$ActivationCodeDto {
  const factory ActivationCodeDto({
    @Default('') String code,
    @Default(0) int days,
    bool? used,
    String? usedBy,
    String? usedAt,
  }) = _ActivationCodeDto;

  const ActivationCodeDto._();

  bool get isUsed => parseBool(used);

  factory ActivationCodeDto.fromJson(Map<String, dynamic> json) =>
      _$ActivationCodeDtoFromJson(json);
}

/// `POST /UserActivity/redeem-code` body.
@freezed
abstract class RedeemCodeRequestDto with _$RedeemCodeRequestDto {
  const factory RedeemCodeRequestDto({required String code}) =
      _RedeemCodeRequestDto;

  factory RedeemCodeRequestDto.fromJson(Map<String, dynamic> json) =>
      _$RedeemCodeRequestDtoFromJson(json);
}

/// `POST /UserActivity/generate-codes` body.
@freezed
abstract class GenerateCodesRequestDto with _$GenerateCodesRequestDto {
  const factory GenerateCodesRequestDto({
    required int days,
    required int count,
  }) = _GenerateCodesRequestDto;

  factory GenerateCodesRequestDto.fromJson(Map<String, dynamic> json) =>
      _$GenerateCodesRequestDtoFromJson(json);
}

/// Envelope of `GET /UserActivity/users`.
@freezed
abstract class ActivityUsersEnvelopeDto with _$ActivityUsersEnvelopeDto {
  const factory ActivityUsersEnvelopeDto({
    @Default(0) int code,
    @Default('') String message,
    @JsonKey(fromJson: activityUserListFromJson)
    @Default(<ActivityUserDto>[])
    List<ActivityUserDto> data,
  }) = _ActivityUsersEnvelopeDto;

  factory ActivityUsersEnvelopeDto.fromJson(Map<String, dynamic> json) =>
      _$ActivityUsersEnvelopeDtoFromJson(json);
}

List<ActivityUserDto> activityUserListFromJson(Object? value) =>
    parseDtoList<ActivityUserDto>(value, ActivityUserDto.fromJson);

@freezed
abstract class ActivityUserDto with _$ActivityUserDto {
  const factory ActivityUserDto({
    String? id,
    String? userId,
    String? name,
    String? email,
    bool? isVip,
    bool? isPermanent,
    bool? isAdmin,
    String? expTime,
    String? vipExpireDate,
  }) = _ActivityUserDto;

  const ActivityUserDto._();

  String get resolvedId => id ?? userId ?? '';

  factory ActivityUserDto.fromJson(Map<String, dynamic> json) =>
      _$ActivityUserDtoFromJson(json);
}

/// Envelope of `GET /UserActivity/statistics`.
@freezed
abstract class ActivityStatisticsEnvelopeDto
    with _$ActivityStatisticsEnvelopeDto {
  const factory ActivityStatisticsEnvelopeDto({
    @Default(0) int code,
    @Default('') String message,
    ActivityStatisticsDto? data,
  }) = _ActivityStatisticsEnvelopeDto;

  factory ActivityStatisticsEnvelopeDto.fromJson(Map<String, dynamic> json) =>
      _$ActivityStatisticsEnvelopeDtoFromJson(json);
}

@freezed
abstract class ActivityStatisticsDto with _$ActivityStatisticsDto {
  const factory ActivityStatisticsDto({
    Object? checkinUsers,
    Object? lotteryCount,
    Object? registerUsers,
    Object? downloadCount,
    @JsonKey(fromJson: parseIntList) @Default(<int>[]) List<int> dailyCheckins,
    @JsonKey(fromJson: parseIntList) @Default(<int>[]) List<int> dailyDownloads,
  }) = _ActivityStatisticsDto;

  factory ActivityStatisticsDto.fromJson(Map<String, dynamic> json) =>
      _$ActivityStatisticsDtoFromJson(json);
}
