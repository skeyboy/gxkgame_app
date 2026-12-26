import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gxk_contracts/gxk_contracts.dart';
import 'package:gxk_core/gxk_core.dart';
import 'package:gxk_module_membership/src/presentation/state/membership_providers.dart';

class _FakeMembershipRepository implements MembershipRepository {
  _FakeMembershipRepository({this.checkinError});

  final AppFailure? checkinError;
  int calls = 0;

  @override
  Future<PointsInfo> fetchPointsInfo() async => const PointsInfo(points: 30);

  @override
  Future<CheckinResult> checkin() async {
    calls++;
    if (checkinError != null) throw checkinError!;
    return const CheckinResult(pointsAwarded: 2);
  }

  @override
  Future<LotteryResult> lottery() async {
    calls++;
    return const LotteryResult(days: 7);
  }

  @override
  Future<LotteryResult> limitedLottery() async {
    calls++;
    return const LotteryResult(days: 7);
  }

  @override
  Future<RedeemResult> redeemCode(String code) async => RedeemResult(days: 30, message: code);

  @override
  Future<List<PaymentOrder>> fetchPaidList() async => const <PaymentOrder>[];
}

class _FakePaymentRepository implements PaymentRepository {
  _FakePaymentRepository({required this.statuses});

  final List<PaymentOrder> statuses;
  int orderCalls = 0;
  int statusCalls = 0;

  @override
  Future<PaymentOrder> createMemberOrder(int tier) async {
    orderCalls++;
    return PaymentOrder(orderId: 'ORD-1', status: 'PENDING', amount: 8);
  }

  @override
  Future<PaymentOrder> createGameOrder(String articleId) => throw UnimplementedError();

  @override
  Future<PaymentOrder> queryStatus(String orderId) async {
    statusCalls++;
    if (statusCalls > statuses.length) return statuses.last;
    return statuses[statusCalls - 1];
  }

  @override
  Future<bool> isGamePurchased(String articleId) => Future<bool>.value(false);
}

void main() {
  test('isSessionRestoring only for persisted token without restored session', () {
    const AuthSession session = AuthSession(
      token: 'jwt',
      user: AuthUser(userId: '1'),
    );
    expect(isSessionRestoring(null, true), isTrue);
    expect(isSessionRestoring(null, false), isFalse);
    expect(isSessionRestoring(session, true), isFalse);
  });

  test('CheckinController, LotteryController and ActivateController update state', () async {
    final _FakeMembershipRepository repo = _FakeMembershipRepository();
    final ProviderContainer container = ProviderContainer(
      overrides: [membershipRepositoryProvider.overrideWithValue(repo)],
    );
    addTearDown(container.dispose);

    final CheckinController checkin = container.read(membershipCheckinControllerProvider.notifier);
    expect(await checkin.checkin(), isTrue);
    expect(container.read(membershipCheckinControllerProvider).data?.pointsAwarded, 2);

    final LotteryController lottery = container.read(membershipLotteryControllerProvider.notifier);
    expect(lottery.canDraw(points: 0), isTrue);
    expect(await lottery.draw(), isTrue);
    expect(container.read(membershipLotteryControllerProvider).data?.days, 7);
    expect(lottery.canDraw(points: 5), isFalse);

    final LotteryController limited = container.read(
      membershipLimitedLotteryControllerProvider.notifier,
    );
    expect(limited.canDraw(points: 0), isTrue);
    expect(await limited.draw(), isTrue);
    expect(limited.canDraw(points: 100), isFalse);

    final ActivateController activate = container.read(
      membershipActivateControllerProvider.notifier,
    );
    expect(await activate.redeem('ABCD-EFGH-IJKL'), isTrue);
    expect(container.read(membershipActivateControllerProvider).data?.days, 30);

    final ProviderContainer unauthorizedContainer = ProviderContainer(
      overrides: [
        membershipRepositoryProvider.overrideWithValue(
          _FakeMembershipRepository(checkinError: const AppFailure.unauthorized()),
        ),
      ],
    );
    addTearDown(unauthorizedContainer.dispose);
    expect(
      await unauthorizedContainer.read(membershipCheckinControllerProvider.notifier).checkin(),
      isFalse,
    );
    expect(unauthorizedContainer.read(membershipCheckinControllerProvider).needsLogin, isTrue);
  });

  test('SupportPaymentController stops polling on success and on timeout', () async {
    final _FakePaymentRepository paid = _FakePaymentRepository(
      statuses: <PaymentOrder>[
        const PaymentOrder(orderId: 'ORD-1', status: 'PENDING'),
        const PaymentOrder(orderId: 'ORD-1', status: 'SUCCESS'),
      ],
    );
    final ProviderContainer container = ProviderContainer(
      overrides: [membershipPaymentRepositoryProvider.overrideWithValue(paid)],
    );
    addTearDown(container.dispose);

    final SupportPaymentController controller = container.read(
      membershipSupportPaymentControllerProvider.notifier,
    );
    expect(
      await controller.startPayment(
        30,
        timeout: const Duration(seconds: 10),
        interval: Duration.zero,
      ),
      isTrue,
    );
    expect(paid.statusCalls, 2);
    expect(container.read(membershipSupportPaymentControllerProvider).data?.status, 'SUCCESS');
    expect(container.read(membershipSupportPaymentControllerProvider).polling, isFalse);
  });

  test('SupportPaymentController bounded timeout and cancel do not poll forever', () async {
    final _FakePaymentRepository pending = _FakePaymentRepository(
      statuses: <PaymentOrder>[const PaymentOrder(orderId: 'ORD-1', status: 'PENDING')],
    );
    final ProviderContainer container = ProviderContainer(
      overrides: [membershipPaymentRepositoryProvider.overrideWithValue(pending)],
    );
    addTearDown(container.dispose);

    final SupportPaymentController controller = container.read(
      membershipSupportPaymentControllerProvider.notifier,
    );
    expect(
      await controller.startPayment(
        30,
        timeout: const Duration(milliseconds: 30),
        interval: const Duration(milliseconds: 5),
      ),
      isFalse,
    );
    expect(pending.statusCalls, lessThan(20));
    expect(container.read(membershipSupportPaymentControllerProvider).errorMessage, isNotNull);

    final int callsBeforeCancel = pending.statusCalls;
    final Future<bool> active = controller.checkStatus(
      'ORD-1',
      timeout: const Duration(seconds: 30),
      interval: const Duration(milliseconds: 5),
    );
    await Future<void>.delayed(const Duration(milliseconds: 10));
    controller.cancelPolling();
    expect(await active, isFalse);
    expect(pending.statusCalls, greaterThan(callsBeforeCancel));
    expect(pending.statusCalls, lessThan(callsBeforeCancel + 10));
  });

  test('MembershipNavigationActions degrades to no-op without contracts', () async {
    final MembershipNavigationActions actions = MembershipNavigationActions(
      membership: null,
      auth: null,
      game: null,
      system: null,
    );
    await actions.openCheckin();
    await actions.openLogin();
    await actions.openSettings();
    await actions.openGameDetail('a1');
    expect(true, isTrue);
  });
}
