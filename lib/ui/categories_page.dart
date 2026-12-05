import 'package:flutter/material.dart';

import '../data/finance_store.dart';
import '../models/finance_models.dart';
import '../utils/app_icons.dart';
import 'theme.dart';
import 'widgets.dart';

class CategoriesPage extends StatelessWidget {
  const CategoriesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = FinanceStore.instance;
    return Scaffold(
      backgroundColor: kBg,
      appBar: AppBar(title: const Text('الفئات'), backgroundColor: kBg),
      body: ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          Widget section(String title, bool income) {
            final list = store.categoriesFor(income);
            return SectionCard(
              title: title,
              trailing: IconButton(
                icon: const Icon(Icons.add_circle_outline, color: kBrand),
                onPressed: () => showCategorySheet(context, isIncome: income),
              ),
              child: Column(
                children: list.map((c) {
                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: CircleAvatar(
                      backgroundColor: Color(c.color).withAlpha(40),
                      child: Icon(iconFor(c.iconKey), color: Color(c.color)),
                    ),
                    title: Text(c.name),
                    trailing: const Icon(Icons.edit, size: 18, color: kMuted),
                    onTap: () => showCategorySheet(context, cat: c),
                  );
                }).toList(),
              ),
            );
          }

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              section('فئات المصروفات', false),
              section('فئات الإيرادات', true),
            ],
          );
        },
      ),
    );
  }
}

Future<void> showCategorySheet(
  BuildContext context, {
  Category? cat,
  bool isIncome = false,
}) {
  return showSheet<void>(
    context,
    _CategorySheet(cat: cat, isIncome: cat?.isIncome ?? isIncome),
  );
}

class _CategorySheet extends StatefulWidget {
  final Category? cat;
  final bool isIncome;
  const _CategorySheet({required this.cat, required this.isIncome});

  @override
  State<_CategorySheet> createState() => _CategorySheetState();
}

class _CategorySheetState extends State<_CategorySheet> {
  final store = FinanceStore.instance;
  final nameCtl = TextEditingController();
  String iconKey = 'other';
  int color = kPalette[0];
  String? error;
  bool saving = false;

  @override
  void initState() {
    super.initState();
    final c = widget.cat;
    if (c != null) {
      nameCtl.text = c.name;
      iconKey = c.iconKey;
      color = c.color;
    }
  }

  @override
  void dispose() {
    nameCtl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (saving) return;
    setState(() {
      saving = true;
      error = null;
    });
    final err = widget.cat == null
        ? await store.addCategory(
            name: nameCtl.text,
            iconKey: iconKey,
            color: color,
            isIncome: widget.isIncome,
          )
        : await store.updateCategory(
            id: widget.cat!.id,
            name: nameCtl.text,
            iconKey: iconKey,
            color: color,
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
      'حذف الفئة',
      'عمليات هذه الفئة ستنتقل إلى "أخرى". هل أنت متأكد؟',
    );
    if (!ok || !mounted) return;
    final err = await store.deleteCategory(widget.cat!.id);
    if (!mounted) return;
    if (err != null) {
      setState(() => error = err);
      return;
    }
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.cat != null;
    final canDelete = editing && !widget.cat!.isFallback;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Text(
              editing ? 'تعديل الفئة' : 'فئة جديدة',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: nameCtl,
            maxLength: 30,
            decoration: InputDecoration(
              labelText: 'اسم الفئة',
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
            runSpacing: 8,
            children: kIconMap.entries.map((e) {
              final sel = e.key == iconKey;
              return InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () => setState(() => iconKey = e.key),
                child: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: sel ? Color(color).withAlpha(50) : kBg,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: sel ? Color(color) : Colors.transparent,
                      width: 2,
                    ),
                  ),
                  child: Icon(e.value, color: sel ? Color(color) : kMuted),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: kPalette.map((c) {
              return InkWell(
                customBorder: const CircleBorder(),
                onTap: () => setState(() => color = c),
                child: Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: Color(c),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: c == color ? kInk : Colors.transparent,
                      width: 3,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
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
              if (canDelete) ...[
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
