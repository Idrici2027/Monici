import 'package:flutter/material.dart';

import '../data/finance_store.dart';
import '../models/finance_models.dart';
import '../utils/format.dart';
import 'add_transaction_sheet.dart';
import 'theme.dart';
import 'widgets.dart';

Future<void> showTxDetailSheet(BuildContext context, Tx tx) {
  final store = FinanceStore.instance;
  final isTransfer = tx.type == TxType.transfer;
  final cat = store.categoryById(tx.categoryId);

  Widget row(String k, String v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 90,
              child: Text(k, style: const TextStyle(color: kMuted, fontSize: 13)),
            ),
            Expanded(
              child: Text(v, style: const TextStyle(fontWeight: FontWeight.w600)),
            ),
          ],
        ),
      );

  return showSheet<void>(
    context,
    Builder(builder: (ctx) {
      return SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Text(
                formatMoney(tx.amount),
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: txColor(tx.type),
                ),
              ),
            ),
            const SizedBox(height: 12),
            row('النوع', txTypeLabel(tx.type)),
            row('الاسم', store.displayTitle(tx)),
            if (!isTransfer) row('الفئة', cat?.name ?? '—'),
            row(isTransfer ? 'من حساب' : 'الحساب',
                store.accountById(tx.accountId)?.name ?? '—'),
            if (isTransfer)
              row('إلى حساب', store.accountById(tx.toAccountId)?.name ?? '—'),
            row('التاريخ', '${formatDate(tx.date)} • ${formatTime(tx.date)}'),
            if (tx.note.isNotEmpty) row('ملاحظة', tx.note),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: kExpense,
                      minimumSize: const Size.fromHeight(48),
                    ),
                    icon: const Icon(Icons.delete_outline),
                    label: const Text('حذف'),
                    onPressed: () async {
                      final ok = await confirmDialog(
                        ctx,
                        'حذف العملية',
                        'سيتم حذف العملية وتحديث الأرصدة والملخصات. هل أنت متأكد؟',
                      );
                      if (!ok || !ctx.mounted) return;
                      await store.deleteTx(tx.id);
                      if (ctx.mounted) Navigator.pop(ctx);
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: kBrand,
                      minimumSize: const Size.fromHeight(48),
                    ),
                    icon: const Icon(Icons.edit),
                    label: const Text('تعديل'),
                    onPressed: () {
                      Navigator.pop(ctx);
                      showAddTransactionSheet(context, editing: tx);
                    },
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    }),
  );
}

Future<void> showDaySheet(BuildContext context, DateTime day) {
  final list = FinanceStore.instance.txsOnDay(day);
  return showSheet<void>(
    context,
    Builder(builder: (ctx) {
      return SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Text(
                '${kWeekdayNames[day.weekday - 1]} ${formatDate(day)}',
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
              ),
            ),
            const SizedBox(height: 12),
            if (list.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Center(
                  child: Text('لا توجد عمليات في هذا اليوم',
                      style: TextStyle(color: kMuted)),
                ),
              )
            else
              ...list.map((t) => TxTile(
                    tx: t,
                    onTap: () {
                      Navigator.pop(ctx);
                      showTxDetailSheet(context, t);
                    },
                  )),
          ],
        ),
      );
    }),
  );
}
