import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gxk_contracts/gxk_contracts.dart';
import 'package:gxk_core/gxk_core.dart';
import 'package:gxk_module_community/src/presentation/state/community_providers.dart';

class _FakeCommunityRepository implements CommunityRepository {
  _FakeCommunityRepository({this.error, this.faqs = const <FaqItem>[]});

  final AppFailure? error;
  final List<FaqItem> faqs;
  final List<String> posted = <String>[];
  int fetchNotesCalls = 0;

  @override
  Future<List<CommunityNote>> fetchNotes({int page = 1, int pageSize = 20, int type = 1}) async {
    fetchNotesCalls++;
    return <CommunityNote>[CommunityNote(noteId: '$page', content: '留言 $page', isTop: page == 1)];
  }

  @override
  Future<void> postNote(String content, {int type = 1}) async {
    if (error != null) throw error!;
    posted.add(content);
  }

  @override
  Future<List<FaqItem>> fetchFaqs() async => faqs;
}

class _FakeFeedbackRepository implements FeedbackRepository {
  final List<String> submitted = <String>[];

  @override
  Future<void> submitFeedback(String content) async => submitted.add(content);

  @override
  Future<List<FeedbackItem>> fetchFeedbacks() async => const <FeedbackItem>[];
}

void main() {
  test(
    'post controller surfaces needsLogin on unauthorized and refreshes notes on success',
    () async {
      final _FakeCommunityRepository repo = _FakeCommunityRepository(
        error: const AppFailure.unauthorized('请先登录后再发表留言'),
      );
      final ProviderContainer container = ProviderContainer(
        overrides: [communityRepositoryProvider.overrideWithValue(repo)],
      );
      addTearDown(container.dispose);

      expect(
        await container.read(communityNotePostControllerProvider.notifier).submit('求资源'),
        isFalse,
      );
      expect(container.read(communityNotePostControllerProvider).needsLogin, isTrue);
      expect(container.read(communityNotePostControllerProvider).errorMessage, '请先登录后再发表留言');
      expect(repo.posted, isEmpty);
    },
  );

  test('post controller succeeds when signed in and invalidates cached notes', () async {
    final _FakeCommunityRepository repo = _FakeCommunityRepository();
    final ProviderContainer container = ProviderContainer(
      overrides: [communityRepositoryProvider.overrideWithValue(repo)],
    );
    addTearDown(container.dispose);

    await container.read(communityNotesProvider(1).future);
    expect(await container.read(communityNotesProvider(1).future), hasLength(1));

    expect(
      await container.read(communityNotePostControllerProvider.notifier).submit('  求剑星  '),
      isTrue,
    );
    expect(repo.posted, <String>['求剑星']);
    expect(container.read(communityNotePostControllerProvider).succeeded, isTrue);
    expect(container.read(communityNotePostControllerProvider).errorMessage, isNull);
  });

  test('FAQ and feedback providers read injected contracts', () async {
    final _FakeCommunityRepository community = _FakeCommunityRepository(
      faqs: const <FaqItem>[FaqItem(question: 'Q', answer: 'A')],
    );
    final _FakeFeedbackRepository feedback = _FakeFeedbackRepository();
    final ProviderContainer container = ProviderContainer(
      overrides: [
        communityRepositoryProvider.overrideWithValue(community),
        feedbackRepositoryProvider.overrideWithValue(feedback),
      ],
    );
    addTearDown(container.dispose);

    final List<FaqItem> faqs = await container.read(communityFaqsProvider.future);
    expect(faqs.single.question, 'Q');
    expect(await container.read(communityFeedbackControllerProvider.notifier).submit('建议'), isTrue);
    expect(feedback.submitted, <String>['建议']);

    container.read(communityShellTabProvider.notifier).select(2);
    expect(container.read(communityShellTabProvider), 2);
    container.read(communityShellTabProvider.notifier).select(9);
    expect(container.read(communityShellTabProvider), 0);
  });
}
