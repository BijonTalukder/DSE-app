import '../core/lang.dart';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/auth_gate.dart';
import '../state/providers.dart';
import '../core/api/api_client.dart';
import '../core/format.dart';
import '../core/glossary.dart';
import '../core/theme/app_theme.dart';
import '../data/models.dart';

/// ৳1,03,412.60 with the poisha part dimmed.
class MoneyText extends StatelessWidget {
  const MoneyText(this.value, {super.key, this.size = 28, this.weight = FontWeight.w500, this.hidden = false, this.color});
  final num? value;
  final double size;
  final FontWeight weight;
  final bool hidden;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    if (hidden) return Text('৳ ••••••', style: AppText.num(size, weight: weight, color: color ?? c.ink));
    final (whole, dec) = Fmt.takaParts(value);
    return Text.rich(
      TextSpan(children: [
        TextSpan(text: whole, style: AppText.num(size, weight: weight, color: color ?? c.ink)),
        TextSpan(text: dec, style: AppText.num(size, weight: weight, color: c.faint)),
      ]),
      maxLines: 1,
      overflow: TextOverflow.fade,
      softWrap: false,
    );
  }
}

/// ↑ 2.10% in green / ↓ 0.42% in red, with an arrow so it does not rely on colour.
class ChangeText extends StatelessWidget {
  const ChangeText({super.key, required this.percent, this.change, this.size = 12, this.showArrow = true});
  final num? percent;
  final num? change;
  final double size;
  final bool showArrow;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final p = percent ?? 0;
    final color = c.move(change ?? p);
    final arrow = !showArrow || p == 0 ? '' : (p > 0 ? '↑ ' : '↓ ');
    final text = change != null ? '${Fmt.change(change)} (${Fmt.pct(percent)})' : Fmt.pct(percent);
    return Text('$arrow$text', style: AppText.num(size, weight: FontWeight.w600, color: color), maxLines: 1);
  }
}

/// Rounded square with the stock code's first letters.
class StockBadge extends StatelessWidget {
  const StockBadge(this.code, {super.key, this.size = 40, this.circle = false});
  final String code;
  final double size;
  final bool circle;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final label = code.length <= 3 ? code : code.substring(0, 2);
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: c.card2,
        border: Border.all(color: c.line),
        borderRadius: circle ? null : BorderRadius.circular(size * 0.3),
        shape: circle ? BoxShape.circle : BoxShape.rectangle,
      ),
      child: Text(label, style: AppText.num(size * 0.28, weight: FontWeight.w700, color: c.ink)),
    );
  }
}

/// Tiny line chart with a fading fill underneath.
class Sparkline extends StatelessWidget {
  const Sparkline(this.values, {super.key, required this.color, this.height = 40, this.fill = true});
  final List<double> values;
  final Color color;
  final double height;
  final bool fill;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: height,
        width: double.infinity,
        child: CustomPaint(painter: _SparkPainter(values, color, fill)),
      );
}

class _SparkPainter extends CustomPainter {
  _SparkPainter(this.values, this.color, this.fill);
  final List<double> values;
  final Color color;
  final bool fill;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.length < 2) return;
    final lo = values.reduce(math.min);
    final hi = values.reduce(math.max);
    final span = (hi - lo).abs() < 1e-9 ? 1.0 : hi - lo;
    final path = Path();
    for (var i = 0; i < values.length; i++) {
      final x = i / (values.length - 1) * size.width;
      final y = size.height - ((values[i] - lo) / span) * (size.height * 0.85) - size.height * 0.075;
      i == 0 ? path.moveTo(x, y) : path.lineTo(x, y);
    }
    if (fill) {
      final area = Path.from(path)
        ..lineTo(size.width, size.height)
        ..lineTo(0, size.height)
        ..close();
      canvas.drawPath(
        area,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [color.withValues(alpha: 0.30), color.withValues(alpha: 0)],
          ).createShader(Offset.zero & size),
      );
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _SparkPainter old) => old.values != values || old.color != color;
}

class StockRow extends StatelessWidget {
  const StockRow({super.key, required this.quote, this.onTap, this.subtitle, this.trailingValue});
  final Quote quote;
  final VoidCallback? onTap;
  final String? subtitle;
  final num? trailingValue;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(children: [
          StockBadge(quote.code),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(quote.code, style: AppText.num(14, weight: FontWeight.w600, color: c.ink), maxLines: 1, overflow: TextOverflow.ellipsis),
              const SizedBox(height: 2),
              Text(subtitle ?? quote.name, style: TextStyle(fontSize: 12, color: c.muted), maxLines: 1, overflow: TextOverflow.ellipsis),
            ]),
          ),
          const SizedBox(width: 8),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text(trailingValue != null ? Fmt.taka(trailingValue) : Fmt.price(quote.ltp), style: AppText.num(14, weight: FontWeight.w600, color: c.ink)),
            const SizedBox(height: 3),
            ChangeText(percent: quote.changePercent, change: quote.change, size: 11.5, showArrow: false),
          ]),
        ]),
      ),
    );
  }
}

class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {super.key, this.action, this.onAction});
  final String title;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 4),
      child: Row(children: [
        Expanded(child: Text(title, style: TextStyle(fontSize: 13, color: c.muted, fontWeight: FontWeight.w500))),
        if (action != null)
          TextButton(
            onPressed: onAction,
            style: TextButton.styleFrom(minimumSize: const Size(48, 40), padding: const EdgeInsets.symmetric(horizontal: 8)),
            child: Text('$action ›', style: TextStyle(fontSize: 13, color: c.ink)),
          ),
      ]),
    );
  }
}

class CircleIconButton extends StatelessWidget {
  const CircleIconButton({super.key, required this.icon, required this.onPressed, this.tooltip, this.filled = false, this.badge = false, this.color});
  final IconData icon;
  final VoidCallback? onPressed;
  final String? tooltip;
  final bool filled, badge;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Tooltip(
      message: tooltip ?? '',
      child: Material(
        color: filled ? c.accent : c.card,
        shape: CircleBorder(side: filled ? BorderSide.none : BorderSide(color: c.line)),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onPressed,
          child: SizedBox(
            width: 44,
            height: 44,
            child: Stack(alignment: Alignment.center, children: [
              Icon(icon, size: 20, color: color ?? (filled ? c.onAccent : c.ink)),
              if (badge) Positioned(top: 10, right: 11, child: Container(width: 7, height: 7, decoration: BoxDecoration(color: c.down, shape: BoxShape.circle))),
            ]),
          ),
        ),
      ),
    );
  }
}

class Pill extends StatelessWidget {
  const Pill(this.child, {super.key, this.color, this.textColor});
  final Widget child;
  final Color? color;
  final Color? textColor;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: color ?? c.card2, borderRadius: BorderRadius.circular(999)),
      child: DefaultTextStyle.merge(style: TextStyle(fontSize: 12, color: textColor ?? c.ink, fontWeight: FontWeight.w500), child: child),
    );
  }
}

class MarketStatusPill extends StatelessWidget {
  const MarketStatusPill(this.status, {super.key});
  final MarketStatus? status;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final open = status?.isOpen ?? false;
    String label;
    if (status == null) {
      label = '…';
    } else if (open) {
      label = tr('Market open', 'বাজার খোলা');
    } else {
      final o = status!.opensAt;
      label = o == null ? tr('Market closed', 'বাজার বন্ধ') : tr('Closed · opens ${_dayName(o)} ${Fmt.time(o)}', 'বন্ধ · খুলবে ${_dayName(o)} ${Fmt.time(o)}');
    }
    return Semantics(
      label: label,
      child: Pill(Row(mainAxisSize: MainAxisSize.min, children: [
        Container(width: 7, height: 7, decoration: BoxDecoration(color: open ? c.up : c.faint, shape: BoxShape.circle)),
        const SizedBox(width: 6),
        Flexible(child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis)),
      ])),
    );
  }

  static String _dayName(DateTime d) {
    final names = [tr('Mon', 'সোম'), tr('Tue', 'মঙ্গল'), tr('Wed', 'বুধ'), tr('Thu', 'বৃহস্পতি'), tr('Fri', 'শুক্র'), tr('Sat', 'শনি'), tr('Sun', 'রবি')];
    final l = d.toUtc().add(const Duration(hours: 6));
    final now = DateTime.now().toUtc().add(const Duration(hours: 6));
    if (l.year == now.year && l.month == now.month && l.day == now.day) return tr('today', 'আজ');
    return tr(names[l.weekday - 1], '${names[l.weekday - 1]}বার');
  }
}

/// Dotted-underlined term that explains itself when tapped.
class GlossaryLabel extends StatelessWidget {
  const GlossaryLabel(this.term, {super.key, this.onExplain, this.highlight = false});
  final String term;
  final void Function(String term, String meaning)? onExplain;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final meaning = glossary[term];
    final style = TextStyle(
      fontSize: 12,
      color: highlight ? c.gold : c.muted,
      decoration: meaning != null ? TextDecoration.underline : null,
      decorationStyle: TextDecorationStyle.dotted,
      decorationColor: highlight ? c.gold : c.faint,
    );
    if (meaning == null) return Text(term, style: style);
    return Semantics(
      button: true,
      hint: tr('Show meaning', 'মানে দেখুন'),
      child: InkWell(
        onTap: () {
          HapticFeedback.selectionClick();
          if (onExplain != null) {
            onExplain!(term, meaning);
          } else {
            showTip(context, term, meaning);
          }
        },
        child: Padding(padding: const EdgeInsets.symmetric(vertical: 4), child: Text(term, style: style)),
      ),
    );
  }
}

void showTip(BuildContext context, String term, String meaning) {
  final c = context.c;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      backgroundColor: c.card2,
      content: TipCard(term: term, meaning: meaning, plain: true),
      duration: const Duration(seconds: 6),
    ));
}

class TipCard extends StatelessWidget {
  const TipCard({super.key, required this.term, required this.meaning, this.plain = false});
  final String term, meaning;
  final bool plain;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final content = Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Icon(Icons.lightbulb_outline_rounded, size: 18, color: c.gold),
      const SizedBox(width: 10),
      Expanded(
        child: Text.rich(TextSpan(children: [
          TextSpan(text: tr('What is $term? ', '$term কী? '), style: TextStyle(fontWeight: FontWeight.w600, color: c.ink)),
          TextSpan(text: meaning, style: TextStyle(color: c.muted)),
        ]), style: const TextStyle(fontSize: 13, height: 1.5)),
      ),
    ]);
    if (plain) return content;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: c.card, border: Border.all(color: c.line), borderRadius: BorderRadius.circular(16)),
      child: content,
    );
  }
}

/// Loading / error / empty / data for an [AsyncValue], with pull-to-retry.
class AsyncView<T> extends StatelessWidget {
  const AsyncView({super.key, required this.value, required this.data, this.onRetry, this.isEmpty, this.empty, this.loading});
  final AsyncValue<T> value;
  final Widget Function(T data) data;
  final VoidCallback? onRetry;
  final bool Function(T data)? isEmpty;
  final Widget? empty;
  final Widget? loading;

  @override
  Widget build(BuildContext context) {
    // Keep showing old data while a refresh is in flight.
    if (value.hasValue) {
      final v = value.requireValue;
      if (isEmpty != null && isEmpty!(v) && empty != null) return empty!;
      return data(v);
    }
    if (value.hasError) return ErrorPanel(error: value.error!, onRetry: onRetry);
    return loading ?? const LoadingPanel();
  }
}

class LoadingPanel extends StatelessWidget {
  const LoadingPanel({super.key, this.rows = 4});
  final int rows;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Semantics(
      label: tr('Loading', 'লোড হচ্ছে'),
      child: Column(
        children: List.generate(rows, (i) => Container(
              height: 56,
              margin: const EdgeInsets.symmetric(vertical: 6),
              decoration: BoxDecoration(color: c.card, borderRadius: BorderRadius.circular(16)),
            )),
      ),
    );
  }
}

class ErrorPanel extends StatelessWidget {
  const ErrorPanel({super.key, required this.error, this.onRetry});
  final Object error;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final msg = error is ApiException ? (error as ApiException).message : tr('Something went wrong. Please try again.', 'কিছু একটা ভুল হয়েছে। আবার চেষ্টা করুন।');
    final offline = error is ApiException && (error as ApiException).isNetwork;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: c.card, border: Border.all(color: c.line), borderRadius: BorderRadius.circular(20)),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Icon(offline ? Icons.wifi_off_rounded : Icons.error_outline_rounded, color: c.muted, size: 28),
        const SizedBox(height: 10),
        Text(msg, textAlign: TextAlign.center, style: TextStyle(color: c.muted, fontSize: 14)),
        if (onRetry != null) ...[
          const SizedBox(height: 14),
          OutlinedButton(onPressed: onRetry, style: OutlinedButton.styleFrom(minimumSize: const Size(140, 44)), child: Text(tr('Try again', 'আবার চেষ্টা করুন'))),
        ],
      ]),
    );
  }
}

class EmptyPanel extends StatelessWidget {
  const EmptyPanel({super.key, required this.icon, required this.title, required this.body, this.action, this.onAction});
  final IconData icon;
  final String title, body;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      decoration: BoxDecoration(color: c.card, border: Border.all(color: c.line), borderRadius: BorderRadius.circular(20)),
      child: Column(children: [
        Icon(icon, color: c.muted, size: 28),
        const SizedBox(height: 10),
        Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600), textAlign: TextAlign.center),
        const SizedBox(height: 4),
        Text(body, style: TextStyle(color: c.muted, fontSize: 13), textAlign: TextAlign.center),
        if (action != null) ...[
          const SizedBox(height: 14),
          FilledButton(onPressed: onAction, style: FilledButton.styleFrom(minimumSize: const Size(160, 46)), child: Text(action!)),
        ],
      ]),
    );
  }
}

class KpiTile extends StatelessWidget {
  const KpiTile({super.key, required this.label, required this.value, this.color});
  final String label, value;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(color: c.card, border: Border.all(color: c.line), borderRadius: BorderRadius.circular(18)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, color: c.muted)),
        const SizedBox(height: 4),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(value, style: AppText.num(17, weight: FontWeight.w600, color: color ?? c.ink)),
        ),
      ]),
    );
  }
}

/// Pill-shaped segmented control used for chart ranges and periods.
class Segmented<T> extends StatelessWidget {
  const Segmented({super.key, required this.options, required this.value, required this.onChanged});
  final List<(T, String)> options;
  final T value;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(color: c.card, border: Border.all(color: c.line), borderRadius: BorderRadius.circular(999)),
      child: Row(
        children: options.map((o) {
          final on = o.$1 == value;
          return Expanded(
            child: Semantics(
              selected: on,
              button: true,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  HapticFeedback.selectionClick();
                  onChanged(o.$1);
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  height: 36,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: on ? c.accent : Colors.transparent, borderRadius: BorderRadius.circular(999)),
                  child: Text(o.$2, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: on ? c.onAccent : c.muted)),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

/// Drag the knob to the end to confirm. Prevents accidental one-tap orders.
class SlideToConfirm extends StatefulWidget {
  const SlideToConfirm({super.key, required this.label, required this.onConfirmed, this.enabled = true, this.busy = false, this.color});
  final String label;
  final Future<void> Function() onConfirmed;
  final bool enabled, busy;
  final Color? color;

  @override
  State<SlideToConfirm> createState() => _SlideToConfirmState();
}

class _SlideToConfirmState extends State<SlideToConfirm> {
  double _dx = 0;
  static const _knob = 48.0;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final color = widget.color ?? c.up;
    return LayoutBuilder(builder: (context, box) {
      final max = box.maxWidth - _knob - 8;
      final progress = max <= 0 ? 0.0 : (_dx / max).clamp(0.0, 1.0);
      return Semantics(
        button: true,
        enabled: widget.enabled,
        label: widget.label,
        onTap: widget.enabled && !widget.busy ? () => widget.onConfirmed() : null,
        child: Container(
          height: 56,
          decoration: BoxDecoration(color: c.card2, border: Border.all(color: c.line), borderRadius: BorderRadius.circular(999)),
          child: Stack(children: [
            Center(
              child: Opacity(
                opacity: 1 - progress * 0.8,
                child: widget.busy
                    ? SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2, color: c.ink))
                    : Text(widget.label, style: TextStyle(color: widget.enabled ? c.ink : c.faint, fontWeight: FontWeight.w600, fontSize: 14)),
              ),
            ),
            Positioned(
              left: 4 + _dx,
              top: 3,
              child: GestureDetector(
                onHorizontalDragUpdate: !widget.enabled || widget.busy ? null : (d) => setState(() => _dx = (_dx + d.delta.dx).clamp(0, max)),
                onHorizontalDragEnd: !widget.enabled || widget.busy
                    ? null
                    : (_) async {
                        if (_dx >= max * 0.85) {
                          setState(() => _dx = max);
                          HapticFeedback.mediumImpact();
                          await widget.onConfirmed();
                        }
                        if (mounted) setState(() => _dx = 0);
                      },
                child: Container(
                  width: _knob,
                  height: _knob,
                  decoration: BoxDecoration(color: widget.enabled ? color : c.faint, shape: BoxShape.circle),
                  child: Icon(Icons.arrow_forward_rounded, color: context.c.onAccent),
                ),
              ),
            ),
          ]),
        ),
      );
    });
  }
}

/// Number pad so the system keyboard never covers the order summary.
class NumPad extends StatelessWidget {
  const NumPad({super.key, required this.onDigit, required this.onBackspace});
  final ValueChanged<int> onDigit;
  final VoidCallback onBackspace;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    Widget key(Widget child, VoidCallback onTap, String label) => Expanded(
          child: Semantics(
            button: true,
            label: label,
            excludeSemantics: true,
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () {
                HapticFeedback.selectionClick();
                onTap();
              },
              child: SizedBox(height: 48, child: Center(child: child)),
            ),
          ),
        );
    Widget digit(int d) => key(Text(Fmt.digits('$d'), style: AppText.num(20, weight: FontWeight.w500, color: c.ink)), () => onDigit(d), '$d');
    return Column(children: [
      for (final row in const [[1, 2, 3], [4, 5, 6], [7, 8, 9]]) Row(children: row.map(digit).toList()),
      Row(children: [
        const Expanded(child: SizedBox()),
        digit(0),
        key(Icon(Icons.backspace_outlined, color: c.ink, size: 20), onBackspace, tr('Delete', 'মুছুন')),
      ]),
    ]);
  }
}

void showMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

String errorText(Object e) => e is ApiException ? e.message : tr('Something went wrong. Please try again.', 'কিছু একটা ভুল হয়েছে। আবার চেষ্টা করুন।');

/// Opens login (or registration), and comes back to [from] afterwards.
void goToLogin(BuildContext context, {String? from, bool register = false}) =>
    context.go(authLocation(register ? '/register' : '/login', from));

/// Shown to guests where the content belongs to an account.
class GuestPanel extends StatelessWidget {
  const GuestPanel({super.key, required this.from, this.title});
  final String from;
  final String? title;

  @override
  Widget build(BuildContext context) => Column(children: [
        EmptyPanel(
          icon: Icons.account_circle_outlined,
          title: title ?? tr('You are browsing as a guest', 'আপনি অতিথি হিসেবে দেখছেন'),
          body: tr('Create an account to get ৳1,00,000 virtual money. Trade shares and climb the leaderboard.', 'অ্যাকাউন্ট খুললে পাবেন ৳১,০০,০০০ ভার্চুয়াল টাকা। শেয়ার কেনাবেচা করুন আর লিডারবোর্ডে উঠে আসুন।'),
          action: tr('Create account', 'অ্যাকাউন্ট খুলুন'),
          onAction: () => goToLogin(context, from: from, register: true),
        ),
        const SizedBox(height: 8),
        TextButton(onPressed: () => goToLogin(context, from: from), child: Text(tr('Log in to an existing account', 'আগের অ্যাকাউন্টে লগইন'))),
      ]);
}

/// Switches between English and Bangla. Shown where guests can reach it.
class LanguageButton extends ConsumerWidget {
  const LanguageButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bangla = ref.watch(settingsProvider.select((s) => s.bangla));
    return TextButton.icon(
      onPressed: () => ref.read(settingsProvider.notifier).setBangla(!bangla),
      icon: const Icon(Icons.translate_rounded, size: 18),
      // Each label is written in the language it switches to.
      label: Text(bangla ? 'English' : 'বাংলা'),
    );
  }
}
