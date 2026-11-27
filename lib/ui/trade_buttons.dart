import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/lang.dart';
import '../core/theme/app_theme.dart';
import '../data/models.dart';
import '../state/providers.dart';
import 'screens/order_sheet.dart';
import 'widgets.dart';

/// The Sell and Buy pair for one share. Guests are sent to log in and then
/// brought back to [returnTo].
class TradeButtons extends ConsumerWidget {
  const TradeButtons({super.key, required this.quote, required this.returnTo});
  final Quote quote;
  final String returnTo;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.c;
    final signedIn = ref.watch(signedInProvider);
    final held = signedIn ? (ref.watch(portfolioProvider).value?.holdingFor(quote.code)?.quantity ?? 0) : 0;
    void login() => goToLogin(context, from: returnTo);

    return Row(children: [
      Expanded(
        child: OutlinedButton(
          onPressed: !signedIn
              ? login
              : held > 0
                  ? () => showOrderSheet(context, quote, OrderSide.sell)
                  : null,
          style: OutlinedButton.styleFrom(foregroundColor: c.down, side: BorderSide(color: !signedIn || held > 0 ? c.down : c.line)),
          child: Text(tr('Sell', 'বেচুন')),
        ),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: FilledButton(
          onPressed: signedIn ? () => showOrderSheet(context, quote, OrderSide.buy) : login,
          style: FilledButton.styleFrom(backgroundColor: c.up, foregroundColor: c.onAccent),
          child: Text(tr('Buy', 'কিনুন')),
        ),
      ),
    ]);
  }
}
