import 'package:flutter/material.dart';

import '../data/finance_store.dart';
import '../models/finance_models.dart';
import '../utils/app_icons.dart';
import '../utils/format.dart';
import '../utils/fr.dart';
import 'account_sheet.dart';
import 'add_transaction_sheet.dart';
import 'charts.dart';
import 'months_summary_page.dart';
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
  int rangeMode = 0; // 0: 30 jours، 1: 90 jours، 2: cette année، 3: مخصص، 4: شهري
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
    final s = uiScale(context);
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        return ListView(
          padding: EdgeInsets.fromLTRB(12, 8 * s, 12, 80 * s),
          children: [
            _summaryCard(s),
            _accountsCard(s),
            _weekCard(s),
            _balanceCard(s),
            _recentCard(s),
          ],
        );
      },
    );
  }

  Widget _compactIconButton({
    required Widget icon,
    required VoidCallback onPressed,
    String? tooltip,
  }) {
    return IconButton(
      tooltip: tooltip,
      icon: icon,
      onPressed: onPressed,
      iconSize: 22,
      padding: EdgeInsets.zero,
      visualDensity: VisualDensity.compact,
      constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
    );
  }

  // ------------------------------------------------------------ Résumé

  Widget _summaryCard(double s) {
    final inc = store.monthIncome(month);
    final exp = store.monthExpense(month);
    final net = inc - exp;
    final total = inc + exp;
    final incPct = total == 0 ? 0 : (inc * 100 / total).round();
    final expPct = total == 0 ? 0 : 100 - incPct;

    Widget stat(String label, int value, Color color, String pct) {
      return Padding(
        padding: EdgeInsets.symmetric(vertical: 3 * s),
        child: Row(
          children: [
            Container(
              width: 8 * s,
              height: 8 * s,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            SizedBox(width: 6 * s),
            Text(
              ltr(label),
              style: TextStyle(color: kMuted, fontSize: 12.5 * s),
            ),
            Expanded(
              child: Align(
                alignment: AlignmentDirectional.centerEnd,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    formatMoney(value),
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: color,
                      fontSize: 13 * s,
                    ),
                  ),
                ),
              ),
            ),
            if (pct.isNotEmpty)
              Text(' $pct', style: TextStyle(color: kMuted, fontSize: 10.5 * s)),
          ],
        ),
      );
    }

    return SectionCard(
      title: ltr('Résumé'),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _compactIconButton(
                icon: const Icon(Icons.chevron_right),
                onPressed: () => _shift(-1),
              ),
              Text(
                ltr(monthTitleFr(month)),
                style: TextStyle(fontSize: 15 * s, fontWeight: FontWeight.bold),
              ),
              _compactIconButton(
                icon: const Icon(Icons.chevron_left),
                onPressed: () => _shift(1),
              ),
            ],
          ),
          SizedBox(height: 2 * s),
          Row(
            children: [
              Semantics(
                button: true,
                label: 'Résumé des mois précédents',
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => openMonthsSummary(context),
                  child: SizedBox(
                    width: 88 * s,
                    height: 88 * s,
                    child: CustomPaint(
                      painter: DonutPainter(inc, exp, stroke: 12 * s),
                    ),
                  ),
                ),
              ),
              SizedBox(width: 12 * s),
              Expanded(
                child: Column(
                  children: [
                    stat('Revenus :', inc, kIncome,
                        total == 0 ? '' : '$incPct%'),
                    stat('Dépenses :', exp, kExpense,
                        total == 0 ? '' : '$expPct%'),
                    Divider(height: 10 * s),
                    stat('Total :', net, net >= 0 ? kIncome : kExpense, ''),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ------------------------------------------------------------ Comptes

  Widget _accountsCard(double s) {
    return SectionCard(
      title: ltr('Comptes'),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _compactIconButton(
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
          _compactIconButton(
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
                padding: EdgeInsets.symmetric(vertical: 5 * s, horizontal: 4),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 18 * s,
                      backgroundColor: kBrand.withAlpha(35),
                      child: Icon(accountIcon(a.kind), color: kBrand, size: 20 * s),
                    ),
                    SizedBox(width: 10 * s),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            a.name,
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 14 * s,
                            ),
                          ),
                          Text(
                            ltr('Première utilisation : ${formatDateFr(a.createdAt)}'),
                            style: TextStyle(fontSize: 11 * s, color: kMuted),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      formatMoney(bal),
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14 * s,
                        color: bal < 0 ? kExpense : kInk,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
          Divider(height: 14 * s),
          Row(
            children: [
              Expanded(
                child: Text(
                  ltr('Total'),
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14 * s),
                ),
              ),
              Text(
                formatMoney(store.totalBalance),
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14 * s),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ------------------------------------------------------------ 7 derniers jours

  Widget _weekCard(double s) {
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
      title: ltr('Dépenses - 7 derniers jours'),
      trailing: Text(
        formatMoney(sum),
        style: TextStyle(
          color: kExpense,
          fontWeight: FontWeight.bold,
          fontSize: 13 * s,
        ),
      ),
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: WeekBars(
          days: days,
          values: values,
          height: 150 * s,
          scale: s,
          onTap: (i) => showDaySheet(context, days[i]),
        ),
      ),
    );
  }

  // ------------------------------------------------------------ Solde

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

  Widget _balanceCard(double s) {
    final today = dayOnly(DateTime.now());
    List<int> values;
    String startLabel;
    String endLabel = formatDateFr(today);

    if (rangeMode == 4) {
      values = store.monthEndBalances(12);
      startLabel = monthTitleFr(DateTime(today.year, today.month - 11));
      endLabel = monthTitleFr(today);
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
      startLabel = formatDateFr(from);
      endLabel = formatDateFr(to);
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
        padding: const EdgeInsetsDirectional.only(end: 6),
        child: ChoiceChip(
          label: Text(ltr(label), style: TextStyle(fontSize: 12 * s)),
          visualDensity: VisualDensity.compact,
          materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
          labelPadding: const EdgeInsets.symmetric(horizontal: 2),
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
      title: ltr('Solde'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            ltr('Montant total disponible:'),
            style: TextStyle(color: kMuted, fontSize: 12 * s),
          ),
          Text(
            formatMoney(store.totalBalance),
            style: TextStyle(fontSize: 22 * s, fontWeight: FontWeight.bold),
          ),
          SizedBox(height: 6 * s),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                chip('30 jours', 0),
                chip('90 jours', 1),
                chip('Cette année', 2),
                chip('Personnalisé', 3, onTap: _pickCustom),
                chip('Mensuel', 4),
              ],
            ),
          ),
          SizedBox(height: 8 * s),
          SizedBox(
            height: 115 * s,
            width: double.infinity,
            child: CustomPaint(painter: AreaChartPainter(values, kBrand)),
          ),
          SizedBox(height: 4 * s),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(ltr(startLabel),
                  style: TextStyle(fontSize: 10.5 * s, color: kMuted)),
              Text(ltr(endLabel),
                  style: TextStyle(fontSize: 10.5 * s, color: kMuted)),
            ],
          ),
          SizedBox(height: 2 * s),
          Text(
            ltr('Min : ${formatMoney(lo)}  •  Max : ${formatMoney(hi)}'),
            style: TextStyle(fontSize: 11.5 * s, color: kMuted),
          ),
          if (rangeMode == 4 && values.length >= 12) ...[
            Divider(height: 16 * s),
            Text(ltr('Comparaison des mois'),
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13 * s)),
            SizedBox(height: 4 * s),
            ...List.generate(6, (k) {
              final idx = 11 - k;
              final m = DateTime(now.year, now.month - k);
              final diff = values[idx] - values[idx - 1];
              return Padding(
                padding: EdgeInsets.symmetric(vertical: 3 * s),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(ltr(monthTitleFr(m)),
                          style: TextStyle(fontSize: 13 * s)),
                    ),
                    Text(formatMoney(values[idx]),
                        style: TextStyle(
                            fontWeight: FontWeight.w600, fontSize: 13 * s)),
                    const SizedBox(width: 8),
                    SizedBox(
                      width: 96,
                      child: Text(
                        formatMoney(diff, signed: true),
                        textAlign: TextAlign.end,
                        style: TextStyle(
                          fontSize: 11.5 * s,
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

  // ------------------------------------------------------------ Transactions

  Widget _recentCard(double s) {
    final list = store.txs.take(8).toList();
    return SectionCard(
      title: ltr('Transactions'),
      trailing: TextButton(
        onPressed: widget.onShowAll,
        style: TextButton.styleFrom(
          visualDensity: VisualDensity.compact,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          minimumSize: const Size(0, 32),
        ),
        child: Text(ltr('Voir tout'), style: TextStyle(fontSize: 13 * s)),
      ),
      child: list.isEmpty
          ? Padding(
              padding: EdgeInsets.symmetric(vertical: 14 * s),
              child: Center(
                child: Text(
                  ltr('Aucune transaction.\nAppuyez sur + pour en ajouter une.'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: kMuted),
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
