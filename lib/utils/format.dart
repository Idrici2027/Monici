const List<String> kMonthNames = [
  'جانفي', 'فيفري', 'مارس', 'أفريل', 'ماي', 'جوان',
  'جويلية', 'أوت', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر',
];

// DateTime.weekday: 1 = الإثنين ... 7 = الأحد
const List<String> kWeekdayNames = [
  'الإثنين', 'الثلاثاء', 'الأربعاء', 'الخميس', 'الجمعة', 'السبت', 'الأحد',
];
const List<String> kWeekdayShort = ['إث', 'ثل', 'أر', 'خم', 'جم', 'سب', 'أح'];

const String kCurrency = 'دج';

DateTime dayOnly(DateTime d) => DateTime(d.year, d.month, d.day);

bool sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

bool sameMonth(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month;

/// عدد الأيام بين تاريخين (آمن مع تغيّر التوقيت الصيفي).
int daysBetween(DateTime from, DateTime to) {
  return DateTime.utc(to.year, to.month, to.day)
      .difference(DateTime.utc(from.year, from.month, from.day))
      .inDays;
}

String two(int n) => n.toString().padLeft(2, '0');

String monthTitle(DateTime m) => '${kMonthNames[m.month - 1]} ${m.year}';

String formatDate(DateTime d) =>
    '${d.day} ${kMonthNames[d.month - 1]} ${d.year}';

String formatShortDate(DateTime d) => '${d.day}/${d.month}';

String formatTime(DateTime d) => '${two(d.hour)}:${two(d.minute)}';

String _group(int n) {
  final s = n.toString();
  final buf = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) buf.write('\u00A0');
    buf.write(s[i]);
  }
  return buf.toString();
}

/// المبالغ تُخزَّن بالسنتيم (عدد صحيح) لتفادي أخطاء الفاصلة العائمة.
/// يعرض الرقم بلا وحدة وبلا إشارة: 12 500 أو 12 500.50
String formatNumber(int minor) {
  final abs = minor.abs();
  final whole = abs ~/ 100;
  final frac = abs % 100;
  var s = _group(whole);
  if (frac != 0) s += '.${two(frac)}';
  return s;
}

/// يعرض المبلغ مع العملة: 12 500 دج
String formatMoney(int minor, {bool signed = false}) {
  var sign = '';
  if (minor < 0) {
    sign = '-';
  } else if (signed && minor > 0) {
    sign = '+';
  }
  return '\u2066$sign${formatNumber(minor)}\u2069\u00A0$kCurrency';
}

String normalizeDigits(String input) {
  const ar = '٠١٢٣٤٥٦٧٨٩';
  var s = input;
  for (var i = 0; i < 10; i++) {
    s = s.replaceAll(ar[i], '$i');
  }
  return s;
}

/// يحوّل نص المستخدم إلى سنتيم. يعيد null إذا كان غير صالح أو غير موجب.
int? parseAmount(String input, {bool allowZero = false}) {
  final s = normalizeDigits(input.trim())
      .replaceAll(',', '.')
      .replaceAll(' ', '')
      .replaceAll('\u00A0', '');
  if (!RegExp(r'^\d{1,9}(\.\d{1,2})?$').hasMatch(s)) return null;
  final parts = s.split('.');
  final whole = int.parse(parts[0]);
  var frac = 0;
  if (parts.length == 2) {
    frac = int.parse(parts[1].padRight(2, '0'));
  }
  final v = whole * 100 + frac;
  if (v == 0 && !allowZero) return null;
  return v;
}

/// يحوّل السنتيم إلى نص صالح للإدخال: 1500 أو 1500.5
String minorToInput(int minor) {
  final whole = minor ~/ 100;
  final frac = minor % 100;
  if (frac == 0) return '$whole';
  var f = two(frac);
  if (f.endsWith('0')) f = f.substring(0, 1);
  return '$whole.$f';
}
