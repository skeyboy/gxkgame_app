import 'package:freezed_annotation/freezed_annotation.dart';

part 'game_list_dto.freezed.dart';
part 'game_list_dto.g.dart';

/// Envelope of `GET /game/list`; field values arrive already decrypted thanks
/// to `FieldDecryptInterceptor`.
@freezed
abstract class GameListEnvelopeDto with _$GameListEnvelopeDto {
  const factory GameListEnvelopeDto({
    @Default(0) int code,
    @Default('') String message,
    GameListPageDto? data,
  }) = _GameListEnvelopeDto;

  factory GameListEnvelopeDto.fromJson(Map<String, dynamic> json) =>
      _$GameListEnvelopeDtoFromJson(json);
}

@freezed
abstract class GameListPageDto with _$GameListPageDto {
  const factory GameListPageDto({
    @Default(<GameSummaryDto>[]) List<GameSummaryDto> list,
    @Default(1) int currentPage,
    @Default(20) int pageSize,
    @Default(0) int totalCount,
    @Default(0) int totalPages,
  }) = _GameListPageDto;

  factory GameListPageDto.fromJson(Map<String, dynamic> json) =>
      _$GameListPageDtoFromJson(json);
}

@freezed
abstract class GameSummaryDto with _$GameSummaryDto {
  const factory GameSummaryDto({
    @Default('') String articleId,
    @Default('') String title,
    String? titleId,
    String? categoryName,
    String? imglink,
    String? publishDate,
    String? visible,
    String? code,
    String? realCode,
    String? ispan,
    String? downLink,
    String? downLinkKQ,
    @Default(false) bool isAdult,
    @Default(false) bool isTop,
    int? articleType,
  }) = _GameSummaryDto;

  factory GameSummaryDto.fromJson(Map<String, dynamic> json) =>
      _$GameSummaryDtoFromJson(json);
}
