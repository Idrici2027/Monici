import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../data/finance_store.dart';
import '../models/finance_models.dart';
import '../utils/app_icons.dart';
import '../utils/format.dart';
import '../utils/fr.dart';
import 'charts.dart';
import 'theme.dart';

bool _summaryOpen = false;

/// يفتح صفحة ملخص الأشهر السابقة مرة واحدة فقط (يمنع تكرار الصفحة في
/// الـ Navigation Stack عند الضغط المتكرر). الرجوع (زر الهاتف أو السهم)
/// يعيد المستخدم مباشرة إلى الصفحة السابقة.
Future<void> openMonthsSummary(BuildContext context) async {
  if (_summaryOpen) return;
  _summaryOpen = true;
  try {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (_) => const MonthsSummaryPage()),
    );
  } finally {
    _summaryOpen = false;
  }
}

/// أقدم شهر فيه عملية أو حساب (وإلا الشهر الحالي).
DateTime _firstMonth(FinanceStore store) {
  final now = DateTime.now();
  var first = DateTime(now.year, now.month);
  for (final t in store.txs) {
    final m = DateTime(t.date.year, t.date.month);
    if (m.isBefore(first)) first = m;
  }
  for (final a in store.accounts) {
    final m = DateTime(a.createdAt.year, a.createdAt.month);
    if (m.isBefore(first)) first = m;
  }
  return first;
}

class MonthsSummaryPage extends StatelessWidget {
  const MonthsSummaryPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.ltr,
      child: DefaultTabController(
        length: 2,
        child: Scaffold(
          backgroundColor: Colors.white,
          appBar: AppBar(
            backgroundColor: kSky,
            foregroundColor: Colors.white,
            elevation: 0,
            scrolledUnderElevation: 0,
            leading: IconButton(
              tooltip: 'Retour',
              icon: const Icon(Icons.arrow_back),
              onPressed: () => Navigator.of(context).maybePop(),
            ),
            title: const Text(
              'Résumé',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 19),
            ),
            bottom: const TabBar(
              indicatorColor: Colors.white,
              labelColor: Colors.white,
              unselectedLabelColor: Color(0xB3FFFFFF),
              tabs: [
                Tab(text: 'RÉSUMÉ'),
                Tab(text: 'CATÉGORIES'),
              ],
            ),
          ),
          body: const TabBarView(
            children: [
              _MonthsTab(),
              _CategoriesTab(),
            ],
          ),
        ),
      ),
    );
  }
}

// ------------------------------------------------------------------ RÉSUMÉ

class _MonthsTab extends StatelessWidget {
  const _MonthsTab();

  @override
  Widget build(BuildContext context) {
    final store = FinanceStore.instance;
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final now = DateTime.now();
        final current = DateTime(now.year, now.month);
        final first = _firstMonth(store);
        final count =
            (current.year - first.year) * 12 + current.month - first.month + 1;
        return ListView.builder(
          padding: const EdgeInsets.only(bottom: 24),
          itemCount: count,
          itemBuilder: (context, i) {
            // ترتيب تنازلي: الشهر الحالي أولاً.
            final m = DateTime(current.year, current.month - i);
            return _MonthSection(
              month: m,
              income: store.monthIncome(m),
              expense: store.monthExpense(m),
              showDivider: i != count - 1,
            );
          },
        );
      },
    );
  }
}

class _MonthSection extends StatelessWidget {
  final DateTime month;
  final int income;
  final int expense;
  final bool showDivider;

  const _MonthSection({
    required this.month,
    required this.income,
    required this.expense,
    required this.showDivider,
  });

  @override
  Widget build(BuildContext context) {
    final total = income + expense;
    final incPct = total == 0 ? 0 : (income * 100 / total).round();
    final expPct = total == 0 ? 0 : 100 - incPct;
    final net = income - expense;

    Widget line(String label, int value, Color color, String pct) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          children: [
            Text(label, style: const TextStyle(color: kMuted, fontSize: 13)),
            Expanded(
              child: Align(
                alignment: Alignment.centerRight,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    formatMoney(value),
                    style: TextStyle(
                      color: color,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                ),
              ),
            ),
            SizedBox(
              width: 42,
              child: Text(
                pct,
                textAlign: TextAlign.end,
                style: const TextStyle(color: kMuted, fontSize: 11),
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
          child: Text(
            monthTitleFr(month),
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.bold,
              color: kInk,
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
          child: Row(
            children: [
              SizedBox(
                width: 96,
                height: 96,
                child: CustomPaint(
                  painter: DonutPainter(income, expense, stroke: 13),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  children: [
                    line('Revenus :', income, kIncome, '$incPct%'),
                    line('Dépenses :', expense, kExpense, '$expPct%'),
                    const Divider(height: 12),
                    line('Total :', net, net >= 0 ? kIncome : kExpense, ''),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (showDivider) const Divider(height: 1, thickness: 1),
      ],
    );
  }
}

// -------------------------------------------------------------- CATÉGORIES

class _Slice {
  final String name;
  final String iconKey;
  final Color color;
  final int value;
  const _Slice(this.name, this.iconKey, this.color, this.value);
}

class _CategoriesTab extends StatefulWidget {
  const _CategoriesTab();

  @override
  State<_CategoriesTab> createState() => _CategoriesTabState();
}

class _CategoriesTabState extends State<_CategoriesTab> {
  final store = FinanceStore.instance;
  late DateTime month;

  @override
  void initState() {
    super.initState();
    final n = DateTime.now();
    month = DateTime(n.year, n.month);
  }

  List<_Slice> _slices(TxType type) {
    final sums = <String?, int>{};
    for (final t in store.txs) {
      if (t.type != type || !sameMonth(t.date, month)) continue;
      sums[t.categoryId] = (sums[t.categoryId] ?? 0) + t.amount;
    }
    final out = <_Slice>[];
    sums.forEach((id, v) {
      final c = store.categoryById(id);
      out.add(_Slice(
        c?.name ?? '—',
        c?.iconKey ?? 'other',
        Color(c?.color ?? 0xFF9E9E9E),
        v,
      ));
    });
    out.sort((a, b) => b.value.compareTo(a.value));
    return out;
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final current = DateTime(now.year, now.month);
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final first = _firstMonth(store);
        final canPrev = month.isAfter(first);
        final canNext = month.isBefore(current);
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  icon: const Icon(Icons.chevron_left),
                  onPressed: canPrev
                      ? () => setState(
                          () => month = DateTime(month.year, month.month - 1))
                      : null,
                ),
                Text(
                  monthTitleFr(month),
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.bold),
                ),
                IconButton(
                  icon: const Icon(Icons.chevron_right),
                  onPressed: canNext
                      ? () => setState(
                          () => month = DateTime(month.year, month.month + 1))
                      : null,
                ),
              ],
            ),
            _section('Dépenses', _slices(TxType.expense), kExpense),
            _section('Revenus', _slices(TxType.income), kIncome),
          ],
        );
      },
    );
  }

  Widget _section(String title, List<_Slice> slices, Color accent) {
    var total = 0;
    for (final s in slices) {
      total += s.value;
    }
    return Container(
      margin: const EdgeInsets.only(top: 8, bottom: 8),
      padding: const EdgeInsets.all(14),
      decoration: cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.bold, color: kInk),
                ),
              ),
              Text(
                formatMoney(total),
                style: TextStyle(color: accent, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (slices.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Center(
                child: Text(
                  'Aucune donnée pour ce mois.',
                  style: TextStyle(color: kMuted),
                ),
              ),
            )
          else ...[
            Center(
              child: SizedBox(
                width: 140,
                height: 140,
                child: CustomPaint(painter: _SlicesPainter(slices, total)),
              ),
            ),
            const SizedBox(height: 10),
            ...slices.map((s) {
              final pct = total == 0 ? 0.0 : s.value * 100 / total;
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 16,
                      backgroundColor: s.color.withAlpha(40),
                      child: Icon(iconFor(s.iconKey), color: s.color, size: 18),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        s.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 14),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      formatMoney(s.value),
                      style: const TextStyle(
                          fontWeight: FontWeight.w600, fontSize: 13),
                    ),
                    SizedBox(
                      width: 52,
                      child: Text(
                        '${pct.toStringAsFixed(1)}%',
                        textAlign: TextAlign.end,
                        style: const TextStyle(color: kMuted, fontSize: 12),
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ],
      ),
    );
  }
}

class _SlicesPainter extends CustomPainter {
  final List<_Slice> slices;
  final int total;
  _SlicesPainter(this.slices, this.total);

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 20.0;
    final rect = Rect.fromLTWH(
      stroke / 2,
      stroke / 2,
      size.width - stroke,
      size.height - stroke,
    );
    canvas.drawArc(
      rect,
      0,
      2 * math.pi,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..color = const Color(0xFFE0E0E0),
    );
    if (total <= 0) return;
    var start = -math.pi / 2;
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;
    for (final s in slices) {
      final sweep = 2 * math.pi * s.value / total;
      p.color = s.color;
      canvas.drawArc(rect, start, sweep, false, p);
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _SlicesPainter old) => true;
}
