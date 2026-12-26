import 'package:gxk_contracts/gxk_contracts.dart';
import 'package:gxk_core/gxk_core.dart';
import 'package:gxk_module_community/src/data/community_mapper.dart';
import 'package:gxk_network/gxk_network.dart';
import 'package:injectable/injectable.dart';

/// [FeedbackRepository] backed by `CommunityApi` (feedback barrage).
///
/// The endpoint paths are inferred from the Web client and may evolve; field
/// parsing stays tolerant (see `feedbackListFromJson`) and read failures
/// degrade to an empty list so community pages remain usable offline.
@Singleton(as: FeedbackRepository)
class FeedbackRepositoryImpl implements FeedbackRepository {
  FeedbackRepositoryImpl(this._api);

  final CommunityApi _api;

  @override
  Future<void> submitFeedback(String content) async {
    final String trimmed = content.trim();
    if (trimmed.isEmpty) {
      throw AppFailure.business(-1, '反馈内容不能为空');
    }
    final ApiAckDto ack = await guardGxkApi(
      () => _api.submitFeedback(FeedbackRequestDto(content: trimmed)),
    );
    if (ack.code != 0) {
      throw AppFailure.business(ack.code, ack.message.isEmpty ? '提交反馈失败' : ack.message);
    }
  }

  @override
  Future<List<FeedbackItem>> fetchFeedbacks() async {
    try {
      final FeedbackListEnvelopeDto dto = await guardGxkApi(
        () => _api.fetchFeedbacks(page: 1, pageSize: 20),
      );
      if (dto.code != 0) return const <FeedbackItem>[];
      return mapFeedbackItems(dto.data);
    } catch (_) {
      return const <FeedbackItem>[];
    }
  }
}
