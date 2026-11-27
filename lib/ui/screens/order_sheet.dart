import '../../core/lang.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models.dart';
import '../../data/repository.dart';
import '../../state/providers.dart';
import '../widgets.dart';

/// Brokerage rate used for the preview. The server charges the real fee.
const double kFeeRate = 0.005;

Future<void> showOrderSheet(BuildContext context, Quote quote, OrderSide side) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    // Over the bottom menu too, when opened from the Chart tab.
    useRootNavigator: true,
    builder: (_) => OrderSheet(quote: quote, side: side),
  );
}

class OrderSheet extends ConsumerStatefulWidget {
  const OrderSheet({super.key, required this.quote, required this.side});
  final Quote quote;
  final OrderSide side;

  @override
  ConsumerState<OrderSheet> createState() => _OrderSheetState();
}

class _OrderSheetState extends ConsumerState<OrderSheet> {
  String _qty = '';
  bool _busy = false;
  String? _error;
  // One key per sheet: a double submit or a retry after a timeout never buys twice.
  final String _idempotencyKey = Repository.newIdempotencyKey();

  bool get _buy => widget.side == OrderSide.buy;
  int get _quantity => int.tryParse(_qty) ?? 0;
  double get _price => widget.quote.ltp ?? 0;

  double _round(double v) => (v * 100).roundToDouble() / 100;
  double get _gross => _round(_price * _quantity);
  double get _fee => _round(_gross * kFeeRate);
  double get _net => _buy ? _round(_gross + _fee) : _round(_gross - _fee);

  int _maxQty(double cash, int held) {
    if (!_buy) return held;
    if (_price <= 0) return 0;
    return (cash / (_price * (1 + kFeeRate))).floor();
  }

  void _setQty(int q) => setState(() {
        _qty = q <= 0 ? '' : '$q';
        _error = null;
      });

  Future<void> _submit() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final result = await ref.read(repositoryProvider).placeOrder(
            code: widget.quote.code,
            side: widget.side,
            quantity: _quantity,
            idempotencyKey: _idempotencyKey,
          );
      refreshAfterTrade(ref, widget.quote.code);
      if (!mounted) return;
      final o = result.order;
      if (o.isRejected) {
        setState(() => _error = serverText(o.rejectMessage ?? result.message));
        return;
      }
      HapticFeedback.heavyImpact();
      Navigator.of(context).pop();
      await showOrderResult(context, o);
    } catch (e) {
      if (mounted) setState(() => _error = errorText(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final portfolio = ref.watch(portfolioProvider).value;
    final cash = portfolio?.summary.cash ?? 0;
    final held = portfolio?.holdingFor(widget.quote.code)?.quantity ?? 0;
    final max = _maxQty(cash, held);

    String? problem;
    if (_quantity > 0 && _buy && _net > cash) problem = tr('Not enough balance. You can buy up to ${Fmt.integer(max)} shares.', 'ব্যালান্স যথেষ্ট নয়। সর্বোচ্চ ${Fmt.integer(max)}টা কিনতে পারবেন।');
    if (_quantity > 0 && !_buy && _quantity > held) problem = tr('You have ${Fmt.integer(held)} shares.', 'আপনার কাছে ${Fmt.integer(held)}টা শেয়ার আছে।');
    final canSubmit = _quantity > 0 && problem == null && _price > 0;

    final presets = _buy
        ? <(String, int)>[
            ('৳10K', (10000 / (_price * (1 + kFeeRate))).floor()),
            ('৳25K', (25000 / (_price * (1 + kFeeRate))).floor()),
            ('৳50K', (50000 / (_price * (1 + kFeeRate))).floor()),
            (tr('Max', 'সর্বোচ্চ'), max),
          ]
        : <(String, int)>[(tr('25%', '২৫%'), (held * 0.25).floor()), (tr('50%', '৫০%'), (held * 0.5).floor()), (tr('All', 'সব'), held)];

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
      child: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            StockBadge(widget.quote.code, size: 40),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(tr('${widget.side.bn} ${widget.quote.code}', '${widget.quote.code} ${widget.side.bn}'), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
                Text(tr('Market price ৳${Fmt.price(_price)}', 'মার্কেট দাম ৳${Fmt.price(_price)}'), style: AppText.num(12, weight: FontWeight.w500, color: c.muted)),
              ]),
            ),
          ]),
          const SizedBox(height: 16),
          Semantics(
            liveRegion: true,
            label: tr('$_quantity shares', '$_quantity টি শেয়ার'),
            child: Column(children: [
              Text(_qty.isEmpty ? Fmt.digits('0') : Fmt.digits(_qty), style: AppText.num(44, weight: FontWeight.w500, color: _qty.isEmpty ? c.faint : c.ink)),
              Text(_buy ? tr('Shares to buy', 'শেয়ার কিনবেন') : tr('Shares to sell · you have ${Fmt.integer(held)}', 'শেয়ার বেচবেন · আছে ${Fmt.integer(held)}টা'), style: TextStyle(fontSize: 12.5, color: c.muted)),
            ]),
          ),
          const SizedBox(height: 12),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            children: presets.map((p) {
              final on = p.$2 > 0 && p.$2 == _quantity;
              return ChoiceChip(
                label: Text(p.$1),
                selected: on,
                showCheckmark: false,
                onSelected: p.$2 > 0 ? (_) => _setQty(p.$2) : null,
                labelStyle: AppText.num(12, color: on ? c.onAccent : c.muted),
                selectedColor: c.accent,
                backgroundColor: c.card,
                side: BorderSide(color: on ? c.accent : c.line),
                shape: const StadiumBorder(),
              );
            }).toList(),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
            decoration: BoxDecoration(border: Border.all(color: c.line), borderRadius: BorderRadius.circular(16)),
            child: Column(children: [
              _line(context, Text(Fmt.digits(tr('$_quantity × ৳${Fmt.price(_price)}', '$_quantity × ৳${Fmt.price(_price)}')), style: TextStyle(color: c.muted, fontSize: 13)), Fmt.taka(_gross)),
              _line(context, GlossaryLabel(tr('Brokerage fee', 'ব্রোকারেজ ফি')), '${_buy ? '+' : '−'} ${Fmt.taka(_fee)}'),
              _line(context, Text(_buy ? tr('Total cost', 'মোট খরচ') : tr('You receive', 'আপনি পাবেন'), style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)), Fmt.taka(_net), bold: true),
              _line(
                context,
                Text(_buy ? tr('Balance after buying', 'কেনার পর ব্যালান্স') : tr('Balance after selling', 'বেচার পর ব্যালান্স'), style: TextStyle(color: c.muted, fontSize: 13)),
                Fmt.taka(_buy ? cash - _net : cash + _net),
                last: true,
              ),
            ]),
          ),
          if (problem != null || _error != null) ...[
            const SizedBox(height: 10),
            Text(problem ?? _error!, style: TextStyle(color: c.down, fontSize: 13), textAlign: TextAlign.center),
          ],
          const SizedBox(height: 8),
          NumPad(
            onDigit: (d) {
              if (_qty.length >= 7 || (_qty.isEmpty && d == 0)) return;
              setState(() {
                _qty += '$d';
                _error = null;
              });
            },
            onBackspace: () => setState(() => _qty = _qty.isEmpty ? '' : _qty.substring(0, _qty.length - 1)),
          ),
          const SizedBox(height: 10),
          SlideToConfirm(
            label: _buy ? tr('Slide to buy', 'স্লাইড করে কিনুন') : tr('Slide to sell', 'স্লাইড করে বেচুন'),
            color: _buy ? c.up : c.down,
            enabled: canSubmit,
            busy: _busy,
            onConfirmed: _submit,
          ),
          const SizedBox(height: 8),
          Text(tr('The server sets the price, at the market rate when the order fills.', 'দাম ঠিক করে সার্ভার, অর্ডার পূরণের সময়ের আসল বাজারদরে।'),
              style: TextStyle(fontSize: 11.5, color: c.muted), textAlign: TextAlign.center),
        ]),
      ),
    );
  }

  Widget _line(BuildContext context, Widget label, String value, {bool bold = false, bool last = false}) {
    final c = context.c;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(border: last ? null : Border(bottom: BorderSide(color: c.line))),
      child: Row(children: [
        Expanded(child: Align(alignment: Alignment.centerLeft, child: label)),
        Text(value, style: AppText.num(bold ? 15 : 13, weight: bold ? FontWeight.w700 : FontWeight.w600, color: c.ink)),
      ]),
    );
  }
}

/// Confirmation after a filled or queued order, with what it means.
Future<void> showOrderResult(BuildContext context, Order o) {
  return showModalBottomSheet(
    context: context,
    builder: (ctx) {
      final c = ctx.c;
      final pending = o.isPending;
      final buy = o.side == OrderSide.buy;
      return Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(color: pending ? c.goldBg : c.upBg, shape: BoxShape.circle),
            child: Icon(pending ? Icons.schedule_rounded : Icons.check_rounded, color: pending ? c.gold : c.up, size: 32),
          ),
          const SizedBox(height: 16),
          Text(pending ? tr('Order is pending', 'অর্ডার অপেক্ষায় আছে') : (buy ? tr('Bought', 'কেনা হয়েছে') : tr('Sold', 'বেচা হয়েছে')),
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          Text(
            pending
                ? tr('The market is closed. ${Fmt.integer(o.quantity)} ${o.stockCode} will be ${buy ? 'bought' : 'sold'} at the first price when it opens. You can view or cancel it in the Account tab under Orders.', 'বাজার এখন বন্ধ। ${Fmt.integer(o.quantity)}টা ${o.stockCode} বাজার খুললে প্রথম দামে ${buy ? 'কেনা' : 'বেচা'} হবে। অ্যাকাউন্টের "অর্ডার" ট্যাবে দেখতে বা বাতিল করতে পারবেন।')
                : tr('${Fmt.integer(o.quantity)} ${o.stockCode} at ৳${Fmt.price(o.fillPrice)}. Fee ${Fmt.taka(o.fee)}, total ${Fmt.taka(o.netAmount)}.', '${Fmt.integer(o.quantity)}টা ${o.stockCode} ৳${Fmt.price(o.fillPrice)} দরে। ফি ${Fmt.taka(o.fee)}, মোট ${Fmt.taka(o.netAmount)}।'),
            textAlign: TextAlign.center,
            style: TextStyle(color: c.muted, fontSize: 14, height: 1.5),
          ),
          if (o.realizedPnL != null) ...[
            const SizedBox(height: 10),
            Text(tr('This sale made a ${o.realizedPnL! >= 0 ? 'profit' : 'loss'} of ${Fmt.taka(o.realizedPnL!.abs())}', 'এই বিক্রিতে ${o.realizedPnL! >= 0 ? 'লাভ' : 'ক্ষতি'} ${Fmt.taka(o.realizedPnL!.abs())}'),
                style: AppText.num(15, color: c.move(o.realizedPnL))),
          ],
          const SizedBox(height: 20),
          FilledButton(onPressed: () => Navigator.pop(ctx), child: Text(tr('OK', 'ঠিক আছে'))),
        ]),
      );
    },
  );
}
