import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gxk_contracts/gxk_contracts.dart';
import 'package:gxk_l10n/gxk_l10n.dart';
import 'package:gxk_module_membership/src/data/membership_mapper.dart';
import 'package:gxk_module_membership/src/presentation/l10n/membership_labels.dart';
import 'package:gxk_module_membership/src/presentation/state/membership_providers.dart';
import 'package:gxk_module_membership/src/presentation/widgets/membership_widgets.dart';
import 'package:gxk_ui/gxk_ui.dart';

/// `/me/orders` — paid order snapshot list (`GET /WechatPay/paidList`).
@RoutePage()
class OrdersPage extends ConsumerWidget {
  const OrdersPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final MembershipLabels labels = MembershipLabels.of(context);
    final Strings t = context.t;
    final AsyncValue<List<PaymentOrder>> orders = ref.watch(membershipPaidOrdersProvider);

    return MembershipScaffold(
      title: labels.orders,
      actions: <Widget>[
        IconButton(
          tooltip: t.common.retry,
          icon: const Icon(Icons.refresh_rounded),
          onPressed: () => ref.invalidate(membershipPaidOrdersProvider),
        ),
      ],
      child: MembershipLoginGate(
        child: LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final bool desktop = constraints.maxWidth >= 900;
            if (orders.isLoading) return GxkLoadingView(message: t.common.loading);
            if (orders.hasError) {
              return GxkErrorView(
                message: t.common.error,
                retryLabel: t.common.retry,
                onRetry: () => ref.invalidate(membershipPaidOrdersProvider),
              );
            }
            final List<PaymentOrder> items = orders.value ?? const <PaymentOrder>[];
            if (items.isEmpty) {
              return GxkEmptyView(message: labels.noOrders, icon: Icons.receipt_long_outlined);
            }
            final Widget list = ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: items.length,
              separatorBuilder: (BuildContext context, int index) => const SizedBox(height: 8),
              itemBuilder: (BuildContext context, int index) => _OrderTile(order: items[index]),
            );
            return desktop
                ? GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      mainAxisExtent: 104,
                      crossAxisSpacing: 10,
                      mainAxisSpacing: 10,
                    ),
                    itemCount: items.length,
                    itemBuilder: (BuildContext context, int index) =>
                        _OrderTile(order: items[index]),
                  )
                : list;
          },
        ),
      ),
    );
  }
}

class _OrderTile extends StatelessWidget {
  const _OrderTile({required this.order});

  final PaymentOrder order;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final MembershipLabels labels = MembershipLabels.of(context);
    final bool paid = isPaymentSuccess(order.status);
    final Color statusColor = paid ? Colors.green : theme.colorScheme.outline;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        leading: Icon(
          paid ? Icons.check_circle_outline_rounded : Icons.receipt_long_outlined,
          color: statusColor,
        ),
        title: Text(
          order.orderId,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          <String>[
            if (order.type.isNotEmpty) order.type,
            '${labels.amount}: ${order.amount.toStringAsFixed(2)}',
            '${labels.status}: ${order.status.isEmpty ? labels.unknown : order.status}',
            if (order.createdAt != null) _formatDate(order.createdAt!),
          ].join(' · '),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.outline),
        ),
      ),
    );
  }
}

String _formatDate(DateTime date) =>
    '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
