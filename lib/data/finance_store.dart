import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart' hide Category;
import 'package:shared_preferences/shared_preferences.dart';

import '../models/finance_models.dart';
import '../utils/format.dart';

String newId() {
  return '${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}'
      '${Random().nextInt(1 << 20).toRadixString(36)}';
}

/// قاعدة البيانات المالية الموحدة: الحسابات ← العمليات ← الفئات.
/// كل الأرصدة والملخصات تُحسب من العمليات المسجلة، فلا يوجد رصيد مخزَّن
/// يمكن أن يخرج عن التزامن.
class FinanceStore extends ChangeNotifier {
  FinanceStore();
  static final FinanceStore instance = FinanceStore();

  static const String _key = 'monici_data_v1';
  static const String fallbackExpenseId = 'exp_other';
  static const String fallbackIncomeId = 'inc_other';

  bool loaded = false;
  final List<Account> accounts = [];
  final List<Category> categories = [];
  final List<Tx> txs = [];

  // ---------------------------------------------------------------- تحميل

  Future<void> load() async {
    if (loaded) return;
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    var needSave = false;
    if (raw == null) {
      _seed();
      needSave = true;
    } else {
      try {
        final map = jsonDecode(raw) as Map<String, dynamic>;
        accounts
          ..clear()
          ..addAll((map['accounts'] as List)
              .map((e) => Account.fromJson(Map<String, dynamic>.from(e as Map))));
        categories
          ..clear()
          ..addAll((map['categories'] as List)
              .map((e) => Category.fromJson(Map<String, dynamic>.from(e as Map))));
        txs
          ..clear()
          ..addAll((map['txs'] as List)
              .map((e) => Tx.fromJson(Map<String, dynamic>.from(e as Map))));
        if (accounts.isEmpty || categories.isEmpty) {
          throw const FormatException('empty store');
        }
      } catch (_) {
        // نحتفظ بنسخة من البيانات التالفة بدل أن نفقدها.
        await prefs.setString('${_key}_corrupt', raw);
        accounts.clear();
        categories.clear();
        txs.clear();
        _seed();
        needSave = true;
      }
    }
    _sortTxs();
    loaded = true;
    if (needSave) await _persist();
    notifyListeners();
  }

  void _seed() {
    accounts.add(Account(
      id: 'acc_cash',
      name: 'نقدي',
      kind: 'cash',
      openingBalance: 0,
      createdAt: DateTime.now(),
    ));
    categories.addAll(const [
      Category(id: 'exp_food', name: 'الطعام والمواد الغذائية', iconKey: 'food', color: 0xFFFF8A3D, isIncome: false),
      Category(id: 'exp_veg', name: 'الخضر والفواكه', iconKey: 'veg', color: 0xFF4CAF50, isIncome: false),
      Category(id: 'exp_transport', name: 'المواصلات', iconKey: 'transport', color: 0xFF3B82F6, isIncome: false),
      Category(id: 'exp_housing', name: 'السكن والإيجار', iconKey: 'home', color: 0xFF8D6E63, isIncome: false),
      Category(id: 'exp_utilities', name: 'الكهرباء والماء والغاز', iconKey: 'utilities', color: 0xFFEAB308, isIncome: false),
      Category(id: 'exp_health', name: 'الصحة والأدوية', iconKey: 'health', color: 0xFFE5484D, isIncome: false),
      Category(id: 'exp_clothes', name: 'الملابس', iconKey: 'clothes', color: 0xFFEC4899, isIncome: false),
      Category(id: 'exp_education', name: 'التعليم', iconKey: 'education', color: 0xFF9C6ADE, isIncome: false),
      Category(id: 'exp_telecom', name: 'الاتصالات والإنترنت', iconKey: 'telecom', color: 0xFF0EA5E9, isIncome: false),
      Category(id: 'exp_fun', name: 'الترفيه', iconKey: 'fun', color: 0xFF14B8A6, isIncome: false),
      Category(id: 'exp_shopping', name: 'التسوق', iconKey: 'shopping', color: 0xFF84CC16, isIncome: false),
      Category(id: fallbackExpenseId, name: 'مصاريف أخرى', iconKey: 'other', color: 0xFF607D8B, isIncome: false, isFallback: true),
      Category(id: 'inc_salary', name: 'الراتب', iconKey: 'salary', color: 0xFF2E9E5B, isIncome: true),
      Category(id: 'inc_freelance', name: 'العمل الحر', iconKey: 'freelance', color: 0xFF3B82F6, isIncome: true),
      Category(id: 'inc_trade', name: 'التجارة', iconKey: 'trade', color: 0xFFFF8A3D, isIncome: true),
      Category(id: 'inc_gift', name: 'الهدايا', iconKey: 'gift', color: 0xFFEC4899, isIncome: true),
      Category(id: 'inc_extra', name: 'دخل إضافي', iconKey: 'extra', color: 0xFF14B8A6, isIncome: true),
      Category(id: fallbackIncomeId, name: 'إيرادات أخرى', iconKey: 'savings', color: 0xFF607D8B, isIncome: true, isFallback: true),
    ]);
  }

  Future<bool> _persist() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return await prefs.setString(
        _key,
        jsonEncode({
          'v': 1,
          'accounts': accounts.map((a) => a.toJson()).toList(),
          'categories': categories.map((c) => c.toJson()).toList(),
          'txs': txs.map((t) => t.toJson()).toList(),
        }),
      );
    } catch (_) {
      return false;
    }
  }

  Future<String?> _commit() async {
    _sortTxs();
    notifyListeners();
    final ok = await _persist();
    return ok ? null : 'تعذر حفظ البيانات على الجهاز';
  }

  void _sortTxs() => txs.sort((a, b) => b.date.compareTo(a.date));

  // ---------------------------------------------------------------- بحث

  Account? accountById(String? id) {
    if (id == null) return null;
    for (final a in accounts) {
      if (a.id == id) return a;
    }
    return null;
  }

  Category? categoryById(String? id) {
    if (id == null) return null;
    for (final c in categories) {
      if (c.id == id) return c;
    }
    return null;
  }

  List<Category> categoriesFor(bool income) =>
      categories.where((c) => c.isIncome == income).toList();

  String displayTitle(Tx t) {
    if (t.title.isNotEmpty) return t.title;
    if (t.type == TxType.transfer) return 'تحويل';
    return categoryById(t.categoryId)?.name ?? 'عملية';
  }

  // ---------------------------------------------------------------- أرصدة

  int _delta(Tx t, String accountId) {
    switch (t.type) {
      case TxType.income:
        return t.accountId == accountId ? t.amount : 0;
      case TxType.expense:
        return t.accountId == accountId ? -t.amount : 0;
      case TxType.transfer:
        var d = 0;
        if (t.accountId == accountId) d -= t.amount;
        if (t.toAccountId == accountId) d += t.amount;
        return d;
    }
  }

  /// رصيد الحساب = الرصيد الابتدائي + العمليات (حتى [upTo] إن وُجد).
  /// الرصيد الابتدائي يُحتسب ابتداءً من يوم إنشاء الحساب.
  int balanceOf(String accountId, {DateTime? upTo}) {
    final acc = accountById(accountId);
    if (acc == null) return 0;
    var b = 0;
    if (upTo == null || !dayOnly(upTo).isBefore(dayOnly(acc.createdAt))) {
      b = acc.openingBalance;
    }
    for (final t in txs) {
      if (upTo != null && dayOnly(t.date).isAfter(dayOnly(upTo))) continue;
      b += _delta(t, accountId);
    }
    return b;
  }

  /// مجموع الأرصدة. التحويلات تلغي بعضها فلا تُحتسب مرتين.
  int get totalBalance {
    var s = 0;
    for (final a in accounts) {
      s += balanceOf(a.id);
    }
    return s;
  }

  int _signed(Tx t) {
    if (t.type == TxType.income) return t.amount;
    if (t.type == TxType.expense) return -t.amount;
    return 0; // التحويل لا يغيّر المجموع
  }

  /// المجموع الكلي في نهاية اليوم [day].
  int totalAt(DateTime day) {
    final d = dayOnly(day);
    var s = 0;
    for (final a in accounts) {
      if (!dayOnly(a.createdAt).isAfter(d)) s += a.openingBalance;
    }
    for (final t in txs) {
      if (!dayOnly(t.date).isAfter(d)) s += _signed(t);
    }
    return s;
  }

  /// الرصيد اليومي من [from] إلى [to] (شامل).
  List<int> balanceSeries(DateTime from, DateTime to) {
    final start = dayOnly(from);
    final end = dayOnly(to);
    final days = daysBetween(start, end) + 1;
    if (days <= 0) return <int>[];
    var base = 0;
    final net = List<int>.filled(days, 0);
    for (final a in accounts) {
      final c = dayOnly(a.createdAt);
      if (c.isBefore(start)) {
        base += a.openingBalance;
      } else if (!c.isAfter(end)) {
        net[daysBetween(start, c)] += a.openingBalance;
      }
    }
    for (final t in txs) {
      final s = _signed(t);
      if (s == 0) continue;
      final d = dayOnly(t.date);
      if (d.isBefore(start)) {
        base += s;
      } else if (!d.isAfter(end)) {
        net[daysBetween(start, d)] += s;
      }
    }
    final out = <int>[];
    var run = base;
    for (var i = 0; i < days; i++) {
      run += net[i];
      out.add(run);
    }
    return out;
  }

  /// رصيد نهاية كل شهر لآخر [months] شهراً (الأخير = الشهر الحالي حتى اليوم).
  List<int> monthEndBalances(int months) {
    final now = DateTime.now();
    final out = <int>[];
    for (var i = months - 1; i >= 0; i--) {
      final lastDay = DateTime(now.year, now.month - i + 1, 0);
      out.add(totalAt(i == 0 ? now : lastDay));
    }
    return out;
  }

  // ---------------------------------------------------------------- ملخصات

  int monthIncome(DateTime m) {
    var s = 0;
    for (final t in txs) {
      if (t.type == TxType.income && sameMonth(t.date, m)) s += t.amount;
    }
    return s;
  }

  int monthExpense(DateTime m) {
    var s = 0;
    for (final t in txs) {
      if (t.type == TxType.expense && sameMonth(t.date, m)) s += t.amount;
    }
    return s;
  }

  /// مصروفات كل يوم لآخر [n] أيام؛ العنصر الأخير = اليوم.
  List<int> expensesLastDays(int n, {DateTime? end}) {
    final e = dayOnly(end ?? DateTime.now());
    final out = List<int>.filled(n, 0);
    for (final t in txs) {
      if (t.type != TxType.expense) continue;
      final i = n - 1 + daysBetween(e, dayOnly(t.date));
      if (i >= 0 && i < n) out[i] += t.amount;
    }
    return out;
  }

  List<Tx> txsOnDay(DateTime day) =>
      txs.where((t) => sameDay(t.date, day)).toList();

  // ---------------------------------------------------------------- عمليات

  String? _validateTx(Tx t) {
    if (t.amount <= 0) return 'المبلغ يجب أن يكون أكبر من صفر';
    if (accountById(t.accountId) == null) return 'اختر الحساب';
    if (t.title.length > 60) return 'الوصف طويل جداً (60 حرفاً كحد أقصى)';
    if (t.note.length > 300) return 'الملاحظة طويلة جداً';
    if (t.date.isAfter(DateTime.now().add(const Duration(minutes: 1)))) {
      return 'لا يمكن تسجيل عملية بتاريخ مستقبلي';
    }
    if (t.type == TxType.transfer) {
      if (t.toAccountId == null || accountById(t.toAccountId) == null) {
        return 'اختر الحساب المستلم';
      }
      if (t.toAccountId == t.accountId) {
        return 'الحساب المصدر والمستلم يجب أن يكونا مختلفين';
      }
    } else {
      final c = categoryById(t.categoryId);
      if (c == null) return 'اختر الفئة';
      if (c.isIncome != (t.type == TxType.income)) {
        return 'الفئة لا تناسب نوع العملية';
      }
    }
    return null;
  }

  Future<String?> addTx(Tx t) async {
    final err = _validateTx(t);
    if (err != null) return err;
    if (txs.any((x) => x.id == t.id)) return 'العملية مسجلة مسبقاً';
    txs.add(t);
    return _commit();
  }

  Future<String?> updateTx(Tx t) async {
    final i = txs.indexWhere((x) => x.id == t.id);
    if (i < 0) return 'العملية غير موجودة';
    final err = _validateTx(t);
    if (err != null) return err;
    txs[i] = t;
    return _commit();
  }

  Future<String?> deleteTx(String id) async {
    final before = txs.length;
    txs.removeWhere((t) => t.id == id);
    if (txs.length == before) return 'العملية غير موجودة';
    return _commit();
  }

  // ---------------------------------------------------------------- حسابات

  String? _validateAccount(String name, int opening, {String? exceptId}) {
    final n = name.trim();
    if (n.isEmpty) return 'اكتب اسم الحساب';
    if (n.length > 30) return 'اسم الحساب طويل جداً';
    if (opening < 0) return 'الرصيد الابتدائي لا يمكن أن يكون سالباً';
    for (final a in accounts) {
      if (a.id != exceptId && a.name.trim().toLowerCase() == n.toLowerCase()) {
        return 'يوجد حساب بنفس الاسم';
      }
    }
    return null;
  }

  Future<String?> addAccount({
    required String name,
    required String kind,
    required int opening,
  }) async {
    final err = _validateAccount(name, opening);
    if (err != null) return err;
    accounts.add(Account(
      id: newId(),
      name: name.trim(),
      kind: kind,
      openingBalance: opening,
      createdAt: DateTime.now(),
    ));
    return _commit();
  }

  Future<String?> updateAccount({
    required String id,
    required String name,
    required String kind,
    required int opening,
  }) async {
    final i = accounts.indexWhere((a) => a.id == id);
    if (i < 0) return 'الحساب غير موجود';
    final err = _validateAccount(name, opening, exceptId: id);
    if (err != null) return err;
    accounts[i] = accounts[i].copyWith(
      name: name.trim(),
      kind: kind,
      openingBalance: opening,
    );
    return _commit();
  }

  Future<String?> deleteAccount(String id) async {
    final i = accounts.indexWhere((a) => a.id == id);
    if (i < 0) return 'الحساب غير موجود';
    if (accounts.length == 1) return 'لا يمكن حذف الحساب الوحيد';
    if (txs.any((t) => t.accountId == id || t.toAccountId == id)) {
      return 'لا يمكن حذف حساب له عمليات. احذف عملياته أولاً';
    }
    accounts.removeAt(i);
    return _commit();
  }

  // ---------------------------------------------------------------- فئات

  String? _validateCategory(String name, bool income, {String? exceptId}) {
    final n = name.trim();
    if (n.isEmpty) return 'اكتب اسم الفئة';
    if (n.length > 30) return 'اسم الفئة طويل جداً';
    for (final c in categories) {
      if (c.id != exceptId &&
          c.isIncome == income &&
          c.name.trim().toLowerCase() == n.toLowerCase()) {
        return 'توجد فئة بنفس الاسم';
      }
    }
    return null;
  }

  Future<String?> addCategory({
    required String name,
    required String iconKey,
    required int color,
    required bool isIncome,
  }) async {
    final err = _validateCategory(name, isIncome);
    if (err != null) return err;
    categories.add(Category(
      id: newId(),
      name: name.trim(),
      iconKey: iconKey,
      color: color,
      isIncome: isIncome,
    ));
    return _commit();
  }

  Future<String?> updateCategory({
    required String id,
    required String name,
    required String iconKey,
    required int color,
  }) async {
    final i = categories.indexWhere((c) => c.id == id);
    if (i < 0) return 'الفئة غير موجودة';
    final err = _validateCategory(name, categories[i].isIncome, exceptId: id);
    if (err != null) return err;
    categories[i] =
        categories[i].copyWith(name: name.trim(), iconKey: iconKey, color: color);
    return _commit();
  }

  /// حذف فئة: عملياتها تنتقل إلى "أخرى" حتى لا تفقد أي عملية فئتها.
  Future<String?> deleteCategory(String id) async {
    final i = categories.indexWhere((c) => c.id == id);
    if (i < 0) return 'الفئة غير موجودة';
    final cat = categories[i];
    if (cat.isFallback) return 'هذه الفئة أساسية ولا يمكن حذفها';
    final target = cat.isIncome ? fallbackIncomeId : fallbackExpenseId;
    for (var k = 0; k < txs.length; k++) {
      final t = txs[k];
      if (t.categoryId == id) {
        txs[k] = Tx(
          id: t.id,
          type: t.type,
          amount: t.amount,
          categoryId: target,
          accountId: t.accountId,
          toAccountId: t.toAccountId,
          date: t.date,
          title: t.title,
          note: t.note,
        );
      }
    }
    categories.removeAt(i);
    return _commit();
  }
}
