import 'package:flutter/material.dart';

import '../data/finance_store.dart';
import '../models/finance_models.dart';
import '../utils/app_icons.dart';
import '../utils/format.dart';
import 'account_sheet.dart';
import 'add_transaction_sheet.dart';
import 'charts.dart';
import 'theme.dart';
import 'tx_detail_sheet.dart';
import 'widgets.dart';

class HomePage extends StatefulWidget {
  final VoidCallback onShowAll;
  const HomePage({super.key, required this.onShowAll});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final store = FinanceStore.instance;
  late DateTime month;
  int rangeMode = 0; // 0: 30 يوماً، 1: 90 يوماً، 2: هذه السنة، 3: مخصص، 4: شهري
  DateTimeRange? custom;

  @override
  void initState() {
    super.initState();
    final n = DateTime.now();
    month = DateTime(n.year, n.month);
  }

  void _shift(int d) {
    setState(() => month = DateTime(month.year, month.month + d));
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 110),
          children: [
            _summaryCard(),
            _accountsCard(),
            _weekCard(),
            _balanceCard(),
            _recentCard(),
          ],
        );
      },
    );
  }

  // ------------------------------------------------------------ الملخص

  Widget _summaryCard() {
    final inc = store.monthIncome(month);
    final exp = store.monthExpense(month);
    final net = inc - exp;
    final total = inc + exp;
    final incPct = total == 0 ? 0 : (inc * 100 / total).round();
    final expPct = total == 0 ? 0 : 100 - incPct;

    Widget stat(String label, int value, Color color, String pct) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(
          children: [
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(label, style: const TextStyle(color: kMuted, fontSize: 13)),
            ),
            Text(
              formatMoney(value),
              style: TextStyle(fontWeight: FontWeight.bold, color: color, fontSize: 14),
            ),
            if (pct.isNotEmpty)
              Text(' $pct', style: const TextStyle(color: kMuted, fontSize: 11)),
          ],
        ),
      );
    }

    return SectionCard(
      title: 'ملخص الشهر',
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                icon: const Icon(Icons.chevron_right),
                onPressed: () => _shift(-1),
              ),
              Text(
                monthTitle(month),
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              IconButton(
                icon: const Icon(Icons.chevron_left),
                onPressed: () => _shift(1),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              SizedBox(
                width: 110,
                height: 110,
                child: CustomPaint(painter: DonutPainter(inc, exp)),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  children: [
                    stat('الإيرادات', inc, kIncome, total == 0 ? '' : '$incPct%'),
                    stat('المصروفات', exp, kExpense, total == 0 ? '' : '$expPct%'),
                    const Divider(height: 14),
                    stat('الصافي', net, net >= 0 ? kIncome : kExpense, ''),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ------------------------------------------------------------ الحسابات

  Widget _accountsCard() {
    return SectionCard(
      title: 'الحسابات',
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            tooltip: 'تحويل بين الحسابات',
            icon: const Icon(Icons.swap_horiz, color: kTransfer),
            onPressed: () {
              if (store.accounts.length < 2) {
                showSnack(context, 'أنشئ حساباً ثانياً لتتمكن من التحويل');
                return;
              }
              showAddTransactionSheet(context, initialType: TxType.transfer);
            },
          ),
          IconButton(
            tooltip: 'حساب جديد',
            icon: const Icon(Icons.add_circle_outline, color: kBrand),
            onPressed: () => showAccountSheet(context),
          ),
        ],
      ),
      child: Column(
        children: [
          ...store.accounts.map((a) {
            final bal = store.balanceOf(a.id);
            return InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => showAccountSheet(context, acc: a),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 20,
                      backgroundColor: kBrand.withAlpha(35),
                      child: Icon(accountIcon(a.kind), color: kBrand, size: 21),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            a.name,
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 14.5,
                            ),
                          ),
                          Text(
                            '${kAccountKinds[a.kind] ?? ''} • أُنشئ في ${formatDate(a.createdAt)}',
                            style: const TextStyle(fontSize: 11, color: kMuted),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      formatMoney(bal),
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: bal < 0 ? kExpense : kInk,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
          const Divider(height: 18),
          Row(
            children: [
              const Expanded(
                child: Text('المجموع',
                    style: TextStyle(fontWeight: FontWeight.bold)),
              ),
              Text(
                formatMoney(store.totalBalance),
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ------------------------------------------------------------ آخر 7 أيام

  Widget _weekCard() {
    final today = dayOnly(DateTime.now());
    final days = List.generate(
      7,
      (i) => DateTime(today.year, today.month, today.day - (6 - i)),
    );
    final values = store.expensesLastDays(7);
    var sum = 0;
    for (final v in values) {
      sum += v;
    }
    return SectionCard(
      title: 'مصروفات آخر 7 أيام',
      trailing: Text(
        formatMoney(sum),
        style: const TextStyle(color: kExpense, fontWeight: FontWeight.bold),
      ),
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: WeekBars(
          days: days,
          values: values,
          onTap: (i) => showDaySheet(context, days[i]),
        ),
      ),
    );
  }

  // ------------------------------------------------------------ تطور الرصيد

  Future<void> _pickCustom() async {
    final today = dayOnly(DateTime.now());
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: today,
      initialDateRange: custom ??
          DateTimeRange(
            start: DateTime(today.year, today.month, today.day - 29),
            end: today,
          ),
    );
    if (picked == null) return;
    setState(() {
      custom = picked;
      rangeMode = 3;
    });
  }

  Widget _balanceCard() {
    final today = dayOnly(DateTime.now());
    List<int> values;
    String startLabel;
    String endLabel = formatDate(today);

    if (rangeMode == 4) {
      values = store.monthEndBalances(12);
      startLabel = monthTitle(DateTime(today.year, today.month - 11));
      endLabel = monthTitle(today);
    } else {
      DateTime from;
      DateTime to = today;
      if (rangeMode == 0) {
        from = DateTime(today.year, today.month, today.day - 29);
      } else if (rangeMode == 1) {
        from = DateTime(today.year, today.month, today.day - 89);
      } else if (rangeMode == 2) {
        from = DateTime(today.year, 1, 1);
      } else {
        from = custom?.start ?? DateTime(today.year, today.month, today.day - 29);
        to = custom?.end ?? today;
      }
      values = store.balanceSeries(from, to);
      startLabel = formatDate(from);
      endLabel = formatDate(to);
    }

    var lo = 0;
    var hi = 0;
    if (values.isNotEmpty) {
      lo = values[0];
      hi = values[0];
      for (final v in values) {
        if (v < lo) lo = v;
        if (v > hi) hi = v;
      }
    }

    Widget chip(String label, int mode, {VoidCallback? onTap}) {
      return Padding(
        padding: const EdgeInsetsDirectional.only(end: 8),
        child: ChoiceChip(
          label: Text(label),
          selected: rangeMode == mode,
          selectedColor: kBrand.withAlpha(60),
          onSelected: (_) {
            if (onTap != null) {
              onTap();
            } else {
              setState(() => rangeMode = mode);
            }
          },
        ),
      );
    }

    final now = DateTime.now();
    return SectionCard(
      title: 'تطور الرصيد',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('المتاح حالياً',
              style: TextStyle(color: kMuted, fontSize: 12)),
          Text(
            formatMoney(store.totalBalance),
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                chip('30 يوماً', 0),
                chip('90 يوماً', 1),
                chip('هذه السنة', 2),
                chip('فترة مخصصة', 3, onTap: _pickCustom),
                chip('شهري', 4),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 140,
            width: double.infinity,
            child: CustomPaint(painter: AreaChartPainter(values, kBrand)),
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(startLabel, style: const TextStyle(fontSize: 11, color: kMuted)),
              Text(endLabel, style: const TextStyle(fontSize: 11, color: kMuted)),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'الأدنى: ${formatMoney(lo)}  •  الأعلى: ${formatMoney(hi)}',
            style: const TextStyle(fontSize: 12, color: kMuted),
          ),
          if (rangeMode == 4 && values.length >= 12) ...[
            const Divider(height: 22),
            const Text('مقارنة الأشهر',
                style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            ...List.generate(6, (k) {
              final idx = 11 - k;
              final m = DateTime(now.year, now.month - k);
              final diff = values[idx] - values[idx - 1];
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Expanded(child: Text(monthTitle(m))),
                    Text(formatMoney(values[idx]),
                        style: const TextStyle(fontWeight: FontWeight.w600)),
                    const SizedBox(width: 10),
                    SizedBox(
                      width: 100,
                      child: Text(
                        formatMoney(diff, signed: true),
                        textAlign: TextAlign.end,
                        style: TextStyle(
                          fontSize: 12,
                          color: diff >= 0 ? kIncome : kExpense,
                        ),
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

  // ------------------------------------------------------------ آخر العمليات

  Widget _recentCard() {
    final list = store.txs.take(8).toList();
    return SectionCard(
      title: 'سجل العمليات',
      trailing: TextButton(
        onPressed: widget.onShowAll,
        child: const Text('عرض الكل'),
      ),
      child: list.isEmpty
          ? const Padding(
              padding: EdgeInsets.symmetric(vertical: 20),
              child: Center(
                child: Text(
                  'لا توجد عمليات بعد.\nاضغط + لإضافة أول عملية.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: kMuted),
                ),
              ),
            )
          : Column(
              children: list
                  .map((t) => TxTile(
                        tx: t,
                        onTap: () => showTxDetailSheet(context, t),
                      ))
                  .toList(),
            ),
    );
  }
}
