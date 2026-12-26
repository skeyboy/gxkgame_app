import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:gxk_network/src/dto/dto_parsers.dart';

part 'admin_dto.freezed.dart';
part 'admin_dto.g.dart';

/// Envelope of topic admin endpoints returning a topic list.
@freezed
abstract class AdminTopicListEnvelopeDto with _$AdminTopicListEnvelopeDto {
  const factory AdminTopicListEnvelopeDto({
    @Default(0) int code,
    @Default('') String message,
    @JsonKey(fromJson: adminTopicListFromJson)
    @Default(<AdminTopicDto>[])
    List<AdminTopicDto> data,
  }) = _AdminTopicListEnvelopeDto;

  factory AdminTopicListEnvelopeDto.fromJson(Map<String, dynamic> json) =>
      _$AdminTopicListEnvelopeDtoFromJson(json);
}

List<AdminTopicDto> adminTopicListFromJson(Object? value) =>
    parseDtoList<AdminTopicDto>(value, AdminTopicDto.fromJson);

@freezed
abstract class AdminTopicDto with _$AdminTopicDto {
  const factory AdminTopicDto({
    @Default('') String topicKey,
    @Default('') String topicName,
    @Default(0) int sort,
    @Default(0) int articleCount,
  }) = _AdminTopicDto;

  factory AdminTopicDto.fromJson(Map<String, dynamic> json) =>
      _$AdminTopicDtoFromJson(json);
}

/// `POST /Game/saveTopic`, `/Game/addTopicArticle`, `/Game/removeTopicArticle`.
@freezed
abstract class AdminTopicRequestDto with _$AdminTopicRequestDto {
  const factory AdminTopicRequestDto({
    required String topicKey,
    String? topicName,
    int? sort,
    String? articleId,
  }) = _AdminTopicRequestDto;

  factory AdminTopicRequestDto.fromJson(Map<String, dynamic> json) =>
      _$AdminTopicRequestDtoFromJson(json);
}

/// Envelope of `POST /game/updateData`, `updateSwitchData`, `sync-to-new`,
/// `saveDeleted`, `deleteDeleted` and `admin/{id}/{type}` patch actions.
@freezed
abstract class AdminPatchEnvelopeDto with _$AdminPatchEnvelopeDto {
  const factory AdminPatchEnvelopeDto({
    @Default(0) int code,
    @Default('') String message,
    AdminPatchResultDto? data,
  }) = _AdminPatchEnvelopeDto;

  const AdminPatchEnvelopeDto._();

  /// Message from the server or from `data` when present.
  String get resolvedMessage => data?.message ?? message;

  int get resolvedSuccess => data?.success ?? 0;

  int get resolvedFailed => data?.failed ?? 0;

  factory AdminPatchEnvelopeDto.fromJson(Map<String, dynamic> json) =>
      _$AdminPatchEnvelopeDtoFromJson(json);
}

@freezed
abstract class AdminPatchResultDto with _$AdminPatchResultDto {
  const factory AdminPatchResultDto({
    @Default(0) int success,
    @Default(0) int failed,
    @Default('') String message,
    Object? data,
  }) = _AdminPatchResultDto;

  factory AdminPatchResultDto.fromJson(Map<String, dynamic> json) =>
      _$AdminPatchResultDtoFromJson(json);
}

/// Envelope of `GET /admin/devices` style endpoints returning devices.
@freezed
abstract class AdminDeviceListEnvelopeDto with _$AdminDeviceListEnvelopeDto {
  const factory AdminDeviceListEnvelopeDto({
    @Default(0) int code,
    @Default('') String message,
    @JsonKey(fromJson: adminDeviceListFromJson)
    @Default(<AdminDeviceDto>[])
    List<AdminDeviceDto> data,
  }) = _AdminDeviceListEnvelopeDto;

  factory AdminDeviceListEnvelopeDto.fromJson(Map<String, dynamic> json) =>
      _$AdminDeviceListEnvelopeDtoFromJson(json);
}

List<AdminDeviceDto> adminDeviceListFromJson(Object? value) =>
    parseDtoList<AdminDeviceDto>(value, AdminDeviceDto.fromJson);

@freezed
abstract class AdminDeviceDto with _$AdminDeviceDto {
  const factory AdminDeviceDto({
    @Default('') String deviceId,
    @Default('') String clientVersion,
    bool? online,
    String? lastHeartbeat,
  }) = _AdminDeviceDto;

  const AdminDeviceDto._();

  bool get isOnline => parseBool(online);

  factory AdminDeviceDto.fromJson(Map<String, dynamic> json) =>
      _$AdminDeviceDtoFromJson(json);
}

/// Envelope of note audit lists (`GET /game/noteList` with visible filter).
@freezed
abstract class AdminNoteListEnvelopeDto with _$AdminNoteListEnvelopeDto {
  const factory AdminNoteListEnvelopeDto({
    @Default(0) int code,
    @Default('') String message,
    @JsonKey(fromJson: adminNoteListFromJson)
    @Default(<AdminNoteDto>[])
    List<AdminNoteDto> data,
  }) = _AdminNoteListEnvelopeDto;

  factory AdminNoteListEnvelopeDto.fromJson(Map<String, dynamic> json) =>
      _$AdminNoteListEnvelopeDtoFromJson(json);
}

List<AdminNoteDto> adminNoteListFromJson(Object? value) =>
    parseDtoList<AdminNoteDto>(value, AdminNoteDto.fromJson);

@freezed
abstract class AdminNoteDto with _$AdminNoteDto {
  const factory AdminNoteDto({
    @Default('') String noteId,
    @Default('') String content,
    bool? visible,
    @Default(1) int type,
    String? createTime,
  }) = _AdminNoteDto;

  const AdminNoteDto._();

  bool get isVisible => parseBool(visible);

  factory AdminNoteDto.fromJson(Map<String, dynamic> json) =>
      _$AdminNoteDtoFromJson(json);
}
