import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/finance_store.dart';
import '../models/finance_models.dart';
import '../utils/app_icons.dart';
import '../utils/format.dart';
import 'theme.dart';
import 'widgets.dart';

Future<void> showAccountSheet(BuildContext context, {Account? acc}) {
  return showSheet<void>(context, AccountSheet(acc: acc));
}

class AccountSheet extends StatefulWidget {
  final Account? acc;
  const AccountSheet({super.key, this.acc});

  @override
  State<AccountSheet> createState() => _AccountSheetState();
}

class _AccountSheetState extends State<AccountSheet> {
  final store = FinanceStore.instance;
  final nameCtl = TextEditingController();
  final openingCtl = TextEditingController();
  String kind = 'cash';
  String? error;
  bool saving = false;

  @override
  void initState() {
    super.initState();
    final a = widget.acc;
    if (a != null) {
      nameCtl.text = a.name;
      openingCtl.text = minorToInput(a.openingBalance);
      kind = a.kind;
    }
  }

  @override
  void dispose() {
    nameCtl.dispose();
    openingCtl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (saving) return;
    final opening = openingCtl.text.trim().isEmpty
        ? 0
        : parseAmount(openingCtl.text, allowZero: true);
    if (opening == null) {
      setState(() => error = 'الرصيد الابتدائي غير صالح');
      return;
    }
    setState(() {
      saving = true;
      error = null;
    });
    final err = widget.acc == null
        ? await store.addAccount(name: nameCtl.text, kind: kind, opening: opening)
        : await store.updateAccount(
            id: widget.acc!.id,
            name: nameCtl.text,
            kind: kind,
            opening: opening,
          );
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

  Future<void> _delete() async {
    final ok = await confirmDialog(
      context,
      'حذف الحساب',
      'سيتم حذف الحساب "${widget.acc!.name}". هل أنت متأكد؟',
    );
    if (!ok || !mounted) return;
    final err = await store.deleteAccount(widget.acc!.id);
    if (!mounted) return;
    if (err != null) {
      setState(() => error = err);
      return;
    }
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.acc != null;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Text(
              editing ? 'تعديل الحساب' : 'حساب جديد',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: nameCtl,
            maxLength: 30,
            decoration: InputDecoration(
              labelText: 'اسم الحساب',
              counterText: '',
              filled: true,
              fillColor: kBg,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            children: kAccountKinds.entries.map((e) {
              return ChoiceChip(
                avatar: Icon(accountIcon(e.key), size: 18),
                label: Text(e.value),
                selected: kind == e.key,
                selectedColor: kBrand.withAlpha(60),
                onSelected: (_) => setState(() => kind = e.key),
              );
            }).toList(),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: openingCtl,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[0-9٠-٩.,]')),
              LengthLimitingTextInputFormatter(12),
            ],
            decoration: InputDecoration(
              labelText: 'الرصيد الابتدائي',
              suffixText: kCurrency,
              filled: true,
              fillColor: kBg,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          if (editing) ...[
            const SizedBox(height: 10),
            Text(
              'تاريخ الإنشاء: ${formatDate(widget.acc!.createdAt)}',
              style: const TextStyle(color: kMuted, fontSize: 12),
            ),
          ],
          if (error != null) ...[
            const SizedBox(height: 12),
            Text(
              error!,
              style: const TextStyle(color: kExpense, fontWeight: FontWeight.w600),
            ),
          ],
          const SizedBox(height: 18),
          Row(
            children: [
              if (editing) ...[
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: kExpense,
                      minimumSize: const Size.fromHeight(50),
                    ),
                    onPressed: _delete,
                    child: const Text('حذف'),
                  ),
                ),
                const SizedBox(width: 10),
              ],
              Expanded(
                flex: 2,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: kBrand,
                    minimumSize: const Size.fromHeight(50),
                  ),
                  onPressed: saving ? null : _save,
                  child: const Text('حفظ'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
