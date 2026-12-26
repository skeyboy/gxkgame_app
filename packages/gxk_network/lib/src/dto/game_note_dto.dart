import 'package:freezed_annotation/freezed_annotation.dart';

part 'game_note_dto.freezed.dart';
part 'game_note_dto.g.dart';

/// Envelope of `GET /game/noteList`.
@freezed
abstract class GameNoteEnvelopeDto with _$GameNoteEnvelopeDto {
  const factory GameNoteEnvelopeDto({
    @Default(0) int code,
    @Default('') String message,
    GameNotePageDto? data,
  }) = _GameNoteEnvelopeDto;

  factory GameNoteEnvelopeDto.fromJson(Map<String, dynamic> json) =>
      _$GameNoteEnvelopeDtoFromJson(json);
}

@freezed
abstract class GameNotePageDto with _$GameNotePageDto {
  const factory GameNotePageDto({
    @Default(<GameNoteDto>[]) List<GameNoteDto> list,
    @Default(1) int currentPage,
    @Default(20) int pageSize,
    @Default(0) int totalCount,
    @Default(0) int totalPages,
  }) = _GameNotePageDto;

  factory GameNotePageDto.fromJson(Map<String, dynamic> json) =>
      _$GameNotePageDtoFromJson(json);
}

@freezed
abstract class GameNoteDto with _$GameNoteDto {
  const factory GameNoteDto({
    String? noteId,
    String? content,
    String? isTop,
    String? createTime,
    String? userId,
    int? type,
    bool? isMember,
    bool? isPermanent,
  }) = _GameNoteDto;

  factory GameNoteDto.fromJson(Map<String, dynamic> json) => _$GameNoteDtoFromJson(json);
}
