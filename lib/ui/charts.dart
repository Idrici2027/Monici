import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../utils/format.dart';
import 'theme.dart';

class DonutPainter extends CustomPainter {
  final int income;
  final int expense;

  DonutPainter(this.income, this.expense);

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 16.0;
    final rect = Rect.fromLTWH(
      stroke / 2,
      stroke / 2,
      size.width - stroke,
      size.height - stroke,
    );
    final base = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..color = const Color(0xFFEDE8E2);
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
      old.income != income || old.expense != expense;
}

class AreaChartPainter extends CustomPainter {
  final List<int> values;
  final Color color;

  AreaChartPainter(this.values, this.color);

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

    double xAt(int i) {
      if (values.length == 1) return size.width / 2;
      return size.width * i / (values.length - 1);
    }

    double yAt(int v) => size.height - (v - lo) / range * size.height;

    if (lo < 0 && hi > 0) {
      final zy = yAt(0);
      canvas.drawLine(
        Offset(0, zy),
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
        ..strokeWidth = 2.5
        ..strokeJoin = StrokeJoin.round
        ..color = color,
    );
    final last = Offset(xAt(values.length - 1), yAt(values.last));
    canvas.drawCircle(last, 5, Paint()..color = Colors.white);
    canvas.drawCircle(last, 3.5, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant AreaChartPainter old) => true;
}

class WeekBars extends StatelessWidget {
  final List<DateTime> days;
  final List<int> values;
  final ValueChanged<int> onTap;

  const WeekBars({
    super.key,
    required this.days,
    required this.values,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    var maxV = 0;
    for (final v in values) {
      if (v > maxV) maxV = v;
    }
    final today = dayOnly(DateTime.now());
    return SizedBox(
      height: 210,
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
                      final avail = c.maxHeight - 24;
                      double h = 0;
                      if (maxV > 0 && v > 0 && avail > 0) {
                        h = avail * v / maxV;
                        if (h < 4) h = 4;
                      }
                      return Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          SizedBox(
                            height: 16,
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                formatNumber(v),
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                  color: v > 0 ? kInk : kMuted,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Container(
                            width: 22,
                            height: h,
                            decoration: BoxDecoration(
                              color: isToday ? kBrand : kBrand.withAlpha(150),
                              borderRadius: BorderRadius.circular(6),
                            ),
                          ),
                        ],
                      );
                    }),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    kWeekdayShort[d.weekday - 1],
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: isToday ? FontWeight.bold : FontWeight.normal,
                      color: isToday ? kBrand : kInk,
                    ),
                  ),
                  Text(
                    formatShortDate(d),
                    style: const TextStyle(fontSize: 10, color: kMuted),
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
