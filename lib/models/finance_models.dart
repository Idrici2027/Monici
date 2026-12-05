enum TxType { expense, income, transfer }

String txTypeLabel(TxType t) {
  switch (t) {
    case TxType.expense:
      return 'مصروف';
    case TxType.income:
      return 'إيراد';
    case TxType.transfer:
      return 'تحويل';
  }
}

TxType txTypeFromName(String? name) {
  for (final t in TxType.values) {
    if (t.name == name) return t;
  }
  return TxType.expense;
}

class Account {
  final String id;
  final String name;
  final String kind; // cash | bank | wallet
  final int openingBalance; // بالسنتيم
  final DateTime createdAt;

  const Account({
    required this.id,
    required this.name,
    required this.kind,
    required this.openingBalance,
    required this.createdAt,
  });

  Account copyWith({String? name, String? kind, int? openingBalance}) {
    return Account(
      id: id,
      name: name ?? this.name,
      kind: kind ?? this.kind,
      openingBalance: openingBalance ?? this.openingBalance,
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'kind': kind,
        'opening': openingBalance,
        'createdAt': createdAt.millisecondsSinceEpoch,
      };

  factory Account.fromJson(Map<String, dynamic> j) {
    return Account(
      id: j['id'] as String,
      name: j['name'] as String,
      kind: (j['kind'] as String?) ?? 'cash',
      openingBalance: (j['opening'] as num?)?.toInt() ?? 0,
      createdAt: DateTime.fromMillisecondsSinceEpoch(
        (j['createdAt'] as num).toInt(),
      ),
    );
  }
}

class Category {
  final String id;
  final String name;
  final String iconKey;
  final int color;
  final bool isIncome;

  /// فئة احتياطية لا تُحذف (مصاريف أخرى / إيرادات أخرى).
  final bool isFallback;

  const Category({
    required this.id,
    required this.name,
    required this.iconKey,
    required this.color,
    required this.isIncome,
    this.isFallback = false,
  });

  Category copyWith({String? name, String? iconKey, int? color}) {
    return Category(
      id: id,
      name: name ?? this.name,
      iconKey: iconKey ?? this.iconKey,
      color: color ?? this.color,
      isIncome: isIncome,
      isFallback: isFallback,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'icon': iconKey,
        'color': color,
        'isIncome': isIncome,
        'fallback': isFallback,
      };

  factory Category.fromJson(Map<String, dynamic> j) {
    return Category(
      id: j['id'] as String,
      name: j['name'] as String,
      iconKey: (j['icon'] as String?) ?? 'other',
      color: (j['color'] as num?)?.toInt() ?? 0xFF9E9E9E,
      isIncome: (j['isIncome'] as bool?) ?? false,
      isFallback: (j['fallback'] as bool?) ?? false,
    );
  }
}

class Tx {
  final String id;
  final TxType type;
  final int amount; // بالسنتيم، دائماً موجب
  final String? categoryId; // null للتحويل
  final String accountId; // الحساب المصدر في حالة التحويل
  final String? toAccountId; // للتحويل فقط
  final DateTime date;
  final String title;
  final String note;

  const Tx({
    required this.id,
    required this.type,
    required this.amount,
    this.categoryId,
    required this.accountId,
    this.toAccountId,
    required this.date,
    this.title = '',
    this.note = '',
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type.name,
        'amount': amount,
        'categoryId': categoryId,
        'accountId': accountId,
        'toAccountId': toAccountId,
        'date': date.millisecondsSinceEpoch,
        'title': title,
        'note': note,
      };

  factory Tx.fromJson(Map<String, dynamic> j) {
    return Tx(
      id: j['id'] as String,
      type: txTypeFromName(j['type'] as String?),
      amount: (j['amount'] as num).toInt(),
      categoryId: j['categoryId'] as String?,
      accountId: j['accountId'] as String,
      toAccountId: j['toAccountId'] as String?,
      date: DateTime.fromMillisecondsSinceEpoch((j['date'] as num).toInt()),
      title: (j['title'] as String?) ?? '',
      note: (j['note'] as String?) ?? '',
    );
  }
}
