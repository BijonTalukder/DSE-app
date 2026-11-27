import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/format.dart';
import '../core/lang.dart';
import '../core/theme/app_theme.dart';
import '../data/models.dart';
import '../state/providers.dart';
import 'widgets.dart';

const chartRanges = [('1D', '1D'), ('1W', '1W'), ('1M', '1M'), ('3M', '3M'), ('1Y', '1Y')];

/// More candles than this are too thin to read on a phone.
const _maxCandles = 40;

/// Merges neighbouring points so at most [_maxCandles] remain. Intraday ticks
/// carry only a price, so each candle opens where the previous one closed.
/// Their volume is not additive and is left out.
List<ChartPoint> toCandles(List<ChartPoint> points, {required bool ticks}) {
  if (points.isEmpty) return const [];
  final size = (points.length / _maxCandles).ceil();
  final out = <ChartPoint>[];
  var previousClose = points.first.c;
  for (var i = 0; i < points.length; i += size) {
    final group = points.sublist(i, math.min(i + size, points.length));
    final open = ticks ? previousClose : group.first.o;
    var high = open, low = open;
    var volume = 0;
    for (final p in group) {
      high = math.max(high, ticks ? p.c : p.h);
      low = math.min(low, ticks ? p.c : p.l);
      volume += p.v;
    }
    previousClose = group.last.c;
    out.add(ChartPoint(t: group.last.t, o: open, h: high, l: low, c: previousClose, v: ticks ? 0 : volume));
  }
  return out;
}

/// Candlestick chart with volume. Tap or drag to read one candle.
class CandleChart extends ConsumerStatefulWidget {
  const CandleChart({super.key, required this.code, required this.range, this.height = 280});
  final String code, range;
  final double height;

  @override
  ConsumerState<CandleChart> createState() => _CandleChartState();
}

class _CandleChartState extends ConsumerState<CandleChart> {
  int? _selected;

  @override
  void didUpdateWidget(CandleChart old) {
    super.didUpdateWidget(old);
    if (old.code != widget.code || old.range != widget.range) _selected = null;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final range = widget.range;
    final async = ref.watch(candlesProvider((code: widget.code, range: range)));
    final muted = TextStyle(color: c.muted, fontSize: 13);
    return SizedBox(
      height: widget.height,
      child: async.when(
        loading: () => Center(child: CircularProgressIndicator(strokeWidth: 2, color: c.muted)),
        error: (e, _) => Center(child: Text(errorText(e), style: muted, textAlign: TextAlign.center)),
        data: (data) {
          final ticks = data.interval == 'tick';
          final candles = toCandles(data.points, ticks: ticks);
          if (candles.length < 2) {
            return Center(
              child: Text(
                range == '1D'
                    ? tr("Today's chart is not ready yet.", 'আজকের দিনের চার্ট এখনও তৈরি হয়নি।')
                    : tr('Not enough prices for this period.', 'এই সময়ের যথেষ্ট দাম নেই।'),
                style: muted,
              ),
            );
          }
          final shown = candles[math.min(_selected ?? candles.length - 1, candles.length - 1)];
          final when = ticks ? Fmt.time(shown.t) : Fmt.date(shown.t);
          return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                '$when   O ${Fmt.price(shown.o)}   H ${Fmt.price(shown.h)}   L ${Fmt.price(shown.l)}   C ${Fmt.price(shown.c)}',
                style: AppText.num(11.5, color: c.muted),
              ),
            ),
            const SizedBox(height: 6),
            Expanded(
              child: Semantics(
                label: tr('Price chart, $range: ${Fmt.price(candles.first.o)} to ${Fmt.price(candles.last.c)}',
                    'দামের চার্ট, $range: ${Fmt.price(candles.first.o)} থেকে ${Fmt.price(candles.last.c)}'),
                child: LayoutBuilder(builder: (context, box) {
                  void select(Offset at) {
                    final width = box.maxWidth - _CandlePainter.axisWidth;
                    final i = (at.dx / width * candles.length).floor().clamp(0, candles.length - 1);
                    if (i != _selected) setState(() => _selected = i);
                  }

                  return GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTapDown: (d) => select(d.localPosition),
                    onHorizontalDragUpdate: (d) => select(d.localPosition),
                    child: CustomPaint(
                      size: Size.infinite,
                      painter: _CandlePainter(candles: candles, colors: c, selected: _selected),
                    ),
                  );
                }),
              ),
            ),
          ]);
        },
      ),
    );
  }
}

class _CandlePainter extends CustomPainter {
  _CandlePainter({required this.candles, required this.colors, this.selected});
  final List<ChartPoint> candles;
  final AppColors colors;
  final int? selected;

  /// Room on the right for price labels.
  static const axisWidth = 54.0;

  @override
  void paint(Canvas canvas, Size size) {
    final width = size.width - axisWidth;
    final maxVolume = candles.fold<int>(0, (m, p) => math.max(m, p.v));
    final volumeHeight = maxVolume > 0 ? size.height * 0.2 : 0.0;
    final priceHeight = size.height - volumeHeight - (maxVolume > 0 ? 8 : 0);
    var high = candles.map((p) => p.h).reduce(math.max);
    var low = candles.map((p) => p.l).reduce(math.min);
    if (high == low) {
      high += high * 0.01 + 0.01;
      low -= low * 0.01 + 0.01;
    }
    double y(double price) => 6 + (high - price) / (high - low) * (priceHeight - 12);

    final grid = Paint()
      ..color = colors.line
      ..strokeWidth = 1;
    for (final price in [high, (high + low) / 2, low]) {
      canvas.drawLine(Offset(0, y(price)), Offset(width, y(price)), grid);
      final label = TextPainter(
        text: TextSpan(text: Fmt.price(price), style: AppText.num(10, color: colors.muted)),
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: axisWidth - 4);
      label.paint(canvas, Offset(width + 4, y(price) - label.height / 2));
    }

    final slot = width / candles.length;
    final body = math.max(2.0, math.min(10.0, slot * 0.65));
    for (var i = 0; i < candles.length; i++) {
      final p = candles[i];
      final x = slot * i + slot / 2;
      final color = p.c >= p.o ? colors.up : colors.down;
      final paint = Paint()
        ..color = color
        ..strokeWidth = 1;
      if (i == selected) {
        canvas.drawLine(Offset(x, 0), Offset(x, size.height), Paint()..color = colors.muted);
      }
      canvas.drawLine(Offset(x, y(p.h)), Offset(x, y(p.l)), paint);
      final top = y(math.max(p.o, p.c));
      final bottom = math.max(y(math.min(p.o, p.c)), top + 1.5);
      canvas.drawRect(Rect.fromLTRB(x - body / 2, top, x + body / 2, bottom), paint);
      if (maxVolume > 0) {
        final h = p.v / maxVolume * volumeHeight;
        canvas.drawRect(Rect.fromLTWH(x - body / 2, size.height - h, body, h), Paint()..color = color.withValues(alpha: 0.45));
      }
    }
  }

  @override
  bool shouldRepaint(_CandlePainter old) => old.candles != candles || old.selected != selected || old.colors != colors;
}
