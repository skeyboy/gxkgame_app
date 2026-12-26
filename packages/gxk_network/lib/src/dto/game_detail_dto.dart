import 'package:freezed_annotation/freezed_annotation.dart';

part 'game_detail_dto.freezed.dart';
part 'game_detail_dto.g.dart';

/// Envelope of `GET /game/{articleId}` (and the plaintext `/game/getDetailById`).
@freezed
abstract class GameDetailEnvelopeDto with _$GameDetailEnvelopeDto {
  const factory GameDetailEnvelopeDto({
    @Default(0) int code,
    @Default('') String message,
    GameDetailDto? data,
  }) = _GameDetailEnvelopeDto;

  factory GameDetailEnvelopeDto.fromJson(Map<String, dynamic> json) =>
      _$GameDetailEnvelopeDtoFromJson(json);
}

@freezed
abstract class GameDetailDto with _$GameDetailDto {
  const factory GameDetailDto({
    @Default('') String articleId,
    @Default('') String title,
    String? titleId,
    String? categoryId,
    String? categoryName,
    String? imglink,
    String? content,
    String? contents,
    String? thumbnail,
    String? publishDate,
    String? downLink,
    String? downLinkKQ,
    String? downLinkXL,
    String? visible,
    String? author,
    String? code,
    String? realCode,
    String? extCode,
    String? ispan,
    String? createTime,
    String? downloadName,
    @Default(false) bool isFav,
    @Default(false) bool isAdult,
    int? readTimes,
  }) = _GameDetailDto;

  factory GameDetailDto.fromJson(Map<String, dynamic> json) =>
      _$GameDetailDtoFromJson(json);
}
