import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:get_it/get_it.dart';
import 'package:gxk_contracts/gxk_contracts.dart';
import 'package:gxk_core/gxk_core.dart';
import '../../data/admin_console_models.dart';
import '../../data/admin_console_service.dart';
import '../../navigation/admin_navigator.dart';

/// Resolves a contract from GetIt, degrading to `null` when the owning module
/// has not been registered yet.
T? resolveAdminContract<T extends Object>() => GetIt.I.isRegistered<T>() ? GetIt.I<T>() : null;

final Provider<AdminRepository?> adminRepositoryProvider = Provider<AdminRepository?>(
  (Ref ref) => resolveAdminContract<AdminRepository>(),
);

final Provider<AdminConsoleService?> adminConsoleServiceProvider = Provider<AdminConsoleService?>(
  (Ref ref) => resolveAdminContract<AdminConsoleService>(),
);

final Provider<AuthRepository?> adminAuthRepositoryProvider = Provider<AuthRepository?>(
  (Ref ref) => resolveAdminContract<AuthRepository>(),
);

final Provider<ProfileRepository?> adminProfileRepositoryProvider = Provider<ProfileRepository?>(
  (Ref ref) => resolveAdminContract<ProfileRepository>(),
);

final Provider<AdminNavigator?> adminNavigatorProvider = Provider<AdminNavigator?>(
  (Ref ref) => resolveAdminContract<AdminNavigator>(),
);

/// Current administrator profile used by `/admin/person`; degrades to an empty
/// [UserProfile] when the profile contract is absent or the request fails.
final FutureProvider<UserProfile> adminProfileProvider = FutureProvider.autoDispose<UserProfile>((
  Ref ref,
) async {
  final ProfileRepository? profile = ref.watch(adminProfileRepositoryProvider);
  if (profile == null) return const UserProfile(id: '');
  try {
    return await profile.fetchProfile();
  } on AppFailure {
    return const UserProfile(id: '');
  }
});

/// Outcome of the `/admin` permission gate.
class AdminAccessState {
  const AdminAccessState({
    required this.allowed,
    this.loading = false,
    this.message = '',
    this.failure,
    this.userName = '',
  });

  final bool allowed;
  final bool loading;
  final String message;
  final AppFailure? failure;
  final String userName;
}

/// Checks `AuthRepository.currentSession` first, then falls back to
/// `ProfileRepository.fetchProfile()` (which reads `/auth/userInfo.isAdmin`).
/// A signed-in non-admin is always denied without making write calls.
final FutureProvider<AdminAccessState> adminAccessProvider =
    FutureProvider.autoDispose<AdminAccessState>((Ref ref) async {
      final AuthRepository? auth = ref.watch(adminAuthRepositoryProvider);
      if (auth == null) {
        return const AdminAccessState(allowed: false, message: '认证服务未就绪，无法进入管理后台');
      }
      final AuthSession? session = auth.currentSession;
      if (session == null) {
        return const AdminAccessState(allowed: false, message: '请先登录管理员账号');
      }
      final String name = session.user.name ?? session.user.email ?? session.user.userId;
      if (session.user.isAdmin) {
        return AdminAccessState(allowed: true, userName: name);
      }
      final ProfileRepository? profile = ref.watch(adminProfileRepositoryProvider);
      if (profile != null) {
        try {
          final UserProfile info = await profile.fetchProfile();
          if (info.isAdmin) {
            return AdminAccessState(
              allowed: true,
              userName: info.name.isNotEmpty ? info.name : name,
            );
          }
        } on AppFailure catch (e) {
          return AdminAccessState(allowed: false, message: e.message, failure: e);
        }
      }
      return const AdminAccessState(allowed: false, message: '当前账号无管理权限');
    });

/// Feedback state shared by admin write operations.
class AdminActionState {
  const AdminActionState({this.busy = false, this.message, this.failure, this.success = false});

  final bool busy;
  final String? message;
  final AppFailure? failure;
  final bool success;
}

/// Per-feature write controller; use with [adminActionControllerProvider] keyed
/// by page or operation name so stats, errors and busy flags stay isolated.
class AdminActionController extends Notifier<AdminActionState> {
  AdminActionController(this.scope);

  final String scope;

  @override
  AdminActionState build() => const AdminActionState();

  Future<T?> run<T>(Future<T> Function() action, {String? successMessage}) async {
    state = const AdminActionState(busy: true);
    try {
      final T result = await action();
      state = AdminActionState(message: successMessage, success: successMessage != null);
      return result;
    } on AppFailure catch (e) {
      state = AdminActionState(message: e.message, failure: e);
      return null;
    } catch (e) {
      final AppFailure failure = AppFailure.parse('操作失败: $e');
      state = AdminActionState(message: failure.message, failure: failure);
      return null;
    }
  }

  void succeed(String message) => state = AdminActionState(success: true, message: message);

  void clear() => state = const AdminActionState();
}

final adminActionControllerProvider =
    NotifierProvider.family<AdminActionController, AdminActionState, String>(
      AdminActionController.new,
    );

final adminGamesProvider = FutureProvider.autoDispose
    .family<GameListResult, ({int page, String? keyword, int? type})>((
      Ref ref,
      ({int page, String? keyword, int? type}) query,
    ) async {
      final AdminRepository? repository = ref.watch(adminRepositoryProvider);
      if (repository == null) return GameListResult(page: query.page, pageSize: 20);
      try {
        return await repository.fetchGames(
          GameListQuery(
            page: query.page < 1 ? 1 : query.page,
            pageSize: 20,
            keyword: query.keyword,
            type: query.type,
          ),
        );
      } on AppFailure {
        return GameListResult(page: query.page, pageSize: 20);
      }
    });

final adminDraftsProvider = FutureProvider.autoDispose
    .family<GameListResult, ({int page, String? keyword})>((
      Ref ref,
      ({int page, String? keyword}) query,
    ) async {
      final AdminRepository? repository = ref.watch(adminRepositoryProvider);
      if (repository == null) return GameListResult(page: query.page, pageSize: 20);
      try {
        return await repository.fetchDrafts(
          GameListQuery(
            page: query.page < 1 ? 1 : query.page,
            pageSize: 20,
            keyword: query.keyword,
          ),
        );
      } on AppFailure {
        return GameListResult(page: query.page, pageSize: 20);
      }
    });

final adminRecycleProvider = FutureProvider.autoDispose
    .family<GameListResult, ({int page, String? keyword})>((
      Ref ref,
      ({int page, String? keyword}) query,
    ) async {
      final AdminRepository? repository = ref.watch(adminRepositoryProvider);
      if (repository == null) return GameListResult(page: query.page, pageSize: 20);
      try {
        return await repository.fetchRecycleBin(
          GameListQuery(
            page: query.page < 1 ? 1 : query.page,
            pageSize: 20,
            keyword: query.keyword,
          ),
        );
      } on AppFailure {
        return GameListResult(page: query.page, pageSize: 20);
      }
    });

final adminStatisticsProvider = FutureProvider.autoDispose.family<AdminStatistics, int>((
  Ref ref,
  int days,
) async {
  final AdminRepository? repository = ref.watch(adminRepositoryProvider);
  if (repository == null) return const AdminStatistics();
  try {
    return await repository.fetchStatistics(days: days);
  } on AppFailure {
    return const AdminStatistics();
  }
});

final adminUsersProvider = FutureProvider.autoDispose.family<List<AdminUser>, String?>((
  Ref ref,
  String? keyword,
) async {
  final AdminRepository? repository = ref.watch(adminRepositoryProvider);
  if (repository == null) return const <AdminUser>[];
  try {
    return await repository.fetchUsers(keyword: keyword);
  } on AppFailure {
    return const <AdminUser>[];
  }
});

final FutureProvider<List<AdminDevice>> adminDevicesProvider =
    FutureProvider.autoDispose<List<AdminDevice>>((Ref ref) async {
      final AdminRepository? repository = ref.watch(adminRepositoryProvider);
      if (repository == null) return const <AdminDevice>[];
      try {
        return await repository.fetchDevices();
      } on AppFailure {
        return const <AdminDevice>[];
      }
    });

final adminOrdersProvider = FutureProvider.autoDispose.family<List<AdminOrder>, String?>((
  Ref ref,
  String? type,
) async {
  final AdminRepository? repository = ref.watch(adminRepositoryProvider);
  if (repository == null) return const <AdminOrder>[];
  try {
    return await repository.fetchOrders(type: type);
  } on AppFailure {
    return const <AdminOrder>[];
  }
});

final adminActivationCodesProvider = FutureProvider.autoDispose
    .family<List<AdminActivationCode>, String?>((Ref ref, String? keyword) async {
      final AdminRepository? repository = ref.watch(adminRepositoryProvider);
      if (repository == null) return const <AdminActivationCode>[];
      try {
        return await repository.fetchActivationCodes(keyword: keyword);
      } on AppFailure {
        return const <AdminActivationCode>[];
      }
    });

final adminNotesAuditProvider = FutureProvider.autoDispose.family<List<AdminNote>, String?>((
  Ref ref,
  String? keyword,
) async {
  final AdminRepository? repository = ref.watch(adminRepositoryProvider);
  if (repository == null) return const <AdminNote>[];
  try {
    return await repository.fetchNotesForAudit(keyword: keyword);
  } on AppFailure {
    return const <AdminNote>[];
  }
});

final FutureProvider<List<GameTopic>> adminTopicsProvider =
    FutureProvider.autoDispose<List<GameTopic>>((Ref ref) async {
      final AdminRepository? repository = ref.watch(adminRepositoryProvider);
      if (repository == null) return const <GameTopic>[];
      try {
        return await repository.fetchTopics();
      } on AppFailure {
        return const <GameTopic>[];
      }
    });

final adminFavoritesProvider = FutureProvider.autoDispose.family<List<AdminFavoriteRow>, String?>((
  Ref ref,
  String? keyword,
) async {
  final AdminConsoleService? service = ref.watch(adminConsoleServiceProvider);
  if (service == null) return const <AdminFavoriteRow>[];
  try {
    return await service.fetchFavorites(keyword: keyword);
  } on AppFailure {
    return const <AdminFavoriteRow>[];
  }
});

final adminDownloadsProvider = FutureProvider.autoDispose.family<List<AdminDownloadRow>, String?>((
  Ref ref,
  String? keyword,
) async {
  final AdminConsoleService? service = ref.watch(adminConsoleServiceProvider);
  if (service == null) return const <AdminDownloadRow>[];
  try {
    return await service.fetchDownloads(keyword: keyword);
  } on AppFailure {
    return const <AdminDownloadRow>[];
  }
});

final adminArticleFormProvider = FutureProvider.autoDispose.family<AdminArticleForm, String>((
  Ref ref,
  String articleId,
) async {
  final AdminConsoleService? service = ref.watch(adminConsoleServiceProvider);
  if (service == null) return AdminArticleForm(articleId: articleId);
  return service.fetchArticleForm(articleId);
});
