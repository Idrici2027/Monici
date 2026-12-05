import 'package:flutter/material.dart';

import '../data/finance_store.dart';
import '../models/finance_models.dart';
import '../utils/format.dart';
import 'theme.dart';
import 'tx_detail_sheet.dart';
import 'widgets.dart';

class TransactionsPage extends StatefulWidget {
  const TransactionsPage({super.key});

  @override
  State<TransactionsPage> createState() => _TransactionsPageState();
}

class _TransactionsPageState extends State<TransactionsPage> {
  final store = FinanceStore.instance;
  final searchCtl = TextEditingController();
  TxType? typeFilter;
  String? accountFilter;
  DateTimeRange? range;

  @override
  void dispose() {
    searchCtl.dispose();
    super.dispose();
  }

  bool _matches(Tx t, String q) {
    final cat = store.categoryById(t.categoryId);
    final hay = [
      store.displayTitle(t),
      t.note,
      cat?.name ?? '',
      store.accountById(t.accountId)?.name ?? '',
      store.accountById(t.toAccountId)?.name ?? '',
      txTypeLabel(t.type),
      formatNumber(t.amount),
      minorToInput(t.amount),
      formatDate(t.date),
      '${t.date.year}-${two(t.date.month)}-${two(t.date.day)}',
    ].join(' ').toLowerCase();
    for (final w in q.split(RegExp(r'\s+'))) {
      if (w.isEmpty) continue;
      if (!hay.contains(w)) return false;
    }
    return true;
  }

  List<Tx> _filtered() {
    final q = normalizeDigits(searchCtl.text.trim().toLowerCase());
    return store.txs.where((t) {
      if (typeFilter != null && t.type != typeFilter) return false;
      if (accountFilter != null &&
          t.accountId != accountFilter &&
          t.toAccountId != accountFilter) {
        return false;
      }
      if (range != null) {
        final d = dayOnly(t.date);
        if (d.isBefore(dayOnly(range!.start)) || d.isAfter(dayOnly(range!.end))) {
          return false;
        }
      }
      if (q.isNotEmpty && !_matches(t, q)) return false;
      return true;
    }).toList();
  }

  Future<void> _pickRange() async {
    final today = dayOnly(DateTime.now());
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: today,
      initialDateRange: range,
    );
    if (picked != null) setState(() => range = picked);
  }

  Widget _typeChip(String label, TxType? t) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: typeFilter == t,
        selectedColor: kBrand.withAlpha(60),
        onSelected: (_) => setState(() => typeFilter = t),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final list = _filtered();
        var inc = 0;
        var exp = 0;
        for (final t in list) {
          if (t.type == TxType.income) inc += t.amount;
          if (t.type == TxType.expense) exp += t.amount;
        }

        // عناصر القائمة: تاريخ (رأس يوم) أو عملية
        final items = <Object>[];
        DateTime? last;
        for (final t in list) {
          final d = dayOnly(t.date);
          if (last == null || !sameDay(last, d)) {
            items.add(d);
            last = d;
          }
          items.add(t);
        }

        final accName = store.accountById(accountFilter)?.name;

        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: TextField(
                controller: searchCtl,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText: 'بحث: الاسم، المبلغ، الفئة، الحساب، التاريخ...',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: searchCtl.text.isEmpty
                      ? null
                      : IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () => setState(() => searchCtl.clear()),
                        ),
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  _typeChip('الكل', null),
                  _typeChip('مصروفات', TxType.expense),
                  _typeChip('إيرادات', TxType.income),
                  _typeChip('تحويلات', TxType.transfer),
                  PopupMenuButton<String>(
                    onSelected: (v) =>
                        setState(() => accountFilter = v.isEmpty ? null : v),
                    itemBuilder: (_) => [
                      const PopupMenuItem(value: '', child: Text('كل الحسابات')),
                      ...store.accounts.map(
                        (a) => PopupMenuItem(value: a.id, child: Text(a.name)),
                      ),
                    ],
                    child: Chip(
                      avatar: const Icon(Icons.account_balance_wallet, size: 16),
                      label: Text(accName ?? 'كل الحسابات'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  InputChip(
                    avatar: const Icon(Icons.date_range, size: 16),
                    label: Text(range == null
                        ? 'الفترة'
                        : '${formatShortDate(range!.start)} - ${formatShortDate(range!.end)}'),
                    onPressed: _pickRange,
                    onDeleted:
                        range == null ? null : () => setState(() => range = null),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
              child: Row(
                children: [
                  Text('${list.length} عملية',
                      style: const TextStyle(color: kMuted, fontSize: 12)),
                  const Spacer(),
                  Text('+${formatNumber(inc)}',
                      style: const TextStyle(color: kIncome, fontSize: 12)),
                  const SizedBox(width: 10),
                  Text('-${formatNumber(exp)}',
                      style: const TextStyle(color: kExpense, fontSize: 12)),
                ],
              ),
            ),
            Expanded(
              child: items.isEmpty
                  ? const Center(
                      child: Text('لا توجد عمليات مطابقة',
                          style: TextStyle(color: kMuted)),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 110),
                      itemCount: items.length,
                      itemBuilder: (context, i) {
                        final it = items[i];
                        if (it is DateTime) {
                          return Padding(
                            padding: const EdgeInsets.only(top: 12, bottom: 4),
                            child: Text(
                              '${kWeekdayNames[it.weekday - 1]} ${formatDate(it)}',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: kMuted,
                                fontSize: 12.5,
                              ),
                            ),
                          );
                        }
                        final t = it as Tx;
                        return Container(
                          margin: const EdgeInsets.symmetric(vertical: 3),
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          decoration: cardDecoration(),
                          child: TxTile(
                            tx: t,
                            onTap: () => showTxDetailSheet(context, t),
                          ),
                        );
                      },
                    ),
            ),
          ],
        );
      },
    );
  }
}
