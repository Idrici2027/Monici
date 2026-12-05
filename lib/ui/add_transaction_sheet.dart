import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/finance_store.dart';
import '../models/finance_models.dart';
import '../utils/app_icons.dart';
import '../utils/format.dart';
import 'theme.dart';
import 'widgets.dart';

Future<void> showAddTransactionSheet(
  BuildContext context, {
  Tx? editing,
  TxType? initialType,
}) {
  return showSheet<void>(
    context,
    AddTransactionSheet(editing: editing, initialType: initialType),
  );
}

class AddTransactionSheet extends StatefulWidget {
  final Tx? editing;
  final TxType? initialType;

  const AddTransactionSheet({super.key, this.editing, this.initialType});

  @override
  State<AddTransactionSheet> createState() => _AddTransactionSheetState();
}

class _AddTransactionSheetState extends State<AddTransactionSheet> {
  final store = FinanceStore.instance;
  final amountCtl = TextEditingController();
  final titleCtl = TextEditingController();
  final noteCtl = TextEditingController();

  late TxType type;
  String? categoryId;
  String? accountId;
  String? toAccountId;
  late DateTime date;
  String? error;
  bool saving = false;

  @override
  void initState() {
    super.initState();
    final e = widget.editing;
    if (e != null) {
      type = e.type;
      amountCtl.text = minorToInput(e.amount);
      titleCtl.text = e.title;
      noteCtl.text = e.note;
      categoryId = e.categoryId;
      accountId = e.accountId;
      toAccountId = e.toAccountId;
      date = e.date;
    } else {
      type = widget.initialType ?? TxType.expense;
      date = DateTime.now();
      accountId = store.accounts.isNotEmpty ? store.accounts.first.id : null;
      if (type == TxType.transfer && store.accounts.length > 1) {
        toAccountId = store.accounts[1].id;
      }
    }
  }

  @override
  void dispose() {
    amountCtl.dispose();
    titleCtl.dispose();
    noteCtl.dispose();
    super.dispose();
  }

  void _setType(TxType t) {
    setState(() {
      type = t;
      error = null;
      final c = store.categoryById(categoryId);
      if (t == TxType.transfer) {
        categoryId = null;
        if (toAccountId == null || toAccountId == accountId) {
          for (final a in store.accounts) {
            if (a.id != accountId) {
              toAccountId = a.id;
              break;
            }
          }
        }
      } else if (c == null || c.isIncome != (t == TxType.income)) {
        categoryId = null;
      }
    });
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: date.isAfter(now) ? now : date,
      firstDate: DateTime(2000),
      lastDate: dayOnly(now),
    );
    if (picked == null) return;
    setState(() {
      if (sameDay(picked, now)) {
        date = now;
      } else {
        date = DateTime(picked.year, picked.month, picked.day, date.hour, date.minute);
      }
    });
  }

  Future<void> _save() async {
    if (saving) return;
    final amount = parseAmount(amountCtl.text);
    if (amount == null) {
      setState(() => error = 'أدخل مبلغاً صحيحاً أكبر من صفر');
      return;
    }
    if (type == TxType.transfer && store.accounts.length < 2) {
      setState(() => error = 'يلزم حسابان على الأقل للتحويل');
      return;
    }
    setState(() {
      saving = true;
      error = null;
    });
    final tx = Tx(
      id: widget.editing?.id ?? newId(),
      type: type,
      amount: amount,
      categoryId: type == TxType.transfer ? null : categoryId,
      accountId: accountId ?? '',
      toAccountId: type == TxType.transfer ? toAccountId : null,
      date: date,
      title: titleCtl.text.trim(),
      note: noteCtl.text.trim(),
    );
    final err = widget.editing == null
        ? await store.addTx(tx)
        : await store.updateTx(tx);
    if (!mounted) return;
    if (err != null) {
      setState(() {
        error = err;
        saving = false;
      });
      return;
    }
    Navigator.pop(context);
  }

  Widget _label(String s) => Padding(
        padding: const EdgeInsets.only(top: 14, bottom: 6),
        child: Text(
          s,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: kMuted,
          ),
        ),
      );

  Widget _accountChips(String? selected, ValueChanged<String> onPick,
      {String? disabledId}) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: store.accounts.map((a) {
        return ChoiceChip(
          avatar: Icon(accountIcon(a.kind), size: 18),
          label: Text(a.name),
          selected: selected == a.id,
          selectedColor: kBrand.withAlpha(60),
          onSelected: a.id == disabledId ? null : (_) => onPick(a.id),
        );
      }).toList(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isTransfer = type == TxType.transfer;
    final cats = store.categoriesFor(type == TxType.income);
    final editing = widget.editing != null;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Text(
              editing ? 'تعديل العملية' : 'عملية جديدة',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: SegmentedButton<TxType>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: TxType.expense, label: Text('مصروف')),
                ButtonSegment(value: TxType.income, label: Text('إيراد')),
                ButtonSegment(value: TxType.transfer, label: Text('تحويل')),
              ],
              selected: {type},
              onSelectionChanged: (s) => _setType(s.first),
            ),
          ),
          _label('المبلغ (دج)'),
          TextField(
            controller: amountCtl,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[0-9٠-٩.,]')),
              LengthLimitingTextInputFormatter(12),
            ],
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.bold,
              color: txColor(type),
            ),
            decoration: InputDecoration(
              hintText: '0',
              suffixText: kCurrency,
              filled: true,
              fillColor: kBg,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          if (!isTransfer) ...[
            _label('الفئة'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: cats.map((c) {
                return ChoiceChip(
                  avatar: Icon(iconFor(c.iconKey), size: 18, color: Color(c.color)),
                  label: Text(c.name),
                  selected: categoryId == c.id,
                  selectedColor: Color(c.color).withAlpha(55),
                  onSelected: (_) => setState(() => categoryId = c.id),
                );
              }).toList(),
            ),
          ],
          _label(isTransfer ? 'من حساب' : 'الحساب'),
          _accountChips(accountId, (id) {
            setState(() {
              accountId = id;
              if (toAccountId == id) toAccountId = null;
            });
          }),
          if (isTransfer) ...[
            _label('إلى حساب'),
            _accountChips(
              toAccountId,
              (id) => setState(() => toAccountId = id),
              disabledId: accountId,
            ),
          ],
          _label('التاريخ'),
          OutlinedButton.icon(
            onPressed: _pickDate,
            icon: const Icon(Icons.event),
            label: Text('${formatDate(date)} • ${formatTime(date)}'),
          ),
          _label('الوصف (اختياري)'),
          TextField(
            controller: titleCtl,
            maxLength: 60,
            decoration: InputDecoration(
              hintText: 'مثال: خبز وحليب',
              counterText: '',
              filled: true,
              fillColor: kBg,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          _label('ملاحظة (اختياري)'),
          TextField(
            controller: noteCtl,
            maxLength: 300,
            maxLines: 2,
            decoration: InputDecoration(
              counterText: '',
              filled: true,
              fillColor: kBg,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          if (error != null) ...[
            const SizedBox(height: 12),
            Text(
              error!,
              style: const TextStyle(color: kExpense, fontWeight: FontWeight.w600),
            ),
          ],
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: kBrand,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              onPressed: saving ? null : _save,
              child: Text(
                saving ? 'جارٍ الحفظ...' : 'حفظ',
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
