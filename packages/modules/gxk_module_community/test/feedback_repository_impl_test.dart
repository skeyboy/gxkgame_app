import 'package:flutter_test/flutter_test.dart';
import 'package:gxk_contracts/gxk_contracts.dart';
import 'package:gxk_core/gxk_core.dart';
import 'package:gxk_module_community/src/data/feedback_repository_impl.dart';
import 'package:gxk_network/gxk_network.dart';

class _FakeCommunityApi implements CommunityApi {
  _FakeCommunityApi({this.ack = const ApiAckDto(), this.list, this.fail = false});

  final ApiAckDto ack;
  final FeedbackListEnvelopeDto? list;
  final bool fail;
  FeedbackRequestDto? lastBody;
  int submitCalls = 0;
  int fetchCalls = 0;

  @override
  Future<ApiAckDto> submitFeedback(FeedbackRequestDto body) async {
    submitCalls++;
    lastBody = body;
    if (fail) throw StateError('offline');
    return ack;
  }

  @override
  Future<FeedbackListEnvelopeDto> fetchFeedbacks({int? page, int? pageSize}) async {
    fetchCalls++;
    if (fail) throw StateError('offline');
    return list ?? const FeedbackListEnvelopeDto();
  }

  @override
  Future<GameNoteEnvelopeDto> fetchNotes({int? page, int? pageSize, int? type, String? visible}) =>
      throw UnimplementedError();

  @override
  Future<ApiAckDto> saveNote(SaveNoteRequestDto body) => throw UnimplementedError();
}

void main() {
  test('submitFeedback validates content and maps ack errors', () async {
    final _FakeCommunityApi api = _FakeCommunityApi();
    final FeedbackRepositoryImpl repo = FeedbackRepositoryImpl(api);

    await expectLater(
      repo.submitFeedback('  '),
      throwsA(isA<AppFailure>().having((AppFailure e) => e.kind, 'kind', FailureKind.business)),
    );
    expect(api.submitCalls, 0);

    await repo.submitFeedback('  希望增加分类筛选  ');
    expect(api.submitCalls, 1);
    expect(api.lastBody?.content, '希望增加分类筛选');
    expect(api.lastBody?.type, 1);

    final FeedbackRepositoryImpl rejected = FeedbackRepositoryImpl(
      _FakeCommunityApi(ack: const ApiAckDto(code: 1, message: '反馈过长')),
    );
    await expectLater(
      rejected.submitFeedback('内容'),
      throwsA(isA<AppFailure>().having((AppFailure e) => e.message, 'message', '反馈过长')),
    );

    final FeedbackRepositoryImpl offline = FeedbackRepositoryImpl(_FakeCommunityApi(fail: true));
    await expectLater(
      offline.submitFeedback('内容'),
      throwsA(isA<AppFailure>().having((AppFailure e) => e.kind, 'kind', FailureKind.parse)),
    );
  });

  test('fetchFeedbacks maps tolerant DTO fields and degrades to empty list', () async {
    final _FakeCommunityApi api = _FakeCommunityApi(
      list: FeedbackListEnvelopeDto(
        data: <FeedbackDto>[
          const FeedbackDto(id: ' 9 ', content: ' 网站很好用 ', createTime: '06/11/2027 16:22:04'),
          const FeedbackDto(content: '   '),
          const FeedbackDto(content: '希望支持深色模式'),
        ],
      ),
    );
    final FeedbackRepositoryImpl repo = FeedbackRepositoryImpl(api);
    final List<FeedbackItem> items = await repo.fetchFeedbacks();

    expect(api.fetchCalls, 1);
    expect(items, hasLength(2));
    expect(items.first.id, '9');
    expect(items.first.content, '网站很好用');
    expect(items.first.createTime, DateTime(2027, 6, 11, 16, 22, 4));
    expect(items.last.id, 'feedback-2');

    expect(await FeedbackRepositoryImpl(_FakeCommunityApi(fail: true)).fetchFeedbacks(), isEmpty);
    expect(
      await FeedbackRepositoryImpl(
        _FakeCommunityApi(list: const FeedbackListEnvelopeDto(code: 500)),
      ).fetchFeedbacks(),
      isEmpty,
    );
  });
}
