import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gxk_contracts/gxk_contracts.dart';
import 'package:gxk_module_community/src/data/community_static_data.dart';
import 'package:gxk_module_community/src/presentation/pages/about_page.dart';
import 'package:gxk_module_community/src/presentation/pages/faq_page.dart';
import 'package:gxk_module_community/src/presentation/pages/notes_page.dart';
import 'package:gxk_module_community/src/presentation/state/community_providers.dart';

class _StaticCommunityRepository implements CommunityRepository {
  @override
  Future<List<CommunityNote>> fetchNotes({int page = 1, int pageSize = 20, int type = 1}) async =>
      <CommunityNote>[
        CommunityNote(
          noteId: '1',
          content: '求生化危机9',
          isTop: true,
          reply: '已收录',
          createTime: DateTime(2026, 12, 24),
        ),
      ];

  @override
  Future<void> postNote(String content, {int type = 1}) async {}

  @override
  Future<List<FaqItem>> fetchFaqs() async => CommunityStaticData.faqs;
}

class _StaticFeedbackRepository implements FeedbackRepository {
  @override
  Future<void> submitFeedback(String content) async {}

  @override
  Future<List<FeedbackItem>> fetchFeedbacks() async => const <FeedbackItem>[];
}

Widget _wrap(Widget child) => ProviderScope(
  overrides: [
    communityRepositoryProvider.overrideWithValue(_StaticCommunityRepository()),
    feedbackRepositoryProvider.overrideWithValue(_StaticFeedbackRepository()),
  ],
  child: MaterialApp(home: child),
);

void main() {
  testWidgets('CommunityNotesPage renders pinned note, reply and login prompt', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_wrap(const CommunityNotesPage()));
    await tester.pumpAndSettle();

    expect(find.text('求生化危机9'), findsOneWidget);
    expect(find.text('已收录'), findsOneWidget);
    expect(find.text('置顶'), findsOneWidget);
    expect(find.text('登录后发表'), findsOneWidget);
  });

  testWidgets('CommunityFaqPage renders six FAQs and assistant entry', (WidgetTester tester) async {
    await tester.pumpWidget(_wrap(const CommunityFaqPage()));
    await tester.pumpAndSettle();

    for (final FaqItem faq in CommunityStaticData.faqs) {
      expect(find.text(faq.question), findsOneWidget);
    }
    expect(find.text('库服小助手'), findsOneWidget);

    await tester.tap(find.text('库服小助手'));
    await tester.pumpAndSettle();
    expect(find.text('找不到想玩的游戏？'), findsOneWidget);
  });

  testWidgets('CommunityAboutPage renders static sections', (WidgetTester tester) async {
    await tester.pumpWidget(_wrap(const CommunityAboutPage()));
    await tester.pumpAndSettle();

    expect(find.text('关于我们'), findsWidgets);
    expect(find.text('赞赏与支持'), findsOneWidget);
    expect(find.text('微信公众号'), findsOneWidget);
    expect(find.text('小程序'), findsOneWidget);
  });
}
