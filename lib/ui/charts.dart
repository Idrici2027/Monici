import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../utils/format.dart';
import 'theme.dart';

class DonutPainter extends CustomPainter {
  final int income;
  final int expense;
  final double stroke;

  DonutPainter(this.income, this.expense, {this.stroke = 16.0});

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(
      stroke / 2,
      stroke / 2,
      size.width - stroke,
      size.height - stroke,
    );
    final base = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..color = const Color(0xFFE0E0E0);
    canvas.drawArc(rect, 0, 2 * math.pi, false, base);

    final total = income + expense;
    if (total <= 0) return;
    final incSweep = 2 * math.pi * income / total;
    final expSweep = 2 * math.pi - incSweep;
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;
    if (income > 0) {
      p.color = kIncome;
      canvas.drawArc(rect, -math.pi / 2, incSweep, false, p);
    }
    if (expense > 0) {
      p.color = kExpense;
      canvas.drawArc(rect, -math.pi / 2 + incSweep, expSweep, false, p);
    }
  }

  @override
  bool shouldRepaint(covariant DonutPainter old) =>
      old.income != income || old.expense != expense || old.stroke != stroke;
}

class AreaChartPainter extends CustomPainter {
  final List<int> values;
  final Color color;

  AreaChartPainter(this.values, this.color);

  static String _label(int minor) =>
      '${minor < 0 ? '-' : ''}${formatNumber(minor)}';

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;
    var minV = values[0];
    var maxV = values[0];
    for (final v in values) {
      if (v < minV) minV = v;
      if (v > maxV) maxV = v;
    }
    if (minV == maxV) {
      minV -= 100;
      maxV += 100;
    }
    final pad = (maxV - minV) * 0.12;
    final lo = minV - pad;
    final hi = maxV + pad;
    final range = hi - lo;

    // مساحة تدريج القيم على الجانب الأيسر.
    const axisW = 46.0;
    const rightPad = 6.0;
    final plotW = size.width - axisW - rightPad;

    double xAt(int i) {
      if (values.length == 1) return axisW + plotW / 2;
      return axisW + plotW * i / (values.length - 1);
    }

    double yAt(int v) => size.height - (v - lo) / range * size.height;

    // خطوط الشبكة وتدريج القيم.
    final gridPaint = Paint()
      ..color = const Color(0x1F000000)
      ..strokeWidth = 1;
    for (var k = 0; k < 4; k++) {
      final f = k / 3;
      final y = size.height * f;
      canvas.drawLine(Offset(axisW, y), Offset(size.width, y), gridPaint);
      final v = (hi - range * f).round();
      final tp = TextPainter(
        text: TextSpan(
          text: _label(v),
          style: const TextStyle(fontSize: 8.5, color: kMuted),
        ),
        textDirection: TextDirection.ltr,
        maxLines: 1,
        ellipsis: '…',
      )..layout(maxWidth: axisW - 4);
      var ty = y - tp.height / 2;
      if (ty < 0) ty = 0;
      if (ty > size.height - tp.height) ty = size.height - tp.height;
      tp.paint(canvas, Offset(0, ty));
    }

    if (lo < 0 && hi > 0) {
      final zy = yAt(0);
      canvas.drawLine(
        Offset(axisW, zy),
        Offset(size.width, zy),
        Paint()
          ..color = const Color(0x33000000)
          ..strokeWidth = 1,
      );
    }

    final line = Path();
    for (var i = 0; i < values.length; i++) {
      final x = xAt(i);
      final y = yAt(values[i]);
      if (i == 0) {
        line.moveTo(x, y);
      } else {
        line.lineTo(x, y);
      }
    }

    final area = Path.from(line)
      ..lineTo(xAt(values.length - 1), size.height)
      ..lineTo(xAt(0), size.height)
      ..close();
    canvas.drawPath(
      area,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [color.withAlpha(90), color.withAlpha(5)],
        ).createShader(Rect.fromLTWH(0, 0, size.width, size.height)),
    );
    canvas.drawPath(
      line,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..strokeJoin = StrokeJoin.round
        ..color = color,
    );
    final last = Offset(xAt(values.length - 1), yAt(values.last));
    canvas.drawCircle(last, 4.5, Paint()..color = Colors.white);
    canvas.drawCircle(last, 3.2, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant AreaChartPainter old) => true;
}

class WeekBars extends StatelessWidget {
  final List<DateTime> days;
  final List<int> values;
  final ValueChanged<int> onTap;
  final double height;
  final double scale;

  const WeekBars({
    super.key,
    required this.days,
    required this.values,
    required this.onTap,
    this.height = 210,
    this.scale = 1,
  });

  @override
  Widget build(BuildContext context) {
    var maxV = 0;
    for (final v in values) {
      if (v > maxV) maxV = v;
    }
    final today = dayOnly(DateTime.now());
    final valueBox = 15 * scale;
    final valueGap = 3 * scale;
    return SizedBox(
      height: height,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: List.generate(days.length, (i) {
          final v = values[i];
          final d = days[i];
          final isToday = sameDay(d, today);
          return Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => onTap(i),
              child: Column(
                children: [
                  Expanded(
                    child: LayoutBuilder(builder: (context, c) {
                      final avail = c.maxHeight - valueBox - valueGap - 2;
                      double h = 0;
                      if (maxV > 0 && v > 0 && avail > 0) {
                        h = avail * v / maxV;
                        if (h < 4) h = 4;
                      }
                      return Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          SizedBox(
                            height: valueBox,
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                formatNumber(v),
                                style: TextStyle(
                                  fontSize: 10 * scale + 1,
                                  fontWeight: FontWeight.w600,
                                  color: v > 0 ? kInk : kMuted,
                                ),
                              ),
                            ),
                          ),
                          SizedBox(height: valueGap),
                          Container(
                            width: 20 * scale,
                            height: h,
                            decoration: BoxDecoration(
                              color: isToday
                                  ? kExpense
                                  : kExpense.withAlpha(170),
                              borderRadius: BorderRadius.circular(5),
                            ),
                          ),
                        ],
                      );
                    }),
                  ),
                  SizedBox(height: 4 * scale),
                  Text(
                    kWeekdayShort[d.weekday - 1],
                    style: TextStyle(
                      fontSize: 11 * scale,
                      fontWeight: isToday ? FontWeight.bold : FontWeight.normal,
                      color: isToday ? kExpense : kInk,
                    ),
                  ),
                  Text(
                    formatShortDate(d),
                    style: TextStyle(fontSize: 10 * scale, color: kMuted),
                  ),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }
}
