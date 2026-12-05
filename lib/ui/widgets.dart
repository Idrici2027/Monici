import 'package:flutter/material.dart';

import '../data/finance_store.dart';
import '../models/finance_models.dart';
import '../utils/app_icons.dart';
import '../utils/format.dart';
import 'theme.dart';

class SectionCard extends StatelessWidget {
  final String title;
  final Widget? trailing;
  final Widget child;

  const SectionCard({
    super.key,
    required this.title,
    this.trailing,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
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
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: kInk,
                  ),
                ),
              ),
              if (trailing != null) trailing!,
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

Color txColor(TxType t) {
  switch (t) {
    case TxType.income:
      return kIncome;
    case TxType.expense:
      return kExpense;
    case TxType.transfer:
      return kTransfer;
  }
}

class TxTile extends StatelessWidget {
  final Tx tx;
  final VoidCallback? onTap;

  const TxTile({super.key, required this.tx, this.onTap});

  @override
  Widget build(BuildContext context) {
    final store = FinanceStore.instance;
    final isTransfer = tx.type == TxType.transfer;
    final cat = store.categoryById(tx.categoryId);
    final accName = store.accountById(tx.accountId)?.name ?? '—';
    final toName = store.accountById(tx.toAccountId)?.name ?? '—';
    final color = txColor(tx.type);
    final icon = isTransfer ? Icons.swap_horiz : iconFor(cat?.iconKey ?? 'other');
    final iconColor = isTransfer ? kTransfer : Color(cat?.color ?? 0xFF9E9E9E);
    final subtitle = isTransfer
        ? 'من $accName إلى $toName'
        : '${cat?.name ?? '—'} • $accName';

    String amountText;
    if (tx.type == TxType.expense) {
      amountText = formatMoney(-tx.amount);
    } else if (tx.type == TxType.income) {
      amountText = formatMoney(tx.amount, signed: true);
    } else {
      amountText = formatMoney(tx.amount);
    }

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
          child: Row(
            children: [
              CircleAvatar(
                radius: 21,
                backgroundColor: iconColor.withAlpha(35),
                child: Icon(icon, color: iconColor, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      store.displayTitle(tx),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 14.5,
                        color: kInk,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12, color: kMuted),
                    ),
                    Text(
                      '${formatDate(tx.date)} • ${formatTime(tx.date)}',
                      style: const TextStyle(fontSize: 11, color: kMuted),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                amountText,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14.5,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Future<T?> showSheet<T>(BuildContext context, Widget child) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
      child: child,
    ),
  );
}

Future<bool> confirmDialog(
  BuildContext context,
  String title,
  String message, {
  String action = 'حذف',
}) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('إلغاء'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: kExpense),
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(action),
        ),
      ],
    ),
  );
  return r ?? false;
}

void showSnack(BuildContext context, String msg) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(msg)));
}
