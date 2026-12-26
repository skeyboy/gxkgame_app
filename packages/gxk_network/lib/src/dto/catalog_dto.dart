import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:gxk_network/src/dto/dto_parsers.dart';
import 'package:gxk_network/src/dto/game_list_dto.dart';

part 'catalog_dto.freezed.dart';
part 'catalog_dto.g.dart';

/// Envelope of `GET /game/game-types`.
@freezed
abstract class CategoryListEnvelopeDto with _$CategoryListEnvelopeDto {
  const factory CategoryListEnvelopeDto({
    @Default(0) int code,
    @Default('') String message,
    @Default(<GameCategoryDto>[]) List<GameCategoryDto> data,
  }) = _CategoryListEnvelopeDto;

  factory CategoryListEnvelopeDto.fromJson(Map<String, dynamic> json) =>
      _$CategoryListEnvelopeDtoFromJson(json);
}

/// Category entry, tolerating `categoryId`/`cateId` and `name`/`cateName`.
@freezed
abstract class GameCategoryDto with _$GameCategoryDto {
  const factory GameCategoryDto({
    String? categoryId,
    String? name,
    @JsonKey(name: 'cateId') String? cateId,
    @JsonKey(name: 'cateName') String? cateName,
    @Default(0) int count,
  }) = _GameCategoryDto;

  const GameCategoryDto._();

  String get resolvedId => categoryId ?? cateId ?? '';

  String get resolvedName => name ?? cateName ?? '';

  factory GameCategoryDto.fromJson(Map<String, dynamic> json) =>
      _$GameCategoryDtoFromJson(json);
}

/// Envelope for `GET /Game/recommend` and `GET /Game/topicArticleList`.
///
/// `data` may be a bare list or a paged object (`{list, currentPage, ...}`);
/// [data] is normalised to a flat list either way.
@freezed
abstract class CatalogListEnvelopeDto with _$CatalogListEnvelopeDto {
  const factory CatalogListEnvelopeDto({
    @Default(0) int code,
    @Default('') String message,
    @JsonKey(fromJson: catalogSummaryListFromJson)
    @Default(<GameSummaryDto>[])
    List<GameSummaryDto> data,
    @Default(1) int currentPage,
    @Default(20) int pageSize,
    @Default(0) int totalCount,
    @Default(0) int totalPages,
  }) = _CatalogListEnvelopeDto;

  factory CatalogListEnvelopeDto.fromJson(Map<String, dynamic> json) =>
      _$CatalogListEnvelopeDtoFromJson(json);
}

List<GameSummaryDto> catalogSummaryListFromJson(Object? value) =>
    parseDtoList<GameSummaryDto>(value, GameSummaryDto.fromJson);
