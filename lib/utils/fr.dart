import 'format.dart';

const List<String> kMonthNamesFr = [
  'Janvier', 'Février', 'Mars', 'Avril', 'Mai', 'Juin',
  'Juillet', 'Août', 'Septembre', 'Octobre', 'Novembre', 'Décembre',
];

/// يعزل النص الفرنسي داخل اتجاه LTR حتى لا تنتقل علامات مثل ":" إلى
/// الجهة الخاطئة عندما تكون الواجهة RTL.
String ltr(String s) => '\u2066$s\u2069';

/// "Novembre 2026"
String monthTitleFr(DateTime m) => '${kMonthNamesFr[m.month - 1]} ${m.year}';

/// "03/12/2026"
String formatDateFr(DateTime d) => '${two(d.day)}/${two(d.month)}/${d.year}';
