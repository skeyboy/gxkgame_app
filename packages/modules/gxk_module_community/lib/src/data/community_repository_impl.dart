import 'package:get_it/get_it.dart';
import 'package:gxk_contracts/gxk_contracts.dart';
import 'package:gxk_core/gxk_core.dart';
import 'package:gxk_module_community/src/data/community_mapper.dart';
import 'package:gxk_module_community/src/data/community_static_data.dart';
import 'package:gxk_network/gxk_network.dart';
import 'package:injectable/injectable.dart';

/// [CommunityRepository] backed by `GameApi` (guest-readable notes) and
/// `InteractionApi` (authenticated note publishing).
///
/// Cross-module contracts (`AuthRepository`, `AuthTokenStore`,
/// `DiscoveryRepository`) are resolved lazily from GetIt so the module keeps
/// working even when those modules have not been registered yet.
@Singleton(as: CommunityRepository)
class CommunityRepositoryImpl implements CommunityRepository {
  CommunityRepositoryImpl(this._gameApi, this._interactionApi);

  final GameApi _gameApi;
  final InteractionApi _interactionApi;

  static const int maxPageSize = 20;
  static const int maxNoteLength = 500;

  @override
  Future<List<CommunityNote>> fetchNotes({int page = 1, int pageSize = 20, int type = 1}) async {
    final int safePage = page < 1 ? 1 : page;
    final int safeSize = pageSize < 1 ? 1 : (pageSize > maxPageSize ? maxPageSize : pageSize);
    try {
      final GameNoteEnvelopeDto dto = await guardGxkApi(
        () => _gameApi.fetchNotes(page: safePage, pageSize: safeSize, type: type),
      );
      if (dto.code != 0) return const <CommunityNote>[];
      return mapCommunityNotes(dto.data);
    } catch (_) {
      return const <CommunityNote>[];
    }
  }

  @override
  Future<void> postNote(String content, {int type = 1}) async {
    final String trimmed = content.trim();
    if (trimmed.isEmpty || trimmed.length > maxNoteLength) {
      throw AppFailure.business(-1, '留言内容需为 1–$maxNoteLength 个字符');
    }
    if (!_hasLogin()) {
      throw const AppFailure.unauthorized('请先登录后再发表留言');
    }
    final ApiAckDto ack = await guardGxkApi(
      () => _interactionApi.saveNote(SaveNoteRequestDto(content: trimmed, type: type)),
    );
    if (ack.code != 0) {
      throw AppFailure.business(ack.code, ack.message.isEmpty ? '发表留言失败' : ack.message);
    }
  }

  @override
  Future<List<FaqItem>> fetchFaqs() async {
    if (GetIt.I.isRegistered<DiscoveryRepository>()) {
      try {
        final List<FaqItem> faqs = await GetIt.I<DiscoveryRepository>().fetchFaqs();
        if (faqs.isNotEmpty) return faqs;
      } catch (_) {
        // Fall through to the bundled static FAQ copy.
      }
    }
    return CommunityStaticData.faqs;
  }

  /// Login state is derived from the auth contract; a persisted token in
  /// [AuthTokenStore] is accepted as a fallback before the session restores.
  bool _hasLogin() {
    if (GetIt.I.isRegistered<AuthRepository>()) {
      final AuthSession? session = GetIt.I<AuthRepository>().currentSession;
      if (session != null && session.token.trim().isNotEmpty) return true;
    }
    if (GetIt.I.isRegistered<AuthTokenStore>()) {
      return GetIt.I<AuthTokenStore>().hasToken;
    }
    return false;
  }
}
