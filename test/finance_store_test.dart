import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:monici/data/finance_store.dart';
import 'package:monici/models/finance_models.dart';
import 'package:monici/utils/format.dart';

Future<FinanceStore> freshStore() async {
  SharedPreferences.setMockInitialValues({});
  final s = FinanceStore();
  await s.load();
  return s;
}

Tx tx(TxType type, int amount,
    {String account = 'acc_cash', String? to, String? cat, DateTime? date}) {
  return Tx(
    id: newId(),
    type: type,
    amount: amount,
    accountId: account,
    toAccountId: to,
    categoryId: cat,
    date: date ?? DateTime.now(),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('parseAmount يرفض القيم الخاطئة', () {
    expect(parseAmount('1500'), 150000);
    expect(parseAmount('12,5'), 1250);
    expect(parseAmount('٢٠٠'), 20000);
    expect(parseAmount('0'), isNull);
    expect(parseAmount('-5'), isNull);
    expect(parseAmount('abc'), isNull);
  });

  test('مصروف وإيراد يغيّران الرصيد والملخص', () async {
    final s = await freshStore();
    expect(await s.addTx(tx(TxType.income, 5000000, cat: 'inc_salary')), isNull);
    expect(await s.addTx(tx(TxType.expense, 1000000, cat: 'exp_food')), isNull);
    expect(s.balanceOf('acc_cash'), 4000000);
    expect(s.monthIncome(DateTime.now()), 5000000);
    expect(s.monthExpense(DateTime.now()), 1000000);
    expect(s.expensesLastDays(7).last, 1000000);
  });

  test('التحويل لا يُحتسب إيراداً ولا مصروفاً ولا يغيّر المجموع', () async {
    final s = await freshStore();
    await s.addAccount(name: 'بنك', kind: 'bank', opening: 0);
    final bank = s.accounts.last.id;
    await s.addTx(tx(TxType.income, 100000, cat: 'inc_salary'));
    expect(await s.addTx(tx(TxType.transfer, 40000, to: bank)), isNull);
    expect(s.balanceOf('acc_cash'), 60000);
    expect(s.balanceOf(bank), 40000);
    expect(s.totalBalance, 100000);
    expect(s.monthIncome(DateTime.now()), 100000);
    expect(s.monthExpense(DateTime.now()), 0);
  });

  test('تعديل وحذف عملية', () async {
    final s = await freshStore();
    final t = tx(TxType.expense, 20000, cat: 'exp_food');
    await s.addTx(t);
    final edited = Tx(
      id: t.id, type: t.type, amount: 50000, categoryId: t.categoryId,
      accountId: t.accountId, date: t.date,
    );
    expect(await s.updateTx(edited), isNull);
    expect(s.balanceOf('acc_cash'), -50000);
    expect(await s.deleteTx(t.id), isNull);
    expect(s.balanceOf('acc_cash'), 0);
  });

  test('التحقق من صحة البيانات', () async {
    final s = await freshStore();
    expect(await s.addTx(tx(TxType.expense, 0, cat: 'exp_food')), isNotNull);
    expect(await s.addTx(tx(TxType.expense, -5, cat: 'exp_food')), isNotNull);
    expect(await s.addTx(tx(TxType.expense, 100)), isNotNull); // بلا فئة
    expect(await s.addTx(tx(TxType.expense, 100, cat: 'inc_salary')), isNotNull);
    expect(await s.addTx(tx(TxType.transfer, 100, to: 'acc_cash')), isNotNull);
    expect(
      await s.addTx(tx(TxType.expense, 100,
          cat: 'exp_food', date: DateTime.now().add(const Duration(days: 3)))),
      isNotNull,
    );
    expect(s.txs, isEmpty);
  });

  test('لا يُحذف حساب له عمليات، وحذف فئة ينقل عملياتها إلى أخرى', () async {
    final s = await freshStore();
    await s.addCategory(name: 'قهوة', iconKey: 'coffee', color: 0xFF8D6E63, isIncome: false);
    final cid = s.categories.last.id;
    await s.addTx(tx(TxType.expense, 1000, cat: cid));
    expect(await s.deleteAccount('acc_cash'), isNotNull);
    expect(await s.deleteCategory(cid), isNull);
    expect(s.txs.first.categoryId, FinanceStore.fallbackExpenseId);
    expect(await s.deleteCategory(FinanceStore.fallbackExpenseId), isNotNull);
  });

  test('السلسلة اليومية للرصيد متسقة مع الرصيد الحالي', () async {
    final s = await freshStore();
    final now = DateTime.now();
    await s.addTx(tx(TxType.income, 100000, cat: 'inc_salary',
        date: now.subtract(const Duration(days: 5))));
    await s.addTx(tx(TxType.expense, 30000, cat: 'exp_food',
        date: now.subtract(const Duration(days: 2))));
    final series = s.balanceSeries(now.subtract(const Duration(days: 6)), now);
    expect(series.length, 7);
    expect(series.last, s.totalBalance);
    expect(series.last, 70000);
  });

  test('البيانات تبقى بعد إعادة فتح التطبيق', () async {
    final s = await freshStore();
    await s.addTx(tx(TxType.income, 777, cat: 'inc_gift'));
    final s2 = FinanceStore();
    await s2.load();
    expect(s2.txs.length, 1);
    expect(s2.balanceOf('acc_cash'), 777);
  });
}
