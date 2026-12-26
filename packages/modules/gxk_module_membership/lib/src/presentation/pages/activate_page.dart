import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gxk_contracts/gxk_contracts.dart';
import 'package:gxk_module_membership/src/presentation/l10n/membership_labels.dart';
import 'package:gxk_module_membership/src/presentation/state/membership_providers.dart';
import 'package:gxk_module_membership/src/presentation/widgets/membership_widgets.dart';

/// `/membership/activate` — one-time activation code redemption (`XXXX-XXXX-XXXX`).
@RoutePage()
class ActivatePage extends ConsumerWidget {
  const ActivatePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final MembershipLabels labels = MembershipLabels.of(context);
    final MembershipActionState<RedeemResult> state = ref.watch(
      membershipActivateControllerProvider,
    );
    final ActivateController controller = ref.read(membershipActivateControllerProvider.notifier);
    final TextEditingController input = ref.watch(_activationInputProvider);
    final String formatted = _formatCode(input.text);

    return MembershipScaffold(
      title: labels.activate,
      child: MembershipLoginGate(
        child: LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final bool desktop = constraints.maxWidth >= 760;
            final Widget form = Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Text(labels.activateHint),
                const SizedBox(height: 14),
                TextField(
                  controller: input,
                  maxLength: 14,
                  textCapitalization: TextCapitalization.characters,
                  style: const TextStyle(letterSpacing: 1.5),
                  decoration: InputDecoration(
                    labelText: labels.activateCode,
                    hintText: 'XXXX-XXXX-XXXX',
                    border: const OutlineInputBorder(),
                    prefixIcon: const Icon(Icons.vpn_key_outlined),
                    helperText: formatted,
                  ),
                  onChanged: (String value) {
                    final String next = _formatCode(value);
                    if (next != value) {
                      input.value = TextEditingValue(
                        text: next,
                        selection: TextSelection.collapsed(offset: next.length),
                      );
                    }
                  },
                ),
                const SizedBox(height: 12),
                if (state.errorMessage != null)
                  MembershipMessageBanner(message: state.errorMessage!),
                if (state.data != null)
                  MembershipMessageBanner(
                    message:
                        '${labels.redeemSuccess} (+${state.data!.days} ${labels.continuousDays})',
                    isError: false,
                  ),
                const SizedBox(height: 4),
                FilledButton.icon(
                  onPressed: state.submitting ? null : () => controller.redeem(input.text),
                  icon: const Icon(Icons.card_giftcard_outlined),
                  label: Text(state.submitting ? labels.redeeming : labels.redeem),
                ),
              ],
            );
            return Center(
              child: SizedBox(
                width: desktop ? 460 : double.infinity,
                child: Card(
                  child: Padding(padding: const EdgeInsets.all(20), child: form),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

final _activationInputProvider =
    NotifierProvider<TextEditingControllerNotifier, TextEditingController>(
      TextEditingControllerNotifier.new,
    );

/// Keeps a single [TextEditingController] scoped to the activated page.
class TextEditingControllerNotifier extends Notifier<TextEditingController> {
  @override
  TextEditingController build() {
    final TextEditingController controller = TextEditingController();
    ref.onDispose(controller.dispose);
    return controller;
  }
}

String _formatCode(String raw) {
  final String cleaned = raw.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');
  final StringBuffer buffer = StringBuffer();
  for (int i = 0; i < cleaned.length && i < 12; i++) {
    if (i > 0 && i % 4 == 0) buffer.write('-');
    buffer.write(cleaned[i]);
  }
  return buffer.toString();
}
