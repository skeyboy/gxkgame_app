import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:gxk_network/src/dto/auth_dto.dart';
import 'package:gxk_network/src/dto/dto_parsers.dart';

part 'interaction_dto.freezed.dart';
part 'interaction_dto.g.dart';

/// `POST /game/saveNote` body.
@freezed
abstract class SaveNoteRequestDto with _$SaveNoteRequestDto {
  const factory SaveNoteRequestDto({
    required String content,
    @Default(1) int type,
    String? noteId,
  }) = _SaveNoteRequestDto;

  factory SaveNoteRequestDto.fromJson(Map<String, dynamic> json) =>
      _$SaveNoteRequestDtoFromJson(json);
}

/// `POST /game/updateNote` body (moderation).
@freezed
abstract class UpdateNoteRequestDto with _$UpdateNoteRequestDto {
  const factory UpdateNoteRequestDto({
    required String noteId,
    bool? visible,
    String? content,
  }) = _UpdateNoteRequestDto;

  factory UpdateNoteRequestDto.fromJson(Map<String, dynamic> json) =>
      _$UpdateNoteRequestDtoFromJson(json);
}

/// `POST /game/userfav` body.
@freezed
abstract class UserFavRequestDto with _$UserFavRequestDto {
  const factory UserFavRequestDto({
    required String articleId,
    bool? isFav,
    bool? favorite,
  }) = _UserFavRequestDto;

  factory UserFavRequestDto.fromJson(Map<String, dynamic> json) =>
      _$UserFavRequestDtoFromJson(json);
}

/// Envelope of `GET /game/favList`.
@freezed
abstract class FavoriteListEnvelopeDto with _$FavoriteListEnvelopeDto {
  const factory FavoriteListEnvelopeDto({
    @Default(0) int code,
    @Default('') String message,
    @JsonKey(fromJson: favoriteListFromJson)
    @Default(<FavoriteItemDto>[])
    List<FavoriteItemDto> data,
    @Default(1) int currentPage,
    @Default(20) int pageSize,
    @Default(0) int totalCount,
    @Default(0) int totalPages,
  }) = _FavoriteListEnvelopeDto;

  factory FavoriteListEnvelopeDto.fromJson(Map<String, dynamic> json) =>
      _$FavoriteListEnvelopeDtoFromJson(json);
}

List<FavoriteItemDto> favoriteListFromJson(Object? value) =>
    parseDtoList<FavoriteItemDto>(value, FavoriteItemDto.fromJson);

@freezed
abstract class FavoriteItemDto with _$FavoriteItemDto {
  const factory FavoriteItemDto({
    @Default('') String articleId,
    @Default('') String title,
    String? categoryName,
    String? addTime,
    String? createdAt,
  }) = _FavoriteItemDto;

  factory FavoriteItemDto.fromJson(Map<String, dynamic> json) =>
      _$FavoriteItemDtoFromJson(json);
}

/// `POST /game/saveDownloadLog` body.
@freezed
abstract class SaveDownloadLogRequestDto with _$SaveDownloadLogRequestDto {
  const factory SaveDownloadLogRequestDto({
    required String articleId,
    String? title,
    String? action,
    String? downloadType,
  }) = _SaveDownloadLogRequestDto;

  factory SaveDownloadLogRequestDto.fromJson(Map<String, dynamic> json) =>
      _$SaveDownloadLogRequestDtoFromJson(json);
}

/// Envelope of `GET /game/fetchUrl` and `GET /Game/fetchPanLink`.
@freezed
abstract class FetchLinkEnvelopeDto with _$FetchLinkEnvelopeDto {
  const factory FetchLinkEnvelopeDto({
    @Default(0) int code,
    @Default('') String message,
    Object? data,
  }) = _FetchLinkEnvelopeDto;

  const FetchLinkEnvelopeDto._();

  /// `data` may be a plain URL string or an object holding a link field.
  String? get resolvedLink => switch (data) {
    final String url when url.isNotEmpty => url,
    final Map<String, dynamic> map =>
      (map['url'] ?? map['link'] ?? map['downLink'] ?? map['panLink'])
          ?.toString(),
    _ => null,
  };

  factory FetchLinkEnvelopeDto.fromJson(Map<String, dynamic> json) =>
      _$FetchLinkEnvelopeDtoFromJson(json);
}

/// Envelope of `GET /Game/game-purchased`.
@freezed
abstract class GamePurchasedEnvelopeDto with _$GamePurchasedEnvelopeDto {
  const factory GamePurchasedEnvelopeDto({
    @Default(0) int code,
    @Default('') String message,
    Object? data,
  }) = _GamePurchasedEnvelopeDto;

  const GamePurchasedEnvelopeDto._();

  bool get purchased => switch (data) {
    final bool b => b,
    final num n => n != 0,
    final String s => parseBool(s),
    final Map<String, dynamic> map => parseBool(
      map['purchased'] ?? map['isPurchased'] ?? map['isPay'],
    ),
    _ => false,
  };

  factory GamePurchasedEnvelopeDto.fromJson(Map<String, dynamic> json) =>
      _$GamePurchasedEnvelopeDtoFromJson(json);
}

/// Envelope of `GET /auth/userInfo`.
@freezed
abstract class UserInfoEnvelopeDto with _$UserInfoEnvelopeDto {
  const factory UserInfoEnvelopeDto({
    @Default(0) int code,
    @Default('') String message,
    UserInfoDto? data,
  }) = _UserInfoEnvelopeDto;

  factory UserInfoEnvelopeDto.fromJson(Map<String, dynamic> json) =>
      _$UserInfoEnvelopeDtoFromJson(json);
}

@freezed
abstract class UserInfoDto with _$UserInfoDto {
  const factory UserInfoDto({
    String? id,
    String? userId,
    String? name,
    String? email,
    String? expTime,
    Object? points,
    bool? isPermanent,
    bool? isAdmin,
    bool? isVip,
  }) = _UserInfoDto;

  const UserInfoDto._();

  String get resolvedId => id ?? userId ?? '';

  int get resolvedPoints => parseInt(points);

  factory UserInfoDto.fromJson(Map<String, dynamic> json) =>
      _$UserInfoDtoFromJson(json);
}

/// `POST /auth/saveUser` body (profile editing / password change).
@freezed
abstract class SaveUserRequestDto with _$SaveUserRequestDto {
  const factory SaveUserRequestDto({
    String? id,
    String? name,
    String? email,
    String? oldPassword,
    String? newPassword,
  }) = _SaveUserRequestDto;

  factory SaveUserRequestDto.fromJson(Map<String, dynamic> json) =>
      _$SaveUserRequestDtoFromJson(json);
}

/// Re-export for callers that only import this DTO file.
typedef InteractionAckDto = ApiAckDto;
