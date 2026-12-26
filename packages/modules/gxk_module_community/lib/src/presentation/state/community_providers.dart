import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:get_it/get_it.dart';
import 'package:gxk_contracts/gxk_contracts.dart';
import 'package:gxk_core/gxk_core.dart';

/// Resolves a cross-module contract from GetIt, degrading to `null` when the
/// owning module has not been registered yet.
T? resolveContract<T extends Object>() => GetIt.I.isRegistered<T>() ? GetIt.I<T>() : null;

// Contract -> DI lookups. Community depends only on contracts, never on other
// feature modules.
final Provider<CommunityRepository?> communityRepositoryProvider = Provider<CommunityRepository?>(
  (Ref ref) => resolveContract<CommunityRepository>(),
);

final Provider<FeedbackRepository?> feedbackRepositoryProvider = Provider<FeedbackRepository?>(
  (Ref ref) => resolveContract<FeedbackRepository>(),
);

final Provider<AuthRepository?> communityAuthRepositoryProvider = Provider<AuthRepository?>(
  (Ref ref) => resolveContract<AuthRepository>(),
);

final Provider<AuthNavigator?> communityAuthNavigatorProvider = Provider<AuthNavigator?>(
  (Ref ref) => resolveContract<AuthNavigator>(),
);

final Provider<CommunityNavigator?> communityNavigatorProvider = Provider<CommunityNavigator?>(
  (Ref ref) => resolveContract<CommunityNavigator>(),
);

final Provider<DiscoveryRepository?> communityDiscoveryRepositoryProvider =
    Provider<DiscoveryRepository?>((Ref ref) => resolveContract<DiscoveryRepository>());

/// Current auth session (emits immediately, then on login/logout).
final communitySessionProvider = StreamProvider.autoDispose<AuthSession?>(
  (Ref ref) =>
      ref.watch(communityAuthRepositoryProvider)?.watchSession() ??
      Stream<AuthSession?>.value(null),
);

/// One page of guest-readable resource request notes (`GET /game/noteList`).
final communityNotesProvider = FutureProvider.autoDispose.family<List<CommunityNote>, int>((
  Ref ref,
  int page,
) async {
  final CommunityRepository? repository = ref.watch(communityRepositoryProvider);
  if (repository == null) return const <CommunityNote>[];
  try {
    return await repository.fetchNotes(page: page < 1 ? 1 : page, pageSize: 20);
  } catch (_) {
    return const <CommunityNote>[];
  }
});

/// Selected page of the notes list.
class CommunityNotesPageController extends Notifier<int> {
  @override
  int build() => 1;

  void nextPage() => state = state + 1;

  void previousPage() => state = state < 2 ? 1 : state - 1;

  void reset() => state = 1;
}

final NotifierProvider<CommunityNotesPageController, int> communityNotesPageProvider =
    NotifierProvider<CommunityNotesPageController, int>(CommunityNotesPageController.new);

/// State of the note publishing form.
class CommunityNotePostState {
  const CommunityNotePostState({
    this.submitting = false,
    this.errorMessage,
    this.needsLogin = false,
    this.succeeded = false,
  });

  final bool submitting;
  final String? errorMessage;
  final bool needsLogin;
  final bool succeeded;

  CommunityNotePostState copyWith({
    bool? submitting,
    String? errorMessage,
    bool? needsLogin,
    bool? succeeded,
  }) => CommunityNotePostState(
    submitting: submitting ?? this.submitting,
    errorMessage: errorMessage,
    needsLogin: needsLogin ?? this.needsLogin,
    succeeded: succeeded ?? this.succeeded,
  );
}

/// Publishes a resource request through [CommunityRepository].
///
/// Unauthenticated submissions surface [CommunityNotePostState.needsLogin] so
/// the page can offer `AuthNavigator.openLogin()`.
class CommunityNotePostController extends Notifier<CommunityNotePostState> {
  @override
  CommunityNotePostState build() => const CommunityNotePostState();

  Future<bool> submit(String rawContent) async {
    final String content = rawContent.trim();
    if (content.isEmpty) {
      state = const CommunityNotePostState(errorMessage: '留言内容不能为空');
      return false;
    }
    final CommunityRepository? repository = ref.read(communityRepositoryProvider);
    if (repository == null) {
      state = const CommunityNotePostState(errorMessage: '社区服务暂不可用');
      return false;
    }
    state = const CommunityNotePostState(submitting: true);
    try {
      await repository.postNote(content);
      state = const CommunityNotePostState(succeeded: true);
      ref.invalidate(communityNotesProvider);
      return true;
    } on AppFailure catch (error) {
      state = CommunityNotePostState(errorMessage: error.message, needsLogin: error.isUnauthorized);
      return false;
    } catch (error) {
      state = CommunityNotePostState(errorMessage: error.toString());
      return false;
    }
  }

  void clear() => state = const CommunityNotePostState();
}

final NotifierProvider<CommunityNotePostController, CommunityNotePostState>
communityNotePostControllerProvider =
    NotifierProvider<CommunityNotePostController, CommunityNotePostState>(
      CommunityNotePostController.new,
    );

/// Six FAQ entries: `DiscoveryRepository.fetchFaqs()` when available,
/// otherwise the community module's bundled static copy.
final FutureProvider<List<FaqItem>> communityFaqsProvider =
    FutureProvider.autoDispose<List<FaqItem>>((Ref ref) async {
      final CommunityRepository? repository = ref.watch(communityRepositoryProvider);
      if (repository == null) return const <FaqItem>[];
      try {
        return await repository.fetchFaqs();
      } catch (_) {
        return const <FaqItem>[];
      }
    });

/// Feedback / suggestion barrage entries.
final FutureProvider<List<FeedbackItem>> communityFeedbacksProvider =
    FutureProvider.autoDispose<List<FeedbackItem>>((Ref ref) async {
      final FeedbackRepository? repository = ref.watch(feedbackRepositoryProvider);
      if (repository == null) return const <FeedbackItem>[];
      try {
        return await repository.fetchFeedbacks();
      } catch (_) {
        return const <FeedbackItem>[];
      }
    });

/// State of the feedback submission form.
class CommunityFeedbackState {
  const CommunityFeedbackState({
    this.submitting = false,
    this.errorMessage,
    this.succeeded = false,
  });

  final bool submitting;
  final String? errorMessage;
  final bool succeeded;
}

/// Submits a feedback barrage item through [FeedbackRepository].
class CommunityFeedbackController extends Notifier<CommunityFeedbackState> {
  @override
  CommunityFeedbackState build() => const CommunityFeedbackState();

  Future<bool> submit(String rawContent) async {
    final String content = rawContent.trim();
    if (content.isEmpty) return false;
    final FeedbackRepository? repository = ref.read(feedbackRepositoryProvider);
    if (repository == null) return false;
    state = const CommunityFeedbackState(submitting: true);
    try {
      await repository.submitFeedback(content);
      state = const CommunityFeedbackState(succeeded: true);
      ref.invalidate(communityFeedbacksProvider);
      return true;
    } catch (error) {
      state = CommunityFeedbackState(
        errorMessage: error is AppFailure ? error.message : error.toString(),
      );
      return false;
    }
  }

  void clear() => state = const CommunityFeedbackState();
}

final NotifierProvider<CommunityFeedbackController, CommunityFeedbackState>
communityFeedbackControllerProvider =
    NotifierProvider<CommunityFeedbackController, CommunityFeedbackState>(
      CommunityFeedbackController.new,
    );

/// Selected section of the `/community` shell.
class CommunityShellTabController extends Notifier<int> {
  @override
  int build() => 0;

  void select(int index) => state = index < 0 || index > 2 ? 0 : index;
}

final NotifierProvider<CommunityShellTabController, int> communityShellTabProvider =
    NotifierProvider<CommunityShellTabController, int>(CommunityShellTabController.new);

/// Selected FAQ directory entry (`-1` means none selected).
class FaqSelectionController extends Notifier<int> {
  @override
  int build() => -1;

  void select(int index) => state = index;
}

final NotifierProvider<FaqSelectionController, int> selectedFaqIndexProvider =
    NotifierProvider<FaqSelectionController, int>(FaqSelectionController.new);

/// Dispatches community navigation through injected contracts only; every call
/// is a safe no-op when the owning contract is not registered in GetIt.
class CommunityNavigationActions {
  CommunityNavigationActions({required this.community, required this.auth});

  final CommunityNavigator? community;
  final AuthNavigator? auth;

  Future<void> openNotes() => community?.openNotes() ?? Future<void>.value();

  Future<void> openFaq() => community?.openFaq() ?? Future<void>.value();

  Future<void> openAbout() => community?.openAbout() ?? Future<void>.value();

  Future<void> openLogin() => auth?.openLogin() ?? Future<void>.value();
}

final Provider<CommunityNavigationActions> communityNavigationActionsProvider =
    Provider<CommunityNavigationActions>(
      (Ref ref) => CommunityNavigationActions(
        community: ref.watch(communityNavigatorProvider),
        auth: ref.watch(communityAuthNavigatorProvider),
      ),
    );
