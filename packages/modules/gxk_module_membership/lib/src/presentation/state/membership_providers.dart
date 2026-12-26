import 'package:auto_route/auto_route.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:get_it/get_it.dart';
import 'package:gxk_contracts/gxk_contracts.dart';
import 'package:gxk_core/gxk_core.dart';
import 'package:gxk_database/gxk_database.dart';
import 'package:gxk_module_membership/src/data/membership_mapper.dart';

/// Resolves a cross-module contract from GetIt, degrading to `null` when the
/// owning module has not been registered yet.
T? resolveContract<T extends Object>() => GetIt.I.isRegistered<T>() ? GetIt.I<T>() : null;

final Provider<MembershipRepository?> membershipRepositoryProvider =
    Provider<MembershipRepository?>((Ref ref) => resolveContract<MembershipRepository>());

final Provider<PaymentRepository?> membershipPaymentRepositoryProvider =
    Provider<PaymentRepository?>((Ref ref) => resolveContract<PaymentRepository>());

final Provider<FavoriteRepository?> membershipFavoriteRepositoryProvider =
    Provider<FavoriteRepository?>((Ref ref) => resolveContract<FavoriteRepository>());

final Provider<AuthRepository?> membershipAuthRepositoryProvider = Provider<AuthRepository?>(
  (Ref ref) => resolveContract<AuthRepository>(),
);

final Provider<AuthNavigator?> membershipAuthNavigatorProvider = Provider<AuthNavigator?>(
  (Ref ref) => resolveContract<AuthNavigator>(),
);

final Provider<MembershipNavigator?> membershipNavigatorProvider = Provider<MembershipNavigator?>(
  (Ref ref) => resolveContract<MembershipNavigator>(),
);

final Provider<GameNavigator?> membershipGameNavigatorProvider = Provider<GameNavigator?>(
  (Ref ref) => resolveContract<GameNavigator>(),
);

final Provider<SystemNavigator?> membershipSystemNavigatorProvider = Provider<SystemNavigator?>(
  (Ref ref) => resolveContract<SystemNavigator>(),
);

final Provider<RootStackRouter?> membershipRootRouterProvider = Provider<RootStackRouter?>(
  (Ref ref) => resolveContract<RootStackRouter>(),
);

final Provider<CheckinDao?> membershipCheckinDaoProvider = Provider<CheckinDao?>(
  (Ref ref) => resolveContract<CheckinDao>(),
);

final Provider<OrdersCacheDao?> membershipOrdersCacheDaoProvider = Provider<OrdersCacheDao?>(
  (Ref ref) => resolveContract<OrdersCacheDao>(),
);

/// Current auth session (emits immediately, then on login/logout).
final membershipSessionProvider = StreamProvider.autoDispose<AuthSession?>(
  (Ref ref) =>
      ref.watch(membershipAuthRepositoryProvider)?.watchSession() ??
      Stream<AuthSession?>.value(null),
);

/// True while a persisted token exists but the session has not restored yet.
bool isSessionRestoring(AuthSession? session, bool hasToken) => session == null && hasToken;

final membershipTokenRestoringProvider = Provider.autoDispose<bool>((Ref ref) {
  final AuthSession? session = ref.watch(membershipSessionProvider).value;
  final AuthTokenStore? store = resolveContract<AuthTokenStore>();
  return isSessionRestoring(session, store?.hasToken ?? false);
});

/// Points, streak and VIP status; falls back to the local check-in record when
/// the network is unavailable.
final membershipPointsProvider = FutureProvider.autoDispose<PointsInfo>((Ref ref) async {
  final MembershipRepository? repository = ref.watch(membershipRepositoryProvider);
  if (repository == null) return const PointsInfo();
  try {
    return await repository.fetchPointsInfo();
  } on AppFailure catch (error) {
    if (error.isUnauthorized) rethrow;
    final CheckinDao? dao = ref.read(membershipCheckinDaoProvider);
    if (dao != null) {
      try {
        final bool checked = await dao.hasCheckedIn(_todayKey());
        return PointsInfo(checkedInToday: checked);
      } catch (_) {
        // Ignore local read failures.
      }
    }
    return const PointsInfo();
  }
});

/// Paid orders (`GET /WechatPay/paidList`), with offline snapshot fallback in
/// [MembershipRepositoryImpl].
final membershipPaidOrdersProvider = FutureProvider.autoDispose<List<PaymentOrder>>((
  Ref ref,
) async {
  final MembershipRepository? repository = ref.watch(membershipRepositoryProvider);
  if (repository == null) return const <PaymentOrder>[];
  try {
    return await repository.fetchPaidList();
  } on AppFailure {
    return const <PaymentOrder>[];
  }
});

final membershipFavoritesProvider = FutureProvider.autoDispose<List<FavoriteItem>>((Ref ref) async {
  final FavoriteRepository? repository = ref.watch(membershipFavoriteRepositoryProvider);
  if (repository == null) return const <FavoriteItem>[];
  try {
    return await repository.fetchFavorites(page: 1, pageSize: MembershipPlans.maxPageSize);
  } on AppFailure {
    return const <FavoriteItem>[];
  }
});

final membershipDownloadLogsProvider = FutureProvider.autoDispose<List<DownloadRecord>>((
  Ref ref,
) async {
  final FavoriteRepository? repository = ref.watch(membershipFavoriteRepositoryProvider);
  if (repository == null) return const <DownloadRecord>[];
  try {
    return await repository.fetchDownloadLogs(page: 1, pageSize: MembershipPlans.maxPageSize);
  } catch (_) {
    return const <DownloadRecord>[];
  }
});

/// Shared action state for check-in, lottery and code redemption.
class MembershipActionState<T> {
  const MembershipActionState({
    this.submitting = false,
    this.polling = false,
    this.data,
    this.errorMessage,
    this.needsLogin = false,
  });

  final bool submitting;
  final bool polling;
  final T? data;
  final String? errorMessage;
  final bool needsLogin;

  MembershipActionState<T> copyWith({
    bool? submitting,
    bool? polling,
    T? data,
    String? errorMessage,
    bool? needsLogin,
  }) => MembershipActionState<T>(
    submitting: submitting ?? this.submitting,
    polling: polling ?? this.polling,
    data: data ?? this.data,
    errorMessage: errorMessage,
    needsLogin: needsLogin ?? this.needsLogin,
  );
}

/// Drives `POST /UserActivity/checkin` and mirrors the result to `CheckinDao`.
class CheckinController extends Notifier<MembershipActionState<CheckinResult>> {
  @override
  MembershipActionState<CheckinResult> build() => const MembershipActionState<CheckinResult>();

  Future<bool> checkin() async {
    final MembershipRepository? repository = ref.read(membershipRepositoryProvider);
    if (repository == null) {
      state = const MembershipActionState<CheckinResult>(errorMessage: '会员服务暂不可用');
      return false;
    }
    state = const MembershipActionState<CheckinResult>(submitting: true);
    try {
      final CheckinResult result = await repository.checkin();
      final CheckinDao? dao = ref.read(membershipCheckinDaoProvider);
      if (dao != null) {
        try {
          await dao.record(_todayKey(), pointsAwarded: result.pointsAwarded);
        } catch (_) {
          // Local mirror is best-effort.
        }
      }
      state = MembershipActionState<CheckinResult>(data: result);
      ref.invalidate(membershipPointsProvider);
      return true;
    } on AppFailure catch (error) {
      state = MembershipActionState<CheckinResult>(
        errorMessage: error.message,
        needsLogin: error.isUnauthorized,
      );
      return false;
    } catch (error) {
      state = MembershipActionState<CheckinResult>(errorMessage: error.toString());
      return false;
    }
  }
}

final NotifierProvider<CheckinController, MembershipActionState<CheckinResult>>
membershipCheckinControllerProvider =
    NotifierProvider<CheckinController, MembershipActionState<CheckinResult>>(
      CheckinController.new,
    );

/// Drives normal or limited-time lottery draws (one controller per activity so
/// a normal draw never blocks the daily limited draw).
class LotteryController extends Notifier<MembershipActionState<LotteryResult>> {
  LotteryController({this.limited = false});

  final bool limited;

  @override
  MembershipActionState<LotteryResult> build() => const MembershipActionState<LotteryResult>();

  /// First normal draw is free; later draws cost [MembershipPlans.lotteryCost]
  /// points. Limited lottery allows a single draw per day.
  bool canDraw({required int points}) {
    if (state.submitting || state.polling) return false;
    if (limited) return state.data == null;
    return state.data == null || points >= MembershipPlans.lotteryCost;
  }

  Future<bool> draw() async {
    final MembershipRepository? repository = ref.read(membershipRepositoryProvider);
    if (repository == null) {
      state = const MembershipActionState<LotteryResult>(errorMessage: '会员服务暂不可用');
      return false;
    }
    state = const MembershipActionState<LotteryResult>(submitting: true);
    try {
      final LotteryResult result = limited
          ? await repository.limitedLottery()
          : await repository.lottery();
      state = MembershipActionState<LotteryResult>(data: result);
      ref.invalidate(membershipPointsProvider);
      return true;
    } on AppFailure catch (error) {
      state = MembershipActionState<LotteryResult>(
        errorMessage: error.message,
        needsLogin: error.isUnauthorized,
      );
      return false;
    } catch (error) {
      state = MembershipActionState<LotteryResult>(errorMessage: error.toString());
      return false;
    }
  }
}

final NotifierProvider<LotteryController, MembershipActionState<LotteryResult>>
membershipLotteryControllerProvider =
    NotifierProvider<LotteryController, MembershipActionState<LotteryResult>>(
      () => LotteryController(limited: false),
    );

final NotifierProvider<LotteryController, MembershipActionState<LotteryResult>>
membershipLimitedLotteryControllerProvider =
    NotifierProvider<LotteryController, MembershipActionState<LotteryResult>>(
      () => LotteryController(limited: true),
    );

/// Drives activation-code redemption.
class ActivateController extends Notifier<MembershipActionState<RedeemResult>> {
  @override
  MembershipActionState<RedeemResult> build() => const MembershipActionState<RedeemResult>();

  Future<bool> redeem(String code) async {
    final MembershipRepository? repository = ref.read(membershipRepositoryProvider);
    if (repository == null) {
      state = const MembershipActionState<RedeemResult>(errorMessage: '会员服务暂不可用');
      return false;
    }
    state = const MembershipActionState<RedeemResult>(submitting: true);
    try {
      final RedeemResult result = await repository.redeemCode(code);
      state = MembershipActionState<RedeemResult>(data: result);
      ref.invalidate(membershipPointsProvider);
      return true;
    } on AppFailure catch (error) {
      state = MembershipActionState<RedeemResult>(
        errorMessage: error.message,
        needsLogin: error.isUnauthorized,
      );
      return false;
    } catch (error) {
      state = MembershipActionState<RedeemResult>(errorMessage: error.toString());
      return false;
    }
  }
}

final NotifierProvider<ActivateController, MembershipActionState<RedeemResult>>
membershipActivateControllerProvider =
    NotifierProvider<ActivateController, MembershipActionState<RedeemResult>>(
      ActivateController.new,
    );

/// Default polling budget for `POST /WechatPay/status`.
const Duration kDefaultPaymentPollTimeout = Duration(seconds: 90);
const Duration kDefaultPaymentPollInterval = Duration(seconds: 3);

/// Creates a member order and polls `queryStatus` with a bounded timeout and
/// explicit cancellation (no infinite polling).
class SupportPaymentController extends Notifier<MembershipActionState<PaymentOrder>> {
  int _pollToken = 0;

  @override
  MembershipActionState<PaymentOrder> build() {
    ref.onDispose(() => _pollToken++);
    return const MembershipActionState<PaymentOrder>();
  }

  Future<bool> startPayment(
    int tier, {
    Duration timeout = kDefaultPaymentPollTimeout,
    Duration interval = kDefaultPaymentPollInterval,
  }) async {
    final PaymentRepository? repository = ref.read(membershipPaymentRepositoryProvider);
    if (repository == null) {
      state = const MembershipActionState<PaymentOrder>(errorMessage: '支付服务暂不可用');
      return false;
    }
    state = const MembershipActionState<PaymentOrder>(submitting: true);
    try {
      final PaymentOrder order = await repository.createMemberOrder(tier);
      state = MembershipActionState<PaymentOrder>(data: order, polling: true);
      return await _pollStatus(repository, order.orderId, timeout, interval);
    } on AppFailure catch (error) {
      state = MembershipActionState<PaymentOrder>(
        data: state.data,
        errorMessage: error.message,
        needsLogin: error.isUnauthorized,
      );
      return false;
    } catch (error) {
      state = MembershipActionState<PaymentOrder>(data: state.data, errorMessage: error.toString());
      return false;
    }
  }

  /// Polls an existing order once or until a terminal state / timeout.
  Future<bool> checkStatus(
    String orderId, {
    Duration timeout = kDefaultPaymentPollTimeout,
    Duration interval = kDefaultPaymentPollInterval,
  }) async {
    final PaymentRepository? repository = ref.read(membershipPaymentRepositoryProvider);
    if (repository == null || orderId.trim().isEmpty) return false;
    state = state.copyWith(polling: true, errorMessage: null);
    return _pollStatus(repository, orderId.trim(), timeout, interval);
  }

  /// Cancels any active polling loop.
  void cancelPolling() {
    _pollToken++;
    state = state.copyWith(polling: false, submitting: false);
  }

  Future<bool> _pollStatus(
    PaymentRepository repository,
    String orderId,
    Duration timeout,
    Duration interval,
  ) async {
    final int token = ++_pollToken;
    final DateTime started = DateTime.now();
    while (token == _pollToken) {
      try {
        final PaymentOrder order = await repository.queryStatus(orderId);
        if (token != _pollToken) return false;
        state = MembershipActionState<PaymentOrder>(data: order, polling: true);
        if (!shouldContinuePolling(
          order: order,
          elapsed: DateTime.now().difference(started),
          timeout: timeout,
        )) {
          return _finish(order);
        }
      } on AppFailure catch (error) {
        if (token != _pollToken) return false;
        if (error.isUnauthorized) {
          state = MembershipActionState<PaymentOrder>(
            data: state.data,
            errorMessage: error.message,
            needsLogin: true,
          );
          return false;
        }
        if (DateTime.now().difference(started) >= timeout) {
          state = MembershipActionState<PaymentOrder>(
            data: state.data,
            polling: false,
            errorMessage: error.message,
          );
          return false;
        }
      }
      await Future<void>.delayed(interval);
    }
    return false;
  }

  bool _finish(PaymentOrder order) {
    state = MembershipActionState<PaymentOrder>(
      data: order,
      polling: false,
      errorMessage: switch (order.status) {
        final String s when isPaymentSuccess(s) => null,
        final String s when isPaymentClosed(s) => '订单已关闭或支付失败',
        _ => '支付状态查询已超时，请稍后重试',
      },
    );
    if (isPaymentSuccess(order.status)) {
      ref.invalidate(membershipPointsProvider);
      ref.invalidate(membershipPaidOrdersProvider);
      return true;
    }
    return false;
  }
}

final NotifierProvider<SupportPaymentController, MembershipActionState<PaymentOrder>>
membershipSupportPaymentControllerProvider =
    NotifierProvider<SupportPaymentController, MembershipActionState<PaymentOrder>>(
      SupportPaymentController.new,
    );

/// Dispatches cross-module navigation through contracts only; every call is a
/// safe no-op when the owning contract is not registered in GetIt.
class MembershipNavigationActions {
  MembershipNavigationActions({
    required this.membership,
    required this.auth,
    required this.game,
    required this.system,
    this.router,
  });

  final MembershipNavigator? membership;
  final AuthNavigator? auth;
  final GameNavigator? game;
  final SystemNavigator? system;
  final RootStackRouter? router;

  Future<void> openCheckin() =>
      membership?.openCheckin() ?? _pushPath(AppRoutePaths.membershipCheckin);

  Future<void> openLottery() =>
      membership?.openLottery() ?? _pushPath(AppRoutePaths.membershipLottery);

  Future<void> openLimitedLottery() =>
      membership?.openLimitedLottery() ?? _pushPath(AppRoutePaths.membershipLimitedLottery);

  Future<void> openActivate() =>
      membership?.openActivate() ?? _pushPath(AppRoutePaths.membershipActivate);

  Future<void> openSupport() =>
      membership?.openSupport() ?? _pushPath(AppRoutePaths.membershipSupport);

  Future<void> openFavorites() =>
      membership?.openFavorites() ?? _pushPath(AppRoutePaths.meFavorites);

  Future<void> openDownloads() =>
      membership?.openDownloads() ?? _pushPath(AppRoutePaths.meDownloads);

  Future<void> openOrders() => membership?.openOrders() ?? _pushPath('/me/orders');

  Future<void> openLogin() => auth?.openLogin() ?? _pushPath(AppRoutePaths.login);

  Future<void> openProfile() => auth?.openProfile() ?? _pushPath(AppRoutePaths.meProfile);

  Future<void> openSettings() => system?.openSettings() ?? _pushPath(AppRoutePaths.settings);

  Future<void> openGameDetail(String articleId) =>
      game?.openGameDetail(articleId) ?? Future<void>.value();

  Future<void> _pushPath(String path) async {
    final PageRouteInfo? route = router?.buildPageRoute(path);
    if (route == null || router == null) return;
    await router!.push<void>(route);
  }
}

final Provider<MembershipNavigationActions> membershipNavigationActionsProvider =
    Provider<MembershipNavigationActions>(
      (Ref ref) => MembershipNavigationActions(
        membership: ref.watch(membershipNavigatorProvider),
        auth: ref.watch(membershipAuthNavigatorProvider),
        game: ref.watch(membershipGameNavigatorProvider),
        system: ref.watch(membershipSystemNavigatorProvider),
        router: ref.watch(membershipRootRouterProvider),
      ),
    );

String _todayKey() {
  final DateTime now = DateTime.now();
  return '${now.year.toString().padLeft(4, '0')}-'
      '${now.month.toString().padLeft(2, '0')}-'
      '${now.day.toString().padLeft(2, '0')}';
}
