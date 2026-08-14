import '../l10n/strings.dart';

class Fmt {
  /// 10000 -> "Rs 10,000"
  static String pkr(int amount) {
    final s = amount.abs().toString();
    final b = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) b.write(',');
      b.write(s[i]);
    }
    final n = '${amount < 0 ? '-' : ''}$b';
    return Lang.isUrdu.value ? '$n ${t('rs')}' : '${t('rs')} $n';
  }

  static const _monthsEn = [
    'January', 'February', 'March', 'April', 'May', 'June',
    'July', 'August', 'September', 'October', 'November', 'December',
  ];

  static const _monthsUr = [
    'جنوری', 'فروری', 'مارچ', 'اپریل', 'مئی', 'جون',
    'جولائی', 'اگست', 'ستمبر', 'اکتوبر', 'نومبر', 'دسمبر',
  ];

  /// '2026-08' -> 'August 2026' / 'اگست 2026'
  static String month(String yyyyMm) {
    final parts = yyyyMm.split('-');
    if (parts.length != 2) return yyyyMm;
    final m = int.tryParse(parts[1]);
    if (m == null || m < 1 || m > 12) return yyyyMm;
    final names = Lang.isUrdu.value ? _monthsUr : _monthsEn;
    return '${names[m - 1]} ${parts[0]}';
  }

  /// '2026-08' -> 'Aug' (compact, for ledger column headers)
  static String monthShort(String yyyyMm) {
    final parts = yyyyMm.split('-');
    if (parts.length != 2) return yyyyMm;
    final m = int.tryParse(parts[1]);
    if (m == null || m < 1 || m > 12) return yyyyMm;
    final names = Lang.isUrdu.value ? _monthsUr : _monthsEn;
    final n = names[m - 1];
    return Lang.isUrdu.value ? n : n.substring(0, 3);
  }

  static String date(DateTime d) =>
      '${d.day} ${monthShort('${d.year}-${d.month.toString().padLeft(2, '0')}')}';

  /// Adds `months` to a 'YYYY-MM' string.
  static String addMonths(String yyyyMm, int months) {
    final parts = yyyyMm.split('-');
    var y = int.parse(parts[0]);
    var m = int.parse(parts[1]) + months;
    y += (m - 1) ~/ 12;
    m = ((m - 1) % 12) + 1;
    return '$y-${m.toString().padLeft(2, '0')}';
  }

  static String currentMonth() {
    final n = DateTime.now();
    return '${n.year}-${n.month.toString().padLeft(2, '0')}';
  }

  static String initials(String name) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return (parts.first.substring(0, 1) + parts.last.substring(0, 1))
        .toUpperCase();
  }
}
